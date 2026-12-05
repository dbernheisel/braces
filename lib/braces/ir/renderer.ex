defmodule Braces.IR.Renderer do
  @moduledoc false
  # Renders a Braces.IR with data, as the language it was read from does: `runtime` is the
  # language's module of how values behave (see Braces.Liquid.Runtime): which are true, how
  # they're written, compared and looked up, and its filters. Variables are set as the template
  # runs, so one set in a loop has the value of its last turn after it.
  #
  # Helpers given as `helpers:` (modules that use Braces.Handlebars.Helpers) are called for
  # the calls the runtime doesn't know, with a Braces.Handlebars.Helpers.Options last. A
  # runtime with `filter/3` takes a call to a filter of Braces.Filters first, to write values
  # its own way: it gives `{:ok, value}`, or `:default` for Braces.Filters' own, or
  # `{:default, args}` for Braces.Filters' own with those arguments.

  alias Braces.IR
  alias Braces.Handlebars.Helpers.Options
  alias Braces.Handlebars.RenderError

  def render(%IR{body: body, truth: truth}, data, runtime, opts \\ []) do
    # Loaded, so that function_exported?/3 sees the runtime's optional functions.
    Code.ensure_loaded!(runtime)

    state = %{
      truth: truth,
      runtime: runtime,
      helpers: Braces.Handlebars.Renderer.helpers(opts[:helpers]),
      root: data,
      contexts: [data],
      locals: %{},
      counters: %{},
      cycles: %{},
      macros: %{},
      caller: nil,
      loops: [],
      loc: nil
    }

    {iodata, _state} = statements(body, state)
    {:ok, iodata}
  catch
    {:render_error, description, loc} ->
      {:error, RenderError.exception(description: description, loc: loc && %{start: loc})}

    # A break or continue outside a loop ends the template, as in Liquid.
    {control, iodata, _state} when control in [:break, :continue] ->
      {:ok, iodata}
  end

  ## Statements: each gives iodata and the state after it.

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

  defp statement({:output, expression, escape}, state) do
    value = value(expression, state)
    text = state.runtime.text(value)

    if escape and not safe?(value),
      do: {state.runtime.escape(text), state},
      else: {text, state}
  end

  defp statement({:if, branches, else_body}, state) do
    case Enum.find(branches, fn {condition, _body} -> truthy?(value(condition, state), state) end) do
      {_condition, body} -> statements(body, state)
      nil when else_body != nil -> statements(else_body, state)
      nil -> {[], state}
    end
  end

  defp statement({:for, list, bind, body, else_body, context?}, state) do
    items = state.runtime.items(value(list, state), bind)

    if items == [] do
      if else_body, do: statements(else_body, state), else: {[], state}
    else
      loop(items, bind, body, context?, state)
    end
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

  # Liquid's cycle: the next of its values, each time it's written. A group shared by cycles of
  # different lengths goes on from its turn, and writes nothing past the end, then starts over.
  defp statement({:cycle, group, values, escape}, state) do
    key = value(group, state)
    turn = Map.get(state.cycles, key, 0)
    next = if turn + 1 < length(values), do: turn + 1, else: 0
    state = %{state | cycles: Map.put(state.cycles, key, next)}

    case Enum.at(values, turn) do
      nil -> {[], state}
      value -> statement({:output, value, escape}, state)
    end
  end

  # Liquid's increment writes its counter, then adds 1; decrement takes 1, then writes it. A
  # counter starts at the data's number of its name, or 0, and is read by its name.
  defp statement({:counter, name, kind}, state) do
    current =
      case Map.fetch(state.counters, name) do
        {:ok, count} -> count
        :error -> with n when not is_number(n) <- state.runtime.lookup(state.root, name), do: 0
      end

    {written, stored} =
      if kind == :increment, do: {current, current + 1}, else: {current - 1, current - 1}

    {state.runtime.text(written), %{state | counters: Map.put(state.counters, name, stored)}}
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

  ## Values

  defp value({:literal, value}, _state), do: value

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

  defp value({:list, items}, state), do: Enum.map(items, &value(&1, state))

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
      %{^name => {params, body}} ->
        args = Enum.map(args, &value(&1, state))
        kwargs = Map.new(kwargs, fn {key, value} -> {key, value(value, state)} end)

        locals =
          params
          |> Enum.with_index()
          |> Enum.reduce(state.locals, fn {{param, default}, index}, locals ->
            value =
              cond do
                index < length(args) -> Enum.at(args, index)
                is_map_key(kwargs, param) -> kwargs[param]
                default != nil -> value(default, %{state | locals: locals})
                true -> nil
              end

            Map.put(locals, param, value)
          end)

        # A macro that names caller as a parameter has it, true, when a {% call %} calls it.
        locals =
          if caller && Enum.any?(params, &(elem(&1, 0) == "caller")),
            do: Map.put(locals, "caller", true),
            else: locals

        inner = %{state | locals: locals, loops: [], caller: caller && {caller, state}}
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
        :missing -> value == nil
        :falsy -> not truthy?(value, state)
        :empty -> value in [nil, false, "", []] or value == %{}
      end

    if fallback?, do: value(fallback, state), else: value
  end

  defp value({:call, name, args, kwargs}, state) do
    args = Enum.map(args, &value(&1, state))
    kwargs = Map.new(kwargs, fn {key, value} -> {key, value(value, state)} end)

    case state.helpers do
      %{^name => {Braces.Filters, _function} = helper} ->
        case runtime_filter(name, args, kwargs, state) do
          {:ok, value} -> value
          {:error, description} -> error(description, state)
          :default -> helper(name, helper, args, kwargs, state)
          {:default, args} -> helper(name, helper, args, kwargs, state)
        end

      %{^name => helper} ->
        helper(name, helper, args, kwargs, state)

      _helpers ->
        runtime_call(name, args, kwargs, state)
    end
  end

  defp value({:data, name}, state), do: error("@#{name} can't be rendered", state)

  defp get(value, segments, state) do
    Enum.reduce(segments, value, fn segment, value ->
      key = if is_binary(segment), do: segment, else: value(segment, state)
      state.runtime.lookup(value, key)
    end)
  end

  defp rendered(body, state) do
    {iodata, _state} = statements(body, state)
    %Braces.Handlebars.SafeString{value: IO.iodata_to_binary(iodata)}
  end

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

  defp helper(name, {module, function}, args, kwargs, state) do
    options = %Options{
      name: name,
      hash: kwargs,
      data: %{"root" => state.root},
      this: hd(state.contexts),
      loc: state.loc && %{start: state.loc},
      render: fn _kind, _value, _opts -> "" end
    }

    arguments = args ++ [options]

    if function_exported?(module, function, length(arguments)),
      do: call_helper(module, function, arguments, state),
      else: error("#{name} doesn't take #{length(args) - 1} arguments", state)
  end

  # A filter's ArgumentError is the template's error.
  defp call_helper(module, function, arguments, state) do
    apply(module, function, arguments)
  rescue
    error in ArgumentError -> error(Exception.message(error), state)
  end

  defp base(:root, [name | _segments], %{counters: counters}) when is_map_key(counters, name),
    do: %{name => counters[name]}

  defp base(:root, _segments, state), do: state.root
  defp base(:this, _segments, state), do: hd(state.contexts)
  defp base({:up, n}, _segments, state), do: Enum.at(state.contexts, n)
  # A variable that isn't set yet is the data's value of its name, as in Liquid, where a
  # variable set later in a template reads the data until it's set.
  defp base({:local, name}, _segments, state) do
    case state.locals do
      %{^name => value} -> value
      _locals -> Map.get(state.counters, name) || state.runtime.lookup(state.root, name)
    end
  end

  defp base(:search, [first | _segments], state) do
    Enum.find(state.contexts, hd(state.contexts), &(state.runtime.lookup(&1, first) != nil))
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

  defp truthy?(value, state), do: state.runtime.truthy?(value, state.truth)

  defp safe?(%Braces.Handlebars.SafeString{}), do: true
  defp safe?(_value), do: false

  defp error(description, state), do: throw({:render_error, description, state.loc})
end
