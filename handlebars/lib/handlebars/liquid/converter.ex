defmodule Handlebars.Liquid.Converter do
  @moduledoc false

  alias Handlebars.AST
  alias Handlebars.Liquid.Parser

  @capture "__hbs_value"
  @reserved ~w(this true false null undefined else if unless each with lookup log)
  @operators [
    {"==", " eq "},
    {"!=", " ne "},
    {"<>", " ne "},
    {">=", " ge "},
    {"<=", " le "},
    {">", " gt "},
    {"<", " lt "}
  ]

  def convert(nodes, source) do
    state = %{source: source, keys: %{}, used: MapSet.new()}

    {items, values, state} =
      if Parser.breaks?(nodes) do
        once = ["{% for __hbs_once in (1..1) %}", source, "{% endfor %}"]
        {[{:out, "template"}], capture(0, once, "template"), state}
      else
        nodes(nodes, state)
      end

    {items, constants, _state} = escape(items, false, state)
    {%AST.Program{body: ast(items)}, lay_out([constants, values], source)}
  end

  defp lay_out(values, source) do
    newlines = for {offset, 1} <- :binary.matches(source, "\n"), do: offset

    {laid_out, _line} =
      values
      |> List.flatten()
      |> Enum.map_reduce(0, fn
        {:at, offset}, line ->
          target = Enum.count(newlines, &(&1 < offset))
          padding = max(target - line, 0)
          {String.duplicate("\n", padding), line + padding}

        text, line ->
          {text, line + length(:binary.matches(text, "\n"))}
      end)

    IO.iodata_to_binary(laid_out)
  end

  defp nodes(nodes, state) do
    {items, {values, state}} =
      Enum.flat_map_reduce(nodes, {[], state}, fn node, {values, state} ->
        {items, node_values, state} = node(node, state)
        {items, {[values, node_values], state}}
      end)

    {items, values, state}
  end

  defp node(%{type: type, text: text}, state) when type in [:text, :raw],
    do: {[{:text, text}], [], state}

  defp node(%{type: :comment}, state), do: {[], [], state}

  defp node(%{type: :output, expression: expression}, state) do
    source = slice(state, expression.start, expression.finish)

    case expression do
      %{argument: {:literal, [string: text], _}, filters: []} ->
        {[{:text, text}], [], state}

      %{filters: [_ | _] = filters} ->
        case List.last(filters) do
          %{name: "default", arguments: [{:literal, [string: fallback], _}]} ->
            default(expression, fallback, state)

          _filter ->
            output(expression, source, state)
        end

      _expression ->
        output(expression, source, state)
    end
  end

  defp node(%{type: type, name: name} = node, state)
       when type == :capture or (type == :tag and name == "assign"),
       do: {[], [{:at, node.start}, slice(state, node)], clear(state)}

  defp node(%{type: :for, breaks: false} = node, state) do
    {list, state} = unique(state, slug(markup(slice(state, node.tag))))
    frame = %{state | keys: %{}, used: MapSet.new()}
    {items, values, frame} = nodes(node.body, frame)
    {items, constants, _frame} = escape(items, true, frame)

    {else_items, else_values, state} = otherwise(node.else, state)

    values = [
      ["[", list, ";", tag(state, node.tag), "(", constants, values, ")"],
      else_values,
      [tag(state, node.end_tag), "]"]
    ]

    {[{:each, list, items, else_items}], values, clear(state)}
  end

  defp node(%{type: :if} = node, state) do
    {branches, state} =
      Enum.map_reduce(node.branches, state, fn branch, state ->
        {flag, state} = unique(state, slug(markup(slice(state, branch.tag))))
        {items, values, state} = body(branch.body, state)
        {{flag, items, [tag(state, branch.tag), "T", flag, ";", values]}, state}
      end)

    {else_items, else_values, state} = otherwise(node.else, state)

    items =
      List.foldr(branches, else_items, fn {flag, items, _values}, else_items ->
        [{:if, flag, items, else_items}]
      end)

    values = [Enum.map(branches, &elem(&1, 2)), else_values, tag(state, node.end_tag)]
    {items, values, state}
  end

  defp node(%{type: :case} = node, state) do
    subject = markup(slice(state, node.tag))

    {clauses, state} =
      node.clauses
      |> Enum.flat_map(&when_values(state, &1))
      |> Enum.map_reduce(state, fn {markup, tag, clause}, state ->
        {flag, state} = unique(state, slug(subject <> " " <> markup))
        {items, values, state} = body(clause.body, state)
        {{{:if, flag, items, nil}, [tag, "T", flag, ";", values]}, state}
      end)

    values = [tag(state, node.tag), Enum.map(clauses, &elem(&1, 1)), tag(state, node.end_tag)]
    {Enum.map(clauses, &elem(&1, 0)), values, state}
  end

  defp node(node, state) do
    source = slice(state, node)
    {name, state} = unique(state, slug(markup(source)))
    {[{:out, name}], capture(node.start, source, name), clear(state)}
  end

  defp when_values(state, %{tag: %{name: "when", values: [_, _ | _] = values}} = clause) do
    for {start, finish} <- values do
      value = slice(state, start, finish)
      {"when " <> value, [{:at, start}, "{% when ", value, " %}"], clause}
    end
  end

  defp when_values(state, clause),
    do: [{markup(slice(state, clause.tag)), tag(state, clause.tag), clause}]

  defp otherwise(nil, state), do: {nil, [], state}

  defp otherwise(%{tag: tag, body: body}, state) do
    {items, values, state} = body(body, state)
    {items, [tag(state, tag), values], state}
  end

  defp body(nodes, state) do
    {items, values, state} = nodes(nodes, state)
    {items, constants, state} = escape(items, true, state)
    {items, [constants, values], state}
  end

  defp output(expression, source, state) do
    {name, state} = keyed(state, {:output, source}, slug(source))
    {[{:out, name}], capture(expression.start, ["{{ ", source, " }}"], name), state}
  end

  defp default(expression, fallback, state) do
    finish =
      case Enum.drop(expression.filters, -1) do
        [] -> argument_finish(expression.argument)
        filters -> List.last(filters).finish
      end

    prefix = slice(state, expression.start, finish)
    {name, state} = keyed(state, {:default, prefix}, slug(prefix))
    values = capture(expression.start, ["{{ ", prefix, ~s( | default: "" }})], name)

    case fallback do
      "" ->
        {[{:out, name}], values, state}

      fallback ->
        {else_items, constants, state} = escape([{:text, fallback}], true, state)
        {[{:if, name, [{:out, name}], else_items}], [constants, values], state}
    end
  end

  defp argument_finish({_type, _values, {_start, finish}}), do: finish

  defp capture(offset, liquid, name) do
    [
      {:at, offset},
      "{% capture ",
      @capture,
      " %}",
      liquid,
      "{% endcapture %}V",
      name,
      "={{ ",
      @capture,
      " | base64_encode }};"
    ]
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
        {[{:content, part}] ++ constant ++ [{:content, "{{"}], {[values, constant_values], state}}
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
    {[{:out, name}], ["V", name, "=", Base.encode64(text), ";"], state}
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
          if String.match?(text, ~r/\A\s*?\n/u), do: [:guard | items], else: items

        _items ->
          items
      end

    case List.last(items) do
      {:content, text} ->
        if String.match?(text, ~r/\n\s*?\z/u), do: items ++ [:guard], else: items

      _item ->
        items
    end
  end

  defp ast(items), do: Enum.map(items, &ast_item/1)

  defp ast_item({:content, text}), do: %AST.ContentStatement{value: text, original: text}
  defp ast_item({:out, name}), do: %AST.MustacheStatement{path: path(name), escaped: false}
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

  defp slug(text) do
    slug =
      @operators
      |> Enum.reduce(String.downcase(text), fn {operator, word}, text ->
        String.replace(text, operator, word)
      end)
      |> String.replace(~r/[^a-z0-9]+/, "_")
      |> String.trim("_")
      |> String.slice(0, 48)
      |> String.trim_trailing("_")

    cond do
      slug == "" -> "value"
      String.match?(slug, ~r/\A[0-9]/) -> "v_" <> slug
      slug in @reserved -> slug <> "_value"
      true -> slug
    end
  end

  defp markup(source) do
    case Regex.run(~r/\A\{%-?\s*(.*?)\s*-?%\}/s, source) do
      [_, markup] -> markup
      nil -> source
    end
  end

  defp tag(state, tag), do: [{:at, tag.start}, slice(state, tag)]

  defp slice(state, %{start: start, finish: finish}), do: slice(state, start, finish)
  defp slice(state, start, finish), do: binary_part(state.source, start, finish - start)
end
