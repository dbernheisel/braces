defmodule Braces.IR.Renderer do
  @moduledoc false
  # Renders a Braces.IR with data, as the language it was read from does: `runtime` is the
  # language's module of how values behave (see Braces.Liquid.Helpers): which are true, how
  # they're written, compared and looked up, and its filters. Variables are set as the template
  # runs, so one set in a loop has the value of its last turn after it.
  #
  # Explicit helpers and lexical imports take precedence over the language's built-in
  # helper modules. A runtime can adjust a built-in filter's result or arguments with
  # `filter/3`, or implement additional filters and functions through `call/3`.

  alias Braces.IR
  alias Braces.Handlebars.Helpers.Options
  alias Braces.Jinja.MutableList
  alias Braces.RenderError
  alias Braces.SafeString

  def render(ir, data, runtime, opts \\ [])

  def render(%IR{mutable_lists: true} = ir, data, runtime, opts) do
    table = :ets.new(__MODULE__, [:private])

    try do
      render_body(ir, MutableList.wrap(data, table), runtime, opts, table)
    after
      :ets.delete(table)
    end
  end

  def render(%IR{} = ir, data, runtime, opts), do: render_body(ir, data, runtime, opts, nil)

  defp render_body(%IR{body: body, truth: truth, language: language}, data, runtime, opts, table) do
    # Loaded, so that function_exported?/3 sees the runtime's optional functions.
    Code.ensure_loaded!(runtime)

    state = %{
      truth: truth,
      runtime: runtime,
      helpers: Braces.Handlebars.Renderer.helpers(opts[:helpers]),
      builtins: language |> Braces.Helpers.__modules__() |> Braces.Handlebars.Renderer.helpers(),
      operators: Keyword.get(opts, :operators, %{}),
      mutable_lists: table,
      imports: Keyword.get(opts, :imports, %{}),
      escape: Keyword.get(opts, :escape, true),
      autoescape: nil,
      syntax_data: opts[:data],
      write: function_exported?(runtime, :write, 3),
      strict: opts[:strict],
      load_partial: opts[:load_partial],
      partial_depth: 0,
      mustache_lambdas: Keyword.get(opts, :mustache_lambdas, false),
      mustache_blocks: %{},
      root: data,
      contexts: [data],
      locals: %{},
      registers: %{counters: %{}, cycles: %{}, ifchanged: nil},
      macros: %{},
      caller: nil,
      loops: [],
      loc: nil
    }

    {iodata, _state} = statements(body, state)
    {:ok, iodata}
  catch
    {:render_error, description, loc} ->
      {:error,
       RenderError.exception(
         description: description,
         loc: loc && %{start: loc},
         source: opts[:source]
       )}

    {:partial_error, error} ->
      {:error, error}

    # A break or continue outside a loop ends the template, as in Liquid.
    {control, iodata, _state} when control in [:break, :continue] ->
      {:ok, iodata}
  end

  ## Statements: each gives iodata and the state after it.

  @doc false
  def handlebars(body, scope, state) do
    {iodata, _} = statements(body, %{handlebars: {scope, state}})
    iodata
  end

  defp statements(body, state) do
    Enum.reduce(body, {[], state}, fn statement, {acc, state} ->
      {iodata, state} =
        try do
          statement(statement, state)
        catch
          {control, iodata, state} when control in [:break, :continue] ->
            throw({control, [acc | iodata], state})
        end

      {[acc | iodata], state}
    end)
  end

  defp statement({:at, loc, statement}, state) do
    {iodata, inner} = statement(statement, %{state | loc: loc})
    {iodata, %{inner | loc: state.loc}}
  end

  defp statement({:text, text}, state), do: {text, state}

  defp statement(instruction, %{handlebars: {scope, runtime}} = state) do
    {iodata, scope} = Braces.Handlebars.Renderer.ir_instruction(instruction, scope, runtime)
    {iodata, %{state | handlebars: {scope, runtime}}}
  end

  defp statement({:output, expression, escape}, state) do
    value = output_value(expression, state)

    case SafeString.iodata(value) do
      {:ok, iodata} -> {iodata, state}
      :error -> {write_value(value, escape, state), state}
    end
  end

  defp statement({:section, expression, inverted?, body}, state) do
    value = value(expression, state)

    raw = state.loc && state.loc[:mustache_section]

    if state.mustache_lambdas and not inverted? and is_function(value, 1) and raw != nil do
      {text, open, close, escape} = raw
      {mustache_expand(value.(text), open, close, escape, state), state}
    else
      render_section(value, inverted?, body, state)
    end
  end

  defp statement({:mustache_parent, target, overrides, indent}, state) do
    inherited = Map.merge(overrides, state.mustache_blocks)
    {iodata, inner} = render_partial(target, indent, %{state | mustache_blocks: inherited})
    {iodata, %{inner | mustache_blocks: state.mustache_blocks}}
  end

  defp statement({:mustache_block, name, body, metadata}, state) do
    case Map.fetch(state.mustache_blocks, name) do
      {:ok, {_override, source}} ->
        render_block_override(source, metadata, state)

      :error ->
        statements(body, state)
    end
  end

  defp statement({:partial, name, indent}, %{load_partial: load} = state)
       when is_function(load, 2),
       do: render_partial(name, indent, state)

  defp statement({:if, branches, else_body}, state) do
    case Enum.find(branches, fn {condition, _body} -> truthy?(value(condition, state), state) end) do
      {_condition, body} -> statements(body, state)
      nil when else_body != nil -> statements(else_body, state)
      nil -> {[], state}
    end
  end

  defp statement(
         {:for, {:literal, nil}, _bind, _body, _else, _context},
         %{
           runtime: Braces.Jinja.Runtime.Jinja
         } = state
       ),
       do: error("None is not iterable", state)

  defp statement({:for, list, bind, body, else_body, context?}, state) do
    items = state.runtime.items(value(list, state), bind)

    if items == [] do
      if else_body, do: statements(else_body, state), else: {[], state}
    else
      loop(items, bind, body, context?, state)
    end
  end

  defp statement({:liquid_render_loop, collection, bind, bindings, body}, state) do
    items = state.runtime.items(value(collection, state), bind)
    locals = Map.new(bindings, fn {name, expression} -> {name, value(expression, state)} end)

    inner = %{
      state
      | locals: locals,
        root: %{},
        contexts: [%{}],
        loops: [],
        registers: %{counters: %{}, cycles: %{}, ifchanged: nil}
    }

    {iodata, _inner} = loop(items, bind, body, false, inner)
    {iodata, state}
  end

  defp statement({:liquid_ifchanged, body}, state) do
    {iodata, inner} = statements(body, state)
    changed_output(iodata, inner)
  catch
    {control, iodata, inner} when control in [:break, :continue] ->
      {iodata, inner} = changed_output(iodata, inner)
      throw({control, iodata, inner})
  end

  defp statement({:with, value, bind, body, else_body, context?}, state) do
    value = value(value, state)

    cond do
      truthy?(value, state) ->
        inner = if bind, do: put_local(state, bind, value), else: state
        inner = if context?, do: %{inner | contexts: [value | inner.contexts]}, else: inner
        {iodata, inner} = statements(body, inner)
        {iodata, %{inner | contexts: state.contexts}}

      else_body ->
        statements(else_body, state)

      true ->
        {[], state}
    end
  end

  # Names set for a block, and what they and any set in it had before after it.
  defp statement({:let, bindings, body}, state) do
    values = Enum.map(bindings, fn {name, expression} -> {name, value(expression, state)} end)

    {iodata, inner} =
      statements(body, Enum.reduce(values, state, fn {n, v}, s -> put_local(s, n, v) end))

    {iodata, %{inner | locals: state.locals}}
  end

  defp statement({:assign, name, expression}, state),
    do: {[], put_local(state, name, value(expression, state))}

  defp statement({:autoescape, expression, body}, state) do
    inner = %{state | autoescape: truthy?(value(expression, state), state)}
    {iodata, inner} = statements(body, inner)
    {iodata, restore_autoescape(inner, state)}
  catch
    {control, iodata, inner} when control in [:break, :continue] ->
      throw({control, iodata, restore_autoescape(inner, state)})
  end

  defp statement({:capture, name, body}, state) do
    {iodata, state} =
      try do
        statements(body, state)
      catch
        # What a capture holds isn't written, even when a break ends the template in it.
        {control, _iodata, inner} when control in [:break, :continue] ->
          throw({control, [], inner})
      end

    {[], put_local(state, name, IO.iodata_to_binary(iodata))}
  end

  defp statement(control, state) when control in [:break, :continue],
    do: throw({control, [], state})

  defp statement({:block, _name, body}, state), do: statements(body, state)

  defp statement({:macro, name, params, body}, state),
    do: {[], %{state | macros: Map.put(state.macros, name, {params, body})}}

  defp statement({:macro_module, body, bindings, context?}, state) do
    root = if context?, do: state.root, else: %{}
    locals = if context?, do: state.locals, else: %{}
    inner = %{state | root: root, contexts: [root], locals: locals, macros: %{}}
    {_iodata, inner} = statements(body, inner)
    environment = Map.take(inner, [:root, :contexts, :locals, :macros])

    exports =
      for {name, {params, body}} <- inner.macros,
          not String.starts_with?(name, "_"),
          into: %{},
          do: {name, {params, body, environment}}

    imported =
      case bindings do
        {:namespace, prefix} ->
          Map.new(exports, fn {name, target} -> {prefix <> "." <> name, target} end)

        {:names, names} ->
          Map.new(names, fn {name, alias_name} ->
            case Map.fetch(exports, name) do
              {:ok, target} -> {alias_name, target}
              :error -> error("Imported macro #{name} is undefined", state)
            end
          end)
      end

    {[], %{state | macros: Map.merge(state.macros, imported)}}
  end

  # Liquid's cycle: the next of its values, each time it's written. A group shared by cycles of
  # different lengths goes on from its turn, and writes nothing past the end, then starts over.
  defp statement({:cycle, group, values, escape}, state) do
    key = value(group, state)
    turn = Map.get(state.registers.cycles, key, 0)
    next = if turn + 1 < length(values), do: turn + 1, else: 0
    state = put_in(state.registers.cycles[key], next)

    case Enum.at(values, turn) do
      nil -> {[], state}
      value -> statement({:output, value, escape}, state)
    end
  end

  defp statement({:django_cycle, key, values, name, silent, escape}, state) do
    turn = Map.get(state.registers.cycles, key, 0)
    next = rem(turn + 1, length(values))
    output = value(Enum.at(values, turn), state)
    state = put_in(state.registers.cycles[key], next)
    state = if name, do: put_local(state, name, output), else: state

    if silent, do: {[], state}, else: statement({:output, {:literal, output}, escape}, state)
  end

  # Liquid's increment writes its counter, then adds 1; decrement takes 1, then writes it. A
  # counter starts at the data's number of its name, or 0, and is read by its name.
  defp statement({:counter, name, kind}, state) do
    current =
      case Map.fetch(state.registers.counters, name) do
        {:ok, count} -> count
        :error -> with n when not is_number(n) <- state.runtime.lookup(state.root, name), do: 0
      end

    {written, stored} =
      if kind == :increment, do: {current, current + 1}, else: {current - 1, current - 1}

    {state.runtime.text(written), put_in(state.registers.counters[name], stored)}
  end

  # Liquid's tablerow: a table row of `cols` cells, each the body for an item.
  defp statement({:tablerow, list, bind, cols, body}, state) do
    items = state.runtime.items(value(list, state), bind)
    length = length(items)

    cols =
      if cols,
        do: trunc(state.runtime.call("plus", [value(cols, state), 0], %{}) |> elem(1)),
        else: length

    cols = if cols > 0, do: cols, else: length

    {cells, state} =
      items
      |> Enum.with_index()
      |> Enum.reduce_while({[], state}, fn {item, index}, {acc, state} ->
        col0 = rem(index, cols)
        loop = %{index0: index, length: length, col0: col0, cols: cols, row: div(index, cols) + 1}
        inner = bind(%{state | loops: [loop | state.loops]}, bind, item)

        open =
          if col0 == 0,
            do: [if(index > 0, do: "</tr>", else: ""), ~s(<tr class="row#{loop.row}">)],
            else: []

        cell = fn iodata -> [open, ~s(<td class="col#{col0 + 1}">), iodata, "</td>"] end

        try do
          {iodata, inner} = statements(body, inner)
          {:cont, {[acc | cell.(iodata)], restore(inner, state)}}
        catch
          {:continue, iodata, inner} -> {:cont, {[acc | cell.(iodata)], restore(inner, state)}}
          {:break, iodata, inner} -> {:halt, {[acc | cell.(iodata)], restore(inner, state)}}
        end
      end)

    {if(items == [], do: [], else: [cells, "</tr>"]), state}
  end

  defp statement(statement, state), do: error("#{inspect(statement)} can't be rendered", state)

  defp render_section(value, inverted?, body, state) do
    case {truthy?(value, state), inverted?} do
      {false, true} -> statements(body, state)
      {true, false} -> section(List.wrap(value), body, state)
      _ -> {[], state}
    end
  end

  defp render_block_override(source, target, state) do
    intrinsic = common_indent(target.source)
    indent = if intrinsic == "", do: target.indent, else: intrinsic
    old = common_indent(source.source)

    text =
      source.source
      |> String.split("\n")
      |> Enum.map_join("\n", fn
        "" -> ""
        line -> indent <> String.replace_prefix(line, old, "")
      end)

    text =
      if target.newline? and text != "" and not String.ends_with?(text, "\n"),
        do: text <> "\n",
        else: text

    check_partial_depth!(state)

    case Braces.Mustache.parse_ir(text, source.open, source.close, source.escape) do
      {:ok, %IR{body: body}} ->
        {iodata, inner} = statements(body, %{state | partial_depth: state.partial_depth + 1})
        {iodata, %{inner | partial_depth: state.partial_depth}}

      {:error, error} ->
        throw({:partial_error, error})
    end
  end

  defp common_indent(text) do
    text
    |> String.split("\n")
    |> Enum.reject(&(String.trim(&1) == ""))
    |> Enum.map(fn line -> line |> String.split(~r/[^ \t]/, parts: 2) |> hd() end)
    |> Enum.reduce(nil, fn indent, shortest ->
      if shortest == nil do
        indent
      else
        size = :binary.longest_common_prefix([indent, shortest])
        binary_part(indent, 0, size)
      end
    end)
    |> Kernel.||("")
  end

  defp render_partial(target, indent, state) do
    name = if is_binary(target), do: target, else: value(target, state)

    if is_binary(name) do
      check_partial_depth!(state)

      case state.load_partial.(name, indent) do
        {:ok, %IR{body: body}} ->
          {iodata, inner} = statements(body, %{state | partial_depth: state.partial_depth + 1})
          {iodata, %{inner | partial_depth: state.partial_depth}}

        :missing ->
          {[], state}

        {:error, error} ->
          throw({:partial_error, error})
      end
    else
      {[], state}
    end
  end

  defp mustache_expand(source, open, close, escape, state) when is_binary(source) do
    check_partial_depth!(state)

    case Braces.Mustache.parse_ir(source, open, close, escape) do
      {:ok, %IR{body: body}} ->
        {iodata, _inner} = statements(body, %{state | partial_depth: state.partial_depth + 1})
        iodata

      {:error, error} ->
        throw({:partial_error, error})
    end
  end

  defp mustache_expand(_source, _open, _close, _escape, state),
    do: error("A Mustache lambda must return template source as a string", state)

  defp check_partial_depth!(state) do
    if state.partial_depth >= 256 do
      throw(
        {:partial_error, RenderError.exception(description: "Partials nest more than 256 deep")}
      )
    end
  end

  defp section(items, body, state) do
    Enum.map_reduce(items, state, fn item, inner ->
      {iodata, inner} = statements(body, %{inner | contexts: [item | state.contexts]})
      {iodata, %{inner | contexts: state.contexts}}
    end)
  end

  defp loop(items, bind, body, context?, state) do
    length = length(items)
    saved = saved_names(state, bind)

    {iodata, state} =
      items
      |> Enum.with_index()
      |> Enum.reduce_while({[], state}, fn {item, index}, {acc, state} ->
        frame = %{index0: index, length: length, items: items, bind: bind}

        inner =
          %{state | loops: [frame | state.loops]}
          |> bind(bind, item)

        inner = if context?, do: %{inner | contexts: [item | inner.contexts]}, else: inner

        try do
          {iodata, inner} = statements(body, inner)
          {:cont, {[acc | iodata], restore(inner, state)}}
        catch
          {:continue, iodata, inner} -> {:cont, {[acc | iodata], restore(inner, state)}}
          {:break, iodata, inner} -> {:halt, {[acc | iodata], restore(inner, state)}}
        end
      end)

    # The loop's own names have what they had before it, as in Jinja and LiquidJS.
    {iodata, unbind(state, saved)}
  end

  defp saved_names(state, bind),
    do: Map.new(bound_names(bind), &{&1, Map.fetch(state.locals, &1)})

  defp bound_names(nil), do: []
  defp bound_names({:item, name}), do: [name]
  defp bound_names({:pair, key, name}), do: [key, name]

  defp unbind(state, saved) do
    locals =
      Enum.reduce(saved, state.locals, fn
        {name, {:ok, value}}, locals -> Map.put(locals, name, value)
        {name, :error}, locals -> Map.delete(locals, name)
      end)

    %{state | locals: locals}
  end

  # After a turn: the loop's variables set, its context and loop data gone.
  defp restore(inner, outer), do: %{inner | loops: outer.loops, contexts: outer.contexts}

  defp bind(state, nil, _item), do: state
  defp bind(state, {:item, name}, item), do: put_local(state, name, item)

  defp bind(state, {:pair, key, name}, item) do
    {k, v} =
      case item do
        [k, v] -> {k, v}
        {k, v} -> {k, v}
        v -> {Enum.at(state.loops, 0).index0, v}
      end

    state |> put_local(key, k) |> put_local(name, v)
  end

  defp put_local(state, name, value), do: %{state | locals: Map.put(state.locals, name, value)}

  defp output_value({:path, base, segments}, %{strict: true} = state) do
    root = base(base, segments, state)
    Braces.Handlebars.Renderer.__strict_path__(root, segments, state.loc)
  end

  defp output_value(expression, state), do: value(expression, state)

  defp write_value(value, escape, %{write: true} = state),
    do: state.runtime.write(value, escape, state)

  defp write_value(value, :dynamic, state),
    do: write_value(value, state.autoescape == true, state)

  defp write_value(value, escape, state) do
    text =
      if state.mustache_lambdas and is_function(value, 0) do
        value.() |> mustache_expand("{{", "}}", true, state) |> IO.iodata_to_binary()
      else
        state.runtime.text(plain_value(value, state))
      end

    if escape and state.escape, do: state.runtime.escape(text), else: text
  end

  ## Values

  defp value({:literal, value}, state), do: MutableList.wrap(value, state.mutable_lists)

  defp value({:path, base, segments}, state),
    do: get(base(base, segments, state), segments, state)

  defp value({:get, value, segments}, state), do: get(value(value, state), segments, state)

  # Jinja's loop.changed(x): x differs from x with the loop's names set to the item before.
  defp value({:changed, args}, state) do
    case state.loops do
      [%{index0: index, items: items, bind: bind} = loop | outer] when index > 0 ->
        before =
          %{state | loops: [%{loop | index0: index - 1} | outer]}
          |> bind(bind, Enum.at(items, index - 1))

        Enum.map(args, &value(&1, before)) != Enum.map(args, &value(&1, state))

      _first ->
        true
    end
  end

  defp value({:loop, field, up}, state) do
    case Enum.at(state.loops, up) do
      nil -> nil
      loop -> loop_field(field, loop)
    end
  end

  defp value({:not, value}, state), do: not truthy?(value(value, state), state)

  defp value({:cond, test, a, b}, state),
    do: if(truthy?(value(test, state), state), do: value(a, state), else: value(b, state))

  defp value({:list, items}, state),
    do: items |> Enum.map(&value(&1, state)) |> MutableList.wrap(state.mutable_lists)

  defp value({:jinja_list_pop, receiver, index}, state) do
    case MutableList.pop(value(receiver, state), value(index, state)) do
      {:ok, item} -> item
      {:error, description} -> error(description, state)
    end
  end

  # The items of a list for which a condition is true, with the loop's names set to each.
  defp value({:select, list, bind, condition}, state) do
    list
    |> value(state)
    |> state.runtime.items(bind)
    |> Enum.with_index()
    |> Enum.filter(fn {item, index} ->
      inner = bind(%{state | loops: [%{index0: index, length: 0} | state.loops]}, bind, item)
      truthy?(value(condition, inner), state)
    end)
    |> Enum.map(&elem(&1, 0))
  end

  # Each item's value of an expression, with the item named by `bind`.
  defp value({:collect, list, bind, expression}, state) do
    list
    |> value(state)
    |> state.runtime.items(bind)
    |> Enum.with_index()
    |> Enum.map(fn {item, index} ->
      inner = bind(%{state | loops: [%{index0: index, length: 0} | state.loops]}, bind, item)
      value(expression, inner)
    end)
  end

  defp value({:map, pairs}, state),
    do: Map.new(pairs, fn {key, value} -> {value(key, state), value(value, state)} end)

  # A macro: its body, with its parameters set from the arguments, or their defaults, and
  # the variables where it's called. What it writes isn't escaped again.
  defp value({:macro_call, name, args, kwargs, caller}, state) do
    case state.macros do
      %{^name => macro} ->
        {params, body, scope} = macro_scope(macro, state)
        args = Enum.map(args, &value(&1, state))
        kwargs = Map.new(kwargs, fn {key, value} -> {key, value(value, state)} end)

        locals =
          params
          |> Enum.with_index()
          |> Enum.reduce(scope.locals, fn {{param, default}, index}, locals ->
            value =
              cond do
                index < length(args) -> Enum.at(args, index)
                is_map_key(kwargs, param) -> kwargs[param]
                default != nil -> value(default, %{scope | locals: locals})
                true -> nil
              end

            Map.put(locals, param, value)
          end)

        # A macro that names caller as a parameter has it, true, when a {% call %} calls it.
        locals =
          if caller && Enum.any?(params, &(elem(&1, 0) == "caller")),
            do: Map.put(locals, "caller", true),
            else: locals

        inner = %{scope | locals: locals, loops: [], caller: caller && {caller, state}}
        rendered(body, inner)

      _macros ->
        error("#{name} is undefined", state)
    end
  end

  # caller() in a macro: the body of the {% call %} that called it, where it was called.
  defp value({:caller, args}, %{caller: {{params, body}, outer}} = state) do
    args = Enum.map(args, &value(&1, state))

    locals =
      params
      |> Enum.with_index()
      |> Enum.reduce(outer.locals, fn {param, index}, locals ->
        Map.put(locals, param, Enum.at(args, index))
      end)

    rendered(body, %{outer | locals: locals, macros: Map.merge(outer.macros, state.macros)})
  end

  defp value({:caller, _args}, state), do: error("caller is undefined", state)

  defp value({:and, a, b}, state) do
    a = value(a, state)
    if truthy?(a, state), do: value(b, state), else: a
  end

  defp value({:or, a, b}, state) do
    a = value(a, state)
    if truthy?(a, state), do: a, else: value(b, state)
  end

  defp value({:default, value, fallback, mode}, state) do
    value = value(value, state)

    fallback? =
      case mode do
        :missing -> value in [nil, :undefined]
        :falsy -> not truthy?(value, state)
        :empty -> value in [nil, false, "", []] or value == %{}
      end

    if fallback?, do: value(fallback, state), else: value
  end

  defp value({:django_library_call, name, target, args}, state),
    do: helper(name, target, Enum.map(args, &value(&1, state)), %{}, state)

  defp value({:liquid_operator, name, left, right}, state) do
    case state.operators do
      %{^name => operator} ->
        call_helper(operator, [value(left, state), value(right, state)], state)

      _ ->
        error("Liquid operator #{name} isn't configured", state)
    end
  end

  defp value({:call, name, args, kwargs}, state) do
    arity = length(args) + 1
    imported = Map.get(state.imports, name, %{})
    custom = Map.get(imported, arity) || Map.get(state.helpers, name)
    target = custom || Map.get(state.builtins, name)
    args = filter_args(target, args, state)
    kwargs = Map.new(kwargs, fn {key, arg} -> {key, plain_value(value(arg, state), state)} end)

    result =
      if custom,
        do: helper(name, custom, args, kwargs, state),
        else: builtin_filter(name, args, kwargs, state)

    MutableList.wrap(result, state.mutable_lists)
  end

  defp value({:data, name}, %{write: true} = state),
    do: state.runtime.lookup(state.syntax_data, name)

  defp value({:data, name}, state), do: error("@#{name} can't be rendered", state)

  defp macro_scope({params, body}, state), do: {params, body, state}

  defp macro_scope({params, body, environment}, state),
    do: {params, body, Map.merge(state, environment)}

  # Python dictionaries keep the insertion order of their keys, even when a later
  # entry replaces a value. Preserve that order when a literal feeds xmlattr.
  defp filter_args({Braces.Jinja.Helpers, :xmlattr}, [{:map, pairs} | rest], state) do
    entries =
      Enum.map(pairs, fn {key, item} ->
        {value(key, state), plain_value(value(item, state), state)}
      end)

    values = Map.new(entries)

    ordered =
      entries
      |> Enum.uniq_by(&elem(&1, 0))
      |> Enum.map(fn {key, _item} -> {key, Map.fetch!(values, key)} end)

    [ordered | filter_args(nil, rest, state)]
  end

  defp filter_args(_target, args, state),
    do: Enum.map(args, &plain_value(value(&1, state), state))

  defp plain_value(value, %{mutable_lists: nil}), do: value
  defp plain_value(value, _state), do: MutableList.unwrap(value)

  defp builtin_filter(name, args, kwargs, state) do
    case Map.fetch(state.builtins, name) do
      {:ok, helper} ->
        case runtime_filter(name, args, kwargs, state) do
          {:ok, value} -> value
          {:error, description} -> error(description, state)
          :default -> helper(name, helper, args, kwargs, state)
          {:default, args} -> helper(name, helper, args, kwargs, state)
        end

      :error ->
        runtime_call(name, args, kwargs, state)
    end
  end

  defp get(:undefined, [_key | _rest], %{runtime: Braces.Jinja.Runtime.Jinja} = state),
    do: error("Cannot look up a property of an undefined value", state)

  defp get(%SafeString{}, ["__class__", "__name__"], %{runtime: Braces.Jinja.Runtime.Jinja}),
    do: "Markup"

  defp get(text, ["__class__", "__name__"], %{runtime: Braces.Jinja.Runtime.Jinja})
       when is_binary(text),
       do: "str"

  defp get(value, [segment | rest], %{runtime: Braces.Jinja.Runtime.Jinja} = state) do
    key = if is_binary(segment), do: segment, else: value(segment, state)

    next =
      case Braces.Jinja.Runtime.fetch(value, key) do
        {:ok, item} -> item
        :error -> :undefined
      end

    get(next, rest, state)
  end

  defp get(value, segments, state) do
    Enum.reduce(segments, value, fn segment, value ->
      key = if is_binary(segment), do: segment, else: value(segment, state)
      state.runtime.lookup(value, key)
    end)
  end

  defp rendered(body, state) do
    {iodata, _state} = statements(body, state)
    if state.autoescape == false, do: IO.iodata_to_binary(iodata), else: Braces.HTML.safe(iodata)
  end

  defp restore_autoescape(inner, state),
    do: %{inner | autoescape: state.autoescape, locals: state.locals, macros: state.macros}

  defp runtime_filter(name, args, kwargs, %{runtime: runtime}) do
    if function_exported?(runtime, :filter, 3),
      do: runtime.filter(name, args, kwargs),
      else: :default
  end

  defp runtime_call(name, args, kwargs, state) do
    case state.runtime.call(name, args, kwargs) do
      {:ok, value} -> value
      {:error, description} -> error(description, state)
    end
  end

  defp helper(name, target, args, kwargs, state) do
    options = %Options{
      name: name,
      hash: kwargs,
      data: %{"root" => plain_value(state.root, state)},
      this: plain_value(hd(state.contexts), state),
      loc: state.loc && %{start: state.loc},
      render: fn _kind, _value, _opts -> "" end
    }

    arguments = args ++ [options]

    case target do
      function when is_function(function, length(arguments)) ->
        call_helper(function, arguments, state)

      {module, function} = target ->
        if Code.ensure_loaded?(module) and function_exported?(module, function, length(arguments)),
          do: call_helper(target, arguments, state),
          else: error("#{name} doesn't take #{length(args) - 1} arguments", state)

      _function ->
        error("#{name} doesn't take #{length(args) - 1} arguments", state)
    end
  end

  # A filter's ArgumentError is the template's error.
  defp call_helper(function, arguments, state) do
    case function do
      {module, name} -> apply(module, name, arguments)
      function -> apply(function, arguments)
    end
  rescue
    error in ArgumentError -> error(Exception.message(error), state)
  end

  defp base(:root, [name | _segments], %{registers: %{counters: counters}})
       when is_map_key(counters, name),
       do: %{name => counters[name]}

  defp base(:root, _segments, state), do: state.root
  defp base(:this, _segments, state), do: hd(state.contexts)
  defp base({:up, n}, _segments, state), do: Enum.at(state.contexts, n)
  # A variable that isn't set yet is the data's value of its name, as in Liquid, where a
  # variable set later in a template reads the data until it's set.
  defp base({:local, name}, _segments, state) do
    case state.locals do
      %{^name => value} -> value
      _locals -> Map.get(state.registers.counters, name) || state.runtime.lookup(state.root, name)
    end
  end

  defp base(:search, [first | _segments], state) do
    present? =
      if function_exported?(state.runtime, :fetch, 2),
        do: &match?({:ok, _}, state.runtime.fetch(&1, first)),
        else: &(state.runtime.lookup(&1, first) != nil)

    Enum.find(state.contexts, hd(state.contexts), present?)
  end

  defp loop_field(:index0, loop), do: loop.index0
  defp loop_field(:index, loop), do: loop.index0 + 1
  defp loop_field(:revindex0, loop), do: loop.length - loop.index0 - 1
  defp loop_field(:revindex, loop), do: loop.length - loop.index0
  defp loop_field(:first, loop), do: loop.index0 == 0
  defp loop_field(:last, loop), do: loop.index0 == loop.length - 1
  defp loop_field(:length, loop), do: loop.length
  defp loop_field(:col, loop), do: loop[:col0] && loop.col0 + 1
  defp loop_field(:col0, loop), do: loop[:col0]
  defp loop_field(:col_first, loop), do: loop[:col0] == 0

  defp loop_field(:col_last, loop),
    do: loop[:col0] != nil and loop.col0 == loop.cols - 1

  defp loop_field(:row, loop), do: loop[:row]

  defp loop_field(:previtem, %{index0: index, items: items}) when index > 0,
    do: Enum.at(items, index - 1)

  defp loop_field(:nextitem, %{index0: index, items: items}), do: Enum.at(items, index + 1)

  # Jinja's `loop` as a value: its variables by name.
  defp loop_field(:object, loop) do
    Map.new(~w(index index0 revindex revindex0 first last length previtem nextitem)a, fn field ->
      {Atom.to_string(field), loop_field(field, loop)}
    end)
  end

  defp loop_field(_field, _loop), do: nil

  defp changed_output(iodata, state) do
    output = IO.iodata_to_binary(iodata)

    if output == state.registers.ifchanged,
      do: {[], state},
      else: {iodata, put_in(state.registers.ifchanged, output)}
  end

  defp truthy?(%MutableList{} = list, state), do: truthy?(MutableList.items(list), state)
  defp truthy?(value, state), do: state.runtime.truthy?(value, state.truth)

  defp error(description, state), do: throw({:render_error, description, state.loc})
end
