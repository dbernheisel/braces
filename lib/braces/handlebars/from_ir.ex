defmodule Braces.Handlebars.FromIR do
  @moduledoc false
  # Prints a Braces.IR as Handlebars, with the Braces.Handlebars.ConversionHelpers helpers for what Handlebars has no
  # syntax for.
  #
  # Handlebars changes the context in every #each and #with, and the IR doesn't, for a Jinja
  # loop: so the printer keeps its frames, one for each #each and #with it has printed, each
  # saying whether the IR's context changed there too, and writes the IR's paths with the
  # `../` that reach the same context.

  alias Braces.Handlebars.{Source, WhitespaceControl}
  alias Braces.{ConversionError, IR}

  def print(%IR{} = ir) do
    ir = IR.liquid_properties(ir)
    state = %{frames: [], truth: ir.truth}
    body = ir |> Braces.IR.Inline.inline() |> Map.fetch!(:body) |> statements(state)
    {:ok, Source.print(%IR{language: :handlebars, body: body |> merge() |> guard(true)})}
  rescue
    error in ArgumentError ->
      {:error, ConversionError.exception(description: Exception.message(error), loc: nil)}
  catch
    {:unsupported, description} ->
      {:error, ConversionError.exception(description: description, loc: nil)}

    {:unsupported, description, loc} ->
      {:error, ConversionError.exception(description: description, loc: %{start: loc})}
  end

  ## Statements

  defp statements(body, state), do: Enum.map(body, &statement(&1, state))

  # A statement's place in the source, for errors.
  defp statement({:django_cycle, _, _, _, _, _}, _state),
    do: unsupported("Django cycle can't be converted")

  defp statement({:at, loc, statement}, state) do
    statement(statement, state)
  catch
    {:unsupported, description} -> throw({:unsupported, description, loc})
  end

  defp statement({:text, text}, _state), do: text(text)

  defp statement({:autoescape, _value, _body}, _state),
    do: unsupported("Handlebars can't preserve runtime autoescaping")

  defp statement({:liquid_ifchanged, _body}, _state),
    do: unsupported("Handlebars can't preserve Liquid ifchanged")

  defp statement({:liquid_render_for, _, _, _, _}, _state),
    do: unsupported("Handlebars can't preserve Liquid render … for")

  defp statement({:macro_import, _, _, _}, _state),
    do: unsupported("Handlebars can't preserve Jinja macro imports")

  defp statement({:output, expression, escape}, state) do
    case expression(expression, state) do
      {:handlebars_call, call} ->
        {:output, Map.put(call, :strip, nil), escape}

      {:handlebars_path, _path} = path ->
        {:output, %{original: path, params: [], hash: nil, strip: nil}, escape}

      literal ->
        # A literal is written as text, as Handlebars would print it, escaped when it's output
        # escaped.
        text = literal_text(literal)
        text(if escape, do: Braces.Handlebars.escape(text), else: text)
    end
  end

  defp statement({:if, [{condition, body} | branches], else_body}, state) do
    {helper, condition} = condition(condition, state)

    inverse =
      case branches do
        [] -> else_body && statements(else_body, state)
        branches -> {:chained, statement({:if, branches, else_body}, state)}
      end

    block(helper, [condition], statements(body, state), inverse)
  end

  defp statement({:for, list, bind, body, else_body, context?}, state) do
    inner = push(state, context?, list)
    list = expression(list, state)

    params =
      case bind do
        nil -> nil
        {:item, name} -> [name]
        {:pair, key, value} -> [value, key]
      end

    block(
      "each",
      [list],
      statements(body, inner),
      else_body && statements(else_body, state),
      params
    )
  end

  defp statement({:with, value, bind, body, else_body, context?}, state) do
    value = expression(value, state)
    inner = push(state, context?, nil)
    params = if bind, do: [bind]

    block(
      "with",
      [value],
      statements(body, inner),
      else_body && statements(else_body, state),
      params
    )
  end

  # Handlebars renders {{#value}} as Mustache renders a section.
  defp statement({:section, {:path, _base, _segments} = value, inverted, body}, state) do
    path = expression(value, state)

    if inverted do
      {:block_call, call, _program, inverse} = block(path, [], [], statements(body, state))
      {:block_call, call, :noop, inverse}
    else
      block(path, [], statements(body, push(state, true, value)), nil)
    end
  end

  defp statement({:section, _value, _inverted, _body}, _state),
    do: unsupported("A section of a value that isn't a path can't be converted")

  defp statement({:assign, name, _value}, _state),
    do: unsupported("Handlebars has no variables: the assignment to #{name} can't be converted")

  defp statement({:capture, name, _body}, _state),
    do: unsupported("Handlebars has no variables: the capture of #{name} can't be converted")

  defp statement(control, _state) when control in [:break, :continue],
    do: unsupported("Handlebars loops can't #{control}")

  # {{> name}}: a partial sees the context, and, given `null`, only its hash.
  defp statement({:partial, name, _indent}, _state) when not is_binary(name),
    do: unsupported("A dynamic Mustache partial can't be converted")

  defp statement(instruction, _state)
       when elem(instruction, 0) in [:mustache_parent, :mustache_block],
       do: unsupported("Mustache inheritance through runtime partials can't be converted")

  defp statement({:partial, name, _indent}, _state),
    do: unsupported("Runtime partial #{name} can't be converted")

  defp statement({:twig_embed, _, _}, _state),
    do: unsupported("Handlebars can't preserve Twig embed")

  defp statement({:hubl_module, _, _, _}, _state),
    do: unsupported("Handlebars can't preserve HubL modules")

  defp statement({:include, _, _, _, :ignore_missing}, _state),
    do: unsupported("Handlebars can't preserve include ignore missing")

  defp statement({:include, name, bindings, scope}, state) do
    params = if scope == :isolated, do: [{:literal, nil}], else: []
    hash = Enum.map(bindings, fn {key, value} -> {key, expression(value, state)} end)
    partial = %{original: partial_name(name), params: params, hash: hash, strip: nil}
    {:partial_call, partial, ""}
  end

  # The block with no name of a layout is the content of the partial block that calls it.
  defp statement({:block, nil, body}, _state) do
    if Enum.all?(body, &blank_text?/1),
      do:
        {:partial_call,
         %{original: path(["partial-block"], data: true), params: [], hash: nil, strip: nil}, ""},
      else: unsupported("Handlebars' {{> @partial-block}} has no content of its own")
  end

  # A layout's block: the inline partial of its name, from the template that calls the
  # layout, or its own content.
  defp statement({:block, name, body}, state),
    do: partial_block(name, statements(body, state))

  defp statement({:extends, name, body, rest}, state) do
    inlines =
      for {:block, block, block_body} <- Enum.map(body, &strip_at/1), block != nil do
        call = %{
          original: path(["inline"]),
          params: [string(block)],
          hash: nil,
          open_strip: nil,
          close_strip: nil,
          inverse_strip: nil
        }

        {:decorator_block, call, program(statements(block_body, state)), :noop}
      end

    content =
      case rest do
        :block -> body |> Enum.reject(&match?({:block, _, _}, strip_at(&1))) |> statements(state)
        :ignore -> []
      end

    partial_block(name, inlines ++ content)
  end

  defp statement({:macro, name, _params, _body}, _state),
    do: unsupported("Handlebars has no macros: #{name} can't be converted")

  defp statement({kind, _, _, _}, _state) when kind == :cycle,
    do: unsupported("Handlebars has no cycle")

  defp statement({:counter, name, _kind}, _state),
    do: unsupported("Handlebars has no counters: #{name} can't be converted")

  defp statement({:tablerow, _list, _bind, _cols, _body}, _state),
    do: unsupported("Handlebars has no tablerow")

  defp statement(:super, _state),
    do: unsupported("Handlebars has no way to write the content of the block one replaces")

  # Handlebars' #if takes Handlebars' truth: another language's is tested with `truthy`.
  defp condition({:not, value}, state) do
    {helper, value} = condition(value, state)
    {if(helper == "if", do: "unless", else: "if"), value}
  end

  defp condition(condition, state) do
    if state.truth == :handlebars or boolean?(condition) or logical?(condition),
      do: {"if", expression(condition, state)},
      else: {"if", truthy(expression(condition, state), state.truth)}
  end

  # and and or test each side in the template's truth.
  defp logical?(expression), do: elem(expression, 0) in [:and, :or]

  # Expressions that give `true` or `false`, true or false in every language.
  @booleans ~w(eq ne gt gte lt lte in is not truthy)
  defp boolean?({:call, name, _args, _kwargs}), do: name in @booleans
  defp boolean?({:not, _value}), do: true
  defp boolean?({:and, a, b}), do: boolean?(a) and boolean?(b)
  defp boolean?({:or, a, b}), do: boolean?(a) and boolean?(b)
  defp boolean?({:loop, field, _up}), do: field in [:first, :last]
  defp boolean?({:literal, value}), do: is_boolean(value)
  defp boolean?(_expression), do: false

  ## Expressions

  defp expression({:django_library_call, name, _target, _args}, _state),
    do: unsupported("The Django library member #{inspect(name)} can't be converted")

  defp expression({:literal, value} = literal, _state)
       when is_binary(value) or is_number(value) or is_boolean(value) or is_nil(value),
       do: literal

  # Handlebars has no literal for [] or {}: Braces.Handlebars.ConversionHelpers' empty_list and empty_map give them.
  defp expression({:literal, []}, _state), do: sub("empty_list", [])
  defp expression({:literal, map}, _state) when map == %{}, do: sub("empty_map", [])

  defp expression({:jinja_list_pop, _receiver, _index}, _state),
    do: unsupported("Handlebars can't preserve Jinja list mutation")

  defp expression({:liquid_operator, operator, _left, _right}, _state),
    do: unsupported("Custom Liquid operator #{operator} can't be converted")

  # a[key] is (lookup a key): the path up to the first computed key, then a lookup for each key.
  defp expression({:path, base, segments}, state) do
    case Enum.split_while(segments, &is_binary/1) do
      {_names, []} ->
        static_path(base, segments, state)

      {names, keys} ->
        Enum.reduce(keys, static_path(base, names, state), fn key, object ->
          key = if is_binary(key), do: string(key), else: expression(key, state)
          sub("lookup", [object, key])
        end)
    end
  end

  defp expression({:get, value, keys}, state) do
    Enum.reduce(keys, expression(value, state), fn key, object ->
      key = if is_binary(key), do: string(key), else: expression(key, state)
      sub("lookup", [object, key])
    end)
  end

  defp expression({:data, name}, _state), do: path([name], data: true)

  defp expression({:loop, field, up}, state) do
    index = loop_data("index", up, state)

    case field do
      :index0 ->
        index

      :index ->
        sub("add", [index, number(1)])

      :first ->
        loop_data("first", up, state)

      :last ->
        loop_data("last", up, state)

      :key ->
        loop_data("key", up, state)

      :length ->
        sub("length", [loop_list(up, state)])

      :revindex ->
        sub("subtract", [sub("length", [loop_list(up, state)]), index])

      :revindex0 ->
        sub("subtract", [
          sub("subtract", [sub("length", [loop_list(up, state)]), index]),
          number(1)
        ])
    end
  end

  defp expression({:not, value}, state), do: sub("not", [truth(value, state)])

  defp expression({:cond, _test, _a, _b}, _state),
    do: unsupported("Handlebars has no inline if: write {{#if}} around the output")

  defp expression({:call, "undefined_test", [{:literal, name}], _kwargs}, _state),
    do: unsupported("The test \"#{name}\" isn't supported")

  defp expression({:call, "tuple", _items, _kwargs}, _state),
    do: unsupported("Handlebars has no list literals")

  defp expression({kind, _items}, _state) when kind in [:list, :map],
    do: unsupported("Handlebars has no list or map literals")

  defp expression({:macro_call, name, _args, _kwargs, _caller}, _state),
    do: unsupported("Handlebars has no macros: #{name} can't be converted")

  defp expression({:caller, _args}, _state), do: unsupported("Handlebars has no macros")
  defp expression({:changed, _args}, _state), do: unsupported("Handlebars has no loop.changed()")

  defp expression({:collect, _list, _bind, _expression}, _state),
    do: unsupported("Handlebars can't map a list by an expression")

  defp expression({:select, _list, _bind, _condition}, _state),
    do: unsupported("Handlebars has no loop filters: write {{#if}} inside the loop")

  defp expression({op, a, b}, state) when op in [:and, :or],
    do: sub(Atom.to_string(op), [truth(a, state), truth(b, state)])

  defp expression({:default, value, fallback, mode}, state) do
    hash =
      case mode do
        :missing -> [{"undefined", {:literal, true}}]
        :empty -> [{"empty", {:literal, true}}]
        :falsy when state.truth == :python -> []
        :falsy -> [{"truth", string(to_string(state.truth))}]
      end

    sub("default", [expression(value, state), expression(fallback, state)], hash)
  end

  defp expression({:call, "python_slice", _args, _kwargs}, _state),
    do: unsupported("Handlebars has no slices like Python's")

  defp expression({:call, "range", _args, _kwargs}, _state),
    do: unsupported("Handlebars has no range")

  defp expression({:call, "force_escape", _args, _kwargs}, _state),
    do: unsupported("Handlebars has no equivalent for forced HTML escaping")

  defp expression({:call, name, args, kwargs}, state) do
    sub(
      name,
      Enum.map(args, &expression(&1, state)),
      Enum.map(kwargs, fn {key, value} -> {key, expression(value, state)} end)
    )
  end

  defp static_path(base, segments, state) do
    parts = Enum.map(segments, &segment/1)

    case base do
      :this -> context_path(0, parts, state)
      {:up, n} -> context_path(n, parts, state)
      :root when state.frames == [] and length(parts) == 1 -> this_path(hd(parts))
      :root when state.frames == [] -> path(parts)
      :root -> path(["root" | parts], data: true)
      {:local, name} -> path([name | parts])
      :search when state.frames == [] -> context_path(0, parts, state)
      :search -> unsupported("Handlebars doesn't look names up through the enclosing contexts")
    end
  end

  # Braces.Handlebars.ConversionHelpers' not, and and or take Python's truth.
  defp truth(value, %{truth: truth} = state) when truth in [:python, :handlebars],
    do: expression(value, state)

  defp truth(value, state) do
    if boolean?(value) or logical?(value),
      do: expression(value, state),
      else: truthy(expression(value, state), state.truth)
  end

  defp truthy(value, :python), do: sub("truthy", [value])
  defp truthy(value, truth), do: sub("truthy", [value, string(to_string(truth))])

  defp segment(segment) when is_binary(segment), do: segment

  defp segment(_expression),
    do: unsupported("Handlebars paths can't hold an expression: use the lookup helper")

  ## Frames

  # A frame for each #each or #with printed: whether the IR's context changed there, and the
  # loop's list, or nil for a #with.
  defp push(state, context?, list) do
    %{state | frames: [%{context: context?, loop: list != nil, list: list} | state.frames]}
  end

  # The IR context `n` changes out is the Handlebars context past its `n` changes, and past
  # the frames around it where only Handlebars changed context.
  defp context_path(n, parts, state) do
    depth = depth(state.frames, n, 0)

    case parts do
      [] -> path([], this: true, depth: depth)
      [name] when depth == 0 -> this_path(name)
      parts -> path(parts, depth: depth)
    end
  end

  # {{title}} would call the Braces.Handlebars.ConversionHelpers helper title: {{this.title}} reads the data.
  @filter_helpers Braces.Handlebars.ConversionHelpers.__braces_helpers__() |> Map.keys()

  defp this_path(name) do
    if name in @filter_helpers or name in ~w(if unless each with lookup log),
      do: path([name], this: true),
      else: path([name])
  end

  defp depth([%{context: true} | _frames], 0, depth), do: depth
  defp depth([%{context: false} | frames], n, depth), do: depth(frames, n, depth + 1)
  defp depth([%{context: true} | frames], n, depth), do: depth(frames, n - 1, depth + 1)
  defp depth([], 0, depth), do: depth
  defp depth([], _n, _depth), do: unsupported("A path reaches out past the template's data")

  # Only #each makes a data frame, so `@../index` is the index of the loop out from this one.
  defp loop_data(name, up, state) do
    if Enum.count(state.frames, & &1.loop) <= up,
      do: unsupported("A loop variable is outside its loop")

    path([name], data: true, depth: up)
  end

  # A loop's list, read from inside the loop: its paths reach out past the contexts and loops
  # in between.
  defp loop_list(up, state), do: loop_list(state.frames, up, 0, 0, state)

  defp loop_list([%{loop: true} = frame | _frames], 0, contexts, loops, state) do
    contexts = if frame.context, do: contexts + 1, else: contexts
    expression(Braces.IR.shift(frame.list, contexts, loops + 1), state)
  end

  defp loop_list([frame | frames], up, contexts, loops, state) do
    contexts = if frame.context, do: contexts + 1, else: contexts
    {up, loops} = if frame.loop, do: {up - 1, loops + 1}, else: {up, loops}
    loop_list(frames, up, contexts, loops, state)
  end

  defp loop_list([], _up, _contexts, _loops, _state),
    do: unsupported("A loop variable is outside its loop")

  defp text(value), do: {:text, value}
  defp string(value), do: {:literal, value}

  defp partial_name({:literal, name}) when is_binary(name), do: path([name])
  defp partial_name(_name), do: unsupported("A partial's name must be a string")

  defp partial_block(name, body) do
    name = partial_name(if(is_binary(name), do: {:literal, name}, else: name))
    partial = %{original: name, params: [], hash: nil, open_strip: nil, close_strip: nil}
    {:partial_block_call, partial, program(body), []}
  end

  defp strip_at({:at, _loc, statement}), do: strip_at(statement)
  defp strip_at(statement), do: statement

  defp blank_text?({:at, _loc, statement}), do: blank_text?(statement)
  defp blank_text?({:text, text}), do: String.trim(text) == ""
  defp blank_text?(_statement), do: false
  defp number(value), do: {:literal, value}

  defp path(parts, opts \\ []) do
    {:handlebars_path,
     %{
       parts: parts,
       data: Keyword.get(opts, :data, false),
       depth: Keyword.get(opts, :depth, 0),
       this: Keyword.get(opts, :this, false)
     }}
  end

  defp sub(name, params, hash \\ []),
    do: {:handlebars_call, %{original: path([name]), params: params, hash: hash}}

  defp block(name, params, body, inverse, block_params \\ nil) do
    call = %{
      original: if(is_binary(name), do: path([name]), else: name),
      params: params,
      hash: nil,
      open_strip: nil,
      inverse_strip: nil,
      close_strip: nil
    }

    program = %{program(body) | params: block_params || []}
    {:block_call, call, program, inverse(inverse)}
  end

  defp program(body), do: %{body: body, params: [], chained?: false}

  defp inverse(nil), do: :noop
  defp inverse({:chained, block}), do: %{program([block]) | chained?: true}
  defp inverse(body) when is_list(body), do: program(body)

  defp literal_text({:literal, nil}), do: ""
  defp literal_text({:literal, value}), do: to_string(value)

  defp unsupported(description), do: throw({:unsupported, description})

  ## Text: Handlebars drops a line that holds only a block tag, and other languages don't, so
  ## a block whose tag would be alone on its line gets an empty comment next to the tag.

  defp merge([{:text, a}, {:text, b} | rest]),
    do: merge([text(a <> b) | rest])

  defp merge([{:text, ""} | rest]), do: merge(rest)
  defp merge([statement | rest]), do: [merge_in(statement) | merge(rest)]
  defp merge([]), do: []

  defp merge_in({:block_call, call, program, inverse}),
    do: {:block_call, call, merge_program(program), merge_program(inverse)}

  defp merge_in(statement), do: statement

  defp merge_program(:noop), do: :noop
  defp merge_program(%{body: _} = program), do: %{program | body: merge(program.body)}

  defp guard(body, root?) do
    body = Enum.map(body, &guard_in/1)
    if root?, do: body, else: guard_edges(body)
  end

  defp guard_in({:block_call, call, program, inverse}),
    do: {:block_call, call, guard_program(program), guard_program(inverse)}

  defp guard_in(statement), do: statement

  defp guard_program(:noop), do: :noop

  defp guard_program(%{chained?: true, body: [block]} = program),
    do: %{program | body: [guard_in(block)]}

  defp guard_program(%{body: _} = program), do: %{program | body: guard(program.body, false)}

  defp guard_edges(body) do
    body =
      case body do
        [{:text, value} | _] ->
          if WhitespaceControl.leading_newline?(value), do: [guard_comment() | body], else: body

        _body ->
          body
      end

    case List.last(body) do
      {:text, value} ->
        if WhitespaceControl.trailing_newline?(value), do: body ++ [guard_comment()], else: body

      _last ->
        body
    end
  end

  defp guard_comment, do: {:comment, "", nil, nil}
end
