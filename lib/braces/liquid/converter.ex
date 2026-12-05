if Code.ensure_loaded?(Solid) do
  defmodule Braces.Liquid.Converter do
    @moduledoc false

    alias Braces.Handlebars.{AST, WhitespaceControl}
    alias Braces.Liquid.Record
    alias Solid.Tags

    @reserved ~w(this true false null undefined else if unless each with lookup log)
    @operators %{
      ==: "eq",
      !=: "ne",
      <>: "ne",
      >=: "ge",
      <=: "le",
      >: "gt",
      <: "lt",
      contains: "contains"
    }

    def unsupported(entries, custom_filters) do
      filters = standard_filters() ++ Enum.map(custom_filters, &to_string/1)

      entries
      |> problems(filters)
      |> Enum.min_by(fn {loc, _description} -> {loc.line, loc.column} end, fn -> nil end)
    end

    def convert(entries, opts \\ []) do
      escape = Keyword.get(opts, :escape, true)
      captured = if escape, do: captures(entries), else: %{}
      entries = rename(entries, captured)

      state = %{
        keys: %{},
        used: MapSet.new(),
        escape: escape,
        captured: captured |> Map.values() |> MapSet.new()
      }

      {items, values, state} =
        if breaks?(entries) do
          {[{:out, "template"}], [Record.value("template", escape_outputs(entries, state))],
           state}
        else
          nodes(entries, state)
        end

      {items, constants, _state} = escape(items, false, state)
      {%AST.Program{body: ast(items)}, List.flatten([constants, values])}
    end

    # Variables that the template captures, and never assigns or loops over, each with the
    # name Solid knows it by. Their values only come from captures, whose outputs Solid escapes,
    # so they're written unescaped. Solid gets them under another name, so the data can't give
    # them a value before the capture runs.
    defp captures(entries) do
      {captured, bound} = bindings(entries, {MapSet.new(), MapSet.new()})

      captured
      |> MapSet.difference(bound)
      |> Map.new(&{&1, "__captured_" <> &1})
    end

    defp bindings(%Tags.CaptureTag{argument: %Solid.Variable{accesses: []} = var} = tag, acc) do
      {captured, bound} = bindings(tag.body, acc)
      {MapSet.put(captured, var.identifier), bound}
    end

    defp bindings(%Tags.CaptureTag{argument: %Solid.Variable{} = var} = tag, {captured, bound}),
      do: bindings(tag.body, {captured, MapSet.put(bound, var.identifier)})

    defp bindings(%Tags.AssignTag{argument: %Solid.Variable{} = var}, {captured, bound}),
      do: {captured, MapSet.put(bound, var.identifier)}

    defp bindings(%tag{variable: %Solid.Variable{} = var} = entry, {captured, bound})
         when tag in [Tags.ForTag, Tags.TablerowTag] do
      entry
      |> Map.from_struct()
      |> Map.delete(:variable)
      |> bindings({captured, MapSet.put(bound, var.identifier)})
    end

    defp bindings(%_{} = struct, acc), do: struct |> Map.from_struct() |> bindings(acc)
    defp bindings(map, acc) when is_map(map), do: map |> Map.values() |> bindings(acc)
    defp bindings(list, acc) when is_list(list), do: Enum.reduce(list, acc, &bindings/2)
    defp bindings(tuple, acc) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> bindings(acc)
    defp bindings(_value, acc), do: acc

    defp rename(entries, captured) when map_size(captured) == 0, do: entries

    # Solid stores a capture under its variable's `original_name`, and reads a variable by its
    # `identifier`. Other variables keep their `original_name`, which names their Handlebars
    # variables.
    defp rename(
           %Tags.CaptureTag{argument: %Solid.Variable{identifier: name} = var} = tag,
           captured
         )
         when is_map_key(captured, name) do
      renamed = Map.fetch!(captured, name)

      %{
        tag
        | argument: %{var | identifier: renamed, original_name: renamed},
          body: rename(tag.body, captured)
      }
    end

    defp rename(%Solid.Variable{identifier: name} = var, captured)
         when is_map_key(captured, name),
         do: %{var | identifier: Map.fetch!(captured, name)}

    defp rename(%struct{} = value, captured),
      do: struct(struct, value |> Map.from_struct() |> rename(captured))

    defp rename(map, captured) when is_map(map),
      do: Map.new(map, fn {key, value} -> {key, rename(value, captured)} end)

    defp rename(list, captured) when is_list(list), do: Enum.map(list, &rename(&1, captured))

    defp rename(tuple, captured) when is_tuple(tuple),
      do: tuple |> Tuple.to_list() |> rename(captured) |> List.to_tuple()

    defp rename(value, _captured), do: value

    defp standard_filters do
      Solid.StandardFilter.__info__(:functions)
      |> Keyword.keys()
      |> List.delete(:apply)
      |> Enum.map(&Atom.to_string/1)
    end

    defp problems(%Tags.RenderTag{loc: loc}, _filters),
      do: [{loc, "The 'render' tag isn't supported"}]

    defp problems(%Solid.Filter{function: name, loc: loc} = filter, filters) do
      arguments = problems([filter.positional_arguments, filter.named_arguments], filters)
      if name in filters, do: arguments, else: [{loc, "Unknown filter '#{name}'"} | arguments]
    end

    defp problems(%_{} = struct, filters), do: struct |> Map.from_struct() |> problems(filters)
    defp problems(map, filters) when is_map(map), do: map |> Map.values() |> problems(filters)

    defp problems(list, filters) when is_list(list),
      do: Enum.flat_map(list, &problems(&1, filters))

    defp problems(tuple, filters) when is_tuple(tuple),
      do: tuple |> Tuple.to_list() |> problems(filters)

    defp problems(_value, _filters), do: []

    defp nodes(entries, state) do
      {items, {values, state}} =
        Enum.flat_map_reduce(entries, {[], state}, fn entry, {values, state} ->
          {items, entry_values, state} = node(entry, state)
          {items, {[values, entry_values], state}}
        end)

      {items, values, state}
    end

    defp node(%Solid.Text{text: text}, state), do: {[{:text, text}], [], state}
    defp node(%Tags.RawTag{text: text}, state), do: {[{:text, text}], [], state}

    defp node(%tag{}, state) when tag in [Tags.CommentTag, Tags.DocTag, Tags.InlineCommentTag],
      do: {[], [], state}

    defp node(%Solid.Object{} = object, state), do: output(object, state)
    defp node(%Tags.EchoTag{object: object}, state), do: output(object, state)

    defp node(%Tags.AssignTag{} = entry, state), do: {[], [entry], clear(state)}

    defp node(%Tags.CaptureTag{} = entry, state),
      do: {[], escape_outputs([entry], state), clear(state)}

    defp node(%Tags.IfTag{} = tag, state) do
      branches = [
        {"#{tag.tag_name} #{describe(tag.condition)}", tag.condition, tag.body}
        | for(
            {condition, body} <- tag.elsifs,
            do: {"elsif #{describe(condition)}", condition, body}
          )
      ]

      {branches, state} =
        Enum.map_reduce(branches, state, fn {label, condition, body}, state ->
          {flag, state} = unique(state, slug(label))
          {items, values, state} = body(body, state)
          {{flag, items, condition, List.flatten([Record.flag(flag), values])}, state}
        end)

      {else_items, else_values, state} = otherwise(tag.else_body, state)

      items =
        List.foldr(branches, else_items, fn {flag, items, _condition, _values}, else_items ->
          [{:if, flag, items, else_items}]
        end)

      [{_flag, _items, _condition, body} | elsifs] = branches

      tag = %{
        tag
        | body: body,
          elsifs: for({_flag, _items, condition, values} <- elsifs, do: {condition, values}),
          else_body: List.flatten(else_values)
      }

      {items, [tag], state}
    end

    defp node(%Tags.CaseTag{} = tag, state) do
      subject = describe(tag.argument)

      {cases, state} =
        tag.cases
        |> Enum.flat_map(fn
          {:else, body} -> [{:else, "else", body}]
          {values, body} -> for value <- values, do: {[value], "when #{describe(value)}", body}
        end)
        |> Enum.map_reduce(state, fn {values, label, body}, state ->
          {flag, state} = unique(state, slug(subject <> " " <> label))
          {items, body_values, state} = body(body, state)
          when_case = {values, List.flatten([Record.flag(flag), body_values])}
          {{{:if, flag, items, nil}, when_case}, state}
        end)

      {Enum.map(cases, &elem(&1, 0)), [%{tag | cases: Enum.map(cases, &elem(&1, 1))}], state}
    end

    defp node(%Tags.ForTag{} = tag, state) do
      if breaks?(tag.body), do: opaque(tag, state), else: loop(tag, state)
    end

    defp node(entry, state), do: opaque(entry, state)

    defp opaque(entry, state) do
      {name, state} = unique(state, slug(describe(entry)))
      values = [Record.value(name, escape_outputs([entry], state))]
      {[opaque_out(name, entry, state)], values, clear(state)}
    end

    # A cycle's values are written as they are, so one that cycles through variables is escaped.
    defp opaque_out(name, %Tags.CycleTag{values: values}, %{escape: true}) do
      if Enum.any?(values, &match?(%Solid.Variable{}, &1)),
        do: {:escaped_out, name},
        else: {:out, name}
    end

    defp opaque_out(name, _entry, _state), do: {:out, name}

    defp loop(tag, state) do
      {list, state} = unique(state, slug(describe(tag)))
      frame = %{state | keys: %{}, used: MapSet.new()}
      {items, values, frame} = nodes(tag.body, frame)
      {items, constants, _frame} = escape(items, true, frame)
      {else_items, else_values, state} = otherwise(tag.else_body, state)

      tag = %{
        tag
        | body: [Record.frame([constants, values])],
          else_body: List.flatten(else_values)
      }

      {[{:each, list, items, else_items}], [Record.loop(list, [tag])], clear(state)}
    end

    defp breaks?(entries) when is_list(entries), do: Enum.any?(entries, &breaks?/1)
    defp breaks?(%tag{}) when tag in [Tags.BreakTag, Tags.ContinueTag], do: true

    defp breaks?(%Tags.IfTag{} = tag),
      do: breaks?([tag.body, tag.else_body | Enum.map(tag.elsifs, &elem(&1, 1))])

    defp breaks?(%Tags.CaseTag{cases: cases}), do: breaks?(Enum.map(cases, &elem(&1, 1)))

    defp breaks?(%tag{body: body}) when tag in [Tags.CaptureTag, Tags.IfchangedTag],
      do: breaks?(body)

    defp breaks?(_entry), do: false

    defp otherwise([], state), do: {nil, [], state}
    defp otherwise(body, state), do: body(body, state)

    defp body(entries, state) do
      {items, values, state} = nodes(entries, state)
      {items, constants, state} = escape(items, true, state)
      {items, [constants, values], state}
    end

    defp output(%Solid.Object{argument: %Solid.Literal{value: text}, filters: []}, state)
         when is_binary(text),
         do: {[{:text, text}], [], state}

    defp output(%Solid.Object{} = object, state) do
      case List.last(object.filters) do
        %Solid.Filter{
          function: "default",
          positional_arguments: [%Solid.Literal{value: fallback}],
          named_arguments: named
        }
        when is_binary(fallback) and map_size(named) == 0 ->
          default(object, fallback, state)

        _filter ->
          {name, state} = keyed(state, {:output, without_locs(object)}, slug(describe(object)))
          {[out(name, object, state)], [Record.value(name, [object])], state}
      end
    end

    defp default(object, fallback, state) do
      {filters, [default]} = Enum.split(object.filters, -1)
      prefix = %{object | filters: filters}
      {name, state} = keyed(state, {:default, without_locs(prefix)}, slug(describe(prefix)))
      empty = %Solid.Literal{value: "", loc: default.loc}
      default = %{default | positional_arguments: [empty]}
      values = [Record.value(name, [%{object | filters: filters ++ [default]}])]

      case fallback do
        "" ->
          {[out(name, prefix, state)], values, state}

        fallback ->
          {else_items, constants, state} = escape([{:text, fallback}], true, state)
          {[{:if, name, [out(name, prefix, state)], else_items}], [constants, values], state}
      end
    end

    # An output is escaped by Handlebars, unless the Liquid escapes it already or the
    # conversion is made with `escape: false`.
    defp out(name, object, %{escape: true} = state) do
      if escaped?(object, state), do: {:out, name}, else: {:escaped_out, name}
    end

    defp out(name, _object, %{escape: false}), do: {:out, name}

    @keeps_escaped ~w(newline_to_br strip lstrip rstrip strip_newlines)

    # Ends in `escape` or `escape_once`, or outputs a captured variable, followed only by
    # filters that keep text escaped.
    defp escaped?(%Solid.Object{argument: argument, filters: filters}, state) do
      rest =
        filters
        |> Enum.map(& &1.function)
        |> Enum.reverse()
        |> Enum.drop_while(&(&1 in @keeps_escaped))

      case {rest, argument} do
        {[last | _rest], _argument} ->
          last in ~w(escape escape_once)

        {[], %Solid.Variable{identifier: name, accesses: []}} ->
          MapSet.member?(state.captured, name)

        {[], _argument} ->
          false
      end
    end

    # What becomes one variable holds the template's markup, so it's written unescaped, and
    # Solid escapes the outputs inside it instead. Assigned values are escaped where they're
    # output.
    defp escape_outputs(entries, %{escape: false}), do: entries
    defp escape_outputs(entries, %{escape: true} = state), do: escape_entries(entries, state)

    defp escape_entries(list, state) when is_list(list) do
      Enum.map(list, fn
        %Solid.Object{} = object -> escape_object(object, state)
        entry -> escape_entries(entry, state)
      end)
    end

    defp escape_entries(%Tags.EchoTag{object: object} = tag, state),
      do: %{tag | object: escape_object(object, state)}

    # Only the captures of variables written unescaped are escaped, so the others are
    # escaped once, where they're output.
    defp escape_entries(%Tags.CaptureTag{argument: %Solid.Variable{} = var} = tag, state) do
      if var.accesses == [] and MapSet.member?(state.captured, var.identifier),
        do: %{tag | body: escape_entries(tag.body, state)},
        else: tag
    end

    defp escape_entries(%Tags.AssignTag{} = tag, _state), do: tag

    defp escape_entries(%struct{} = value, state),
      do: struct(struct, value |> Map.from_struct() |> escape_entries(state))

    defp escape_entries(map, state) when is_map(map),
      do: Map.new(map, fn {key, value} -> {key, escape_entries(value, state)} end)

    defp escape_entries(tuple, state) when is_tuple(tuple),
      do: tuple |> Tuple.to_list() |> escape_entries(state) |> List.to_tuple()

    defp escape_entries(value, _state), do: value

    defp escape_object(object, state) do
      if escaped?(object, state) do
        object
      else
        escape = %Solid.Filter{
          function: "escape",
          positional_arguments: [],
          named_arguments: %{},
          loc: object.loc
        }

        %{object | filters: object.filters ++ [escape]}
      end
    end

    defp escape(items, nested, state) do
      items = merge_text(items)
      last = length(items) - 1

      {escaped, {values, state}} =
        items
        |> Enum.with_index()
        |> Enum.flat_map_reduce({[], state}, fn
          {{:text, text}, index}, {values, state} ->
            after_mustache =
              if index == 0, do: nested, else: not match?({:text, _}, Enum.at(items, index - 1))

            followed = index < last or nested
            {pieces, constants, state} = escape_text(text, followed, state)
            guard = if after_mustache and String.starts_with?(text, "}"), do: [:guard], else: []
            {guard ++ pieces, {[values, constants], state}}

          {item, _index}, acc ->
            {[item], acc}
        end)

      escaped = merge_content(escaped)
      escaped = if nested, do: standalone_guards(escaped), else: escaped
      {escaped, values, state}
    end

    defp escape_text(text, followed, state) do
      {parts, [last]} = text |> String.split("{{") |> Enum.split(-1)

      {pieces, {values, state}} =
        Enum.flat_map_reduce(parts, {[], state}, fn part, {values, state} ->
          {part, trailing} = split_trailing(part, ~c"\\")
          {constant, constant_values, state} = constant(trailing, state)

          {[{:content, part}] ++ constant ++ [{:content, "{{"}],
           {[values, constant_values], state}}
        end)

      {last, trailing} = if followed, do: split_trailing(last, ~c"{"), else: {last, ""}
      {constant, constant_values, state} = constant(trailing, state)
      {pieces ++ [{:content, last} | constant], [values, constant_values], state}
    end

    defp split_trailing(text, chars) do
      kept =
        text
        |> :binary.bin_to_list()
        |> Enum.reverse()
        |> Enum.drop_while(&(&1 in chars))
        |> length()

      {binary_part(text, 0, kept), binary_part(text, kept, byte_size(text) - kept)}
    end

    defp constant("", state), do: {[], [], state}

    defp constant(text, state) do
      {name, state} = keyed(state, {:constant, text}, "text")
      {[{:out, name}], [Record.value(name, [text])], state}
    end

    defp merge_text([{:text, a}, {:text, b} | rest]), do: merge_text([{:text, a <> b} | rest])
    defp merge_text([item | rest]), do: [item | merge_text(rest)]
    defp merge_text([]), do: []

    defp merge_content([{:content, a}, {:content, b} | rest]),
      do: merge_content([{:content, a <> b} | rest])

    defp merge_content([{:content, ""} | rest]), do: merge_content(rest)
    defp merge_content([item | rest]), do: [item | merge_content(rest)]
    defp merge_content([]), do: []

    defp standalone_guards(items) do
      items =
        case items do
          [{:content, text} | _] ->
            if WhitespaceControl.leading_newline?(text), do: [:guard | items], else: items

          _items ->
            items
        end

      case List.last(items) do
        {:content, text} ->
          if WhitespaceControl.trailing_newline?(text), do: items ++ [:guard], else: items

        _item ->
          items
      end
    end

    defp ast(items), do: Enum.map(items, &ast_item/1)

    defp ast_item({:content, text}), do: %AST.ContentStatement{value: text, original: text}
    defp ast_item({:out, name}), do: %AST.MustacheStatement{path: path(name), escaped: false}

    defp ast_item({:escaped_out, name}),
      do: %AST.MustacheStatement{path: path(name), escaped: true}

    defp ast_item(:guard), do: %AST.CommentStatement{value: ""}
    defp ast_item({:if, name, items, else_items}), do: block("if", name, items, else_items)
    defp ast_item({:each, name, items, else_items}), do: block("each", name, items, else_items)

    defp block(helper, name, items, else_items) do
      strip = %{open: false, close: false}

      %AST.BlockStatement{
        path: path(helper),
        params: [path(name)],
        program: %AST.Program{body: ast(items)},
        inverse: else_items && %AST.Program{body: ast(else_items)},
        open_strip: strip,
        inverse_strip: else_items && strip,
        close_strip: strip
      }
    end

    defp path(name), do: %AST.PathExpression{head: name, original: name, parts: [name]}

    defp keyed(state, key, base) do
      case state.keys do
        %{^key => name} ->
          {name, state}

        _keys ->
          {name, state} = unique(state, base)
          {name, %{state | keys: Map.put(state.keys, key, name)}}
      end
    end

    defp unique(state, base) do
      name =
        [base]
        |> Stream.concat(Stream.map(Stream.iterate(2, &(&1 + 1)), &"#{base}_#{&1}"))
        |> Enum.find(&(not MapSet.member?(state.used, &1)))

      {name, %{state | used: MapSet.put(state.used, name)}}
    end

    defp clear(state), do: %{state | keys: %{}}

    defp without_locs(%Solid.Parser.Loc{}), do: nil

    defp without_locs(%struct{} = value),
      do: struct(struct, value |> Map.from_struct() |> without_locs())

    defp without_locs(map) when is_map(map),
      do: Map.new(map, fn {key, value} -> {key, without_locs(value)} end)

    defp without_locs(list) when is_list(list), do: Enum.map(list, &without_locs/1)

    defp without_locs(tuple) when is_tuple(tuple),
      do: tuple |> Tuple.to_list() |> without_locs() |> List.to_tuple()

    defp without_locs(value), do: value

    defp describe(%Solid.Object{argument: argument, filters: filters}),
      do: Enum.map_join([argument | filters], " | ", &describe/1)

    defp describe(%Solid.Filter{function: name} = filter) do
      named =
        for {key, value} <- Enum.sort(filter.named_arguments), do: "#{key}: #{describe(value)}"

      case Enum.map(filter.positional_arguments, &describe/1) ++ named do
        [] -> name
        arguments -> name <> ": " <> Enum.join(arguments, ", ")
      end
    end

    defp describe(%Solid.Literal{value: %Solid.Literal.Empty{}}), do: "empty"
    defp describe(%Solid.Literal{value: %Solid.Literal.Blank{}}), do: "blank"
    defp describe(%Solid.Literal{value: value}), do: to_string(value)
    defp describe(%Solid.Variable{} = variable), do: to_string(variable)

    defp describe(%Solid.Range{start: start, finish: finish}),
      do: "#{describe(start)}..#{describe(finish)}"

    defp describe(%Solid.UnaryCondition{} = condition) do
      describe(condition.argument, condition.argument_filters) <>
        describe_child(condition.child_condition)
    end

    defp describe(%Solid.BinaryCondition{} = condition) do
      left = describe(condition.left_argument, condition.left_argument_filters)
      right = describe(condition.right_argument, condition.right_argument_filters)

      "#{left} #{@operators[condition.operator]} #{right}" <>
        describe_child(condition.child_condition)
    end

    defp describe(%Tags.ForTag{} = tag),
      do: describe_loop("for", tag, if(tag.reversed, do: ["reversed"], else: []))

    defp describe(%Tags.TablerowTag{} = tag), do: describe_loop("tablerow", tag, [])

    defp describe(%Tags.CycleTag{name: name, values: values}),
      do: Enum.map_join(["cycle" | List.wrap(name)] ++ values, " ", &describe/1)

    defp describe(%Tags.CounterTag{operation: operation, argument: argument}),
      do: "#{operation} #{describe(argument)}"

    defp describe(%tag{}) when tag == Tags.IfchangedTag, do: "ifchanged"
    defp describe(text) when is_binary(text), do: text
    defp describe(_entry), do: "value"

    defp describe(argument, filters), do: Enum.map_join([argument | filters], " | ", &describe/1)

    defp describe_child(nil), do: ""
    defp describe_child({relation, condition}), do: " #{relation} #{describe(condition)}"

    defp describe_loop(name, tag, modifiers) do
      parameters =
        for {key, value} <- Enum.sort(tag.parameters), do: "#{key}: #{describe(value)}"

      Enum.join(
        [name, describe(tag.variable), "in", describe(tag.enumerable)] ++ modifiers ++ parameters,
        " "
      )
    end

    defp slug(text) do
      slug =
        text
        |> String.downcase()
        |> underscore()
        |> String.trim("_")
        |> String.slice(0, 48)
        |> String.trim_trailing("_")

      cond do
        slug == "" -> "value"
        :binary.first(slug) in ?0..?9 -> "v_" <> slug
        slug in @reserved -> slug <> "_value"
        true -> slug
      end
    end

    defp underscore(text) do
      for <<byte <- text>>, reduce: "" do
        slug ->
          cond do
            byte in ?a..?z or byte in ?0..?9 -> slug <> <<byte>>
            String.ends_with?(slug, "_") -> slug
            true -> slug <> "_"
          end
      end
    end
  end
end
