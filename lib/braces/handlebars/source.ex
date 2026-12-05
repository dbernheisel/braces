defmodule Braces.Handlebars.Source do
  @moduledoc false

  alias Braces.Handlebars.{AST, Printer}

  @literal_words ~w(true false null undefined this)

  def print(%AST.Program{} = program), do: IO.iodata_to_binary(body(program.body, :eof))

  defp body(statements, ending) do
    statements = Enum.reject(statements, &match?(%AST.ContentStatement{value: ""}, &1))

    {printed, _previous} =
      statements
      |> Enum.with_index()
      |> Enum.map_reduce(nil, fn {statement, index}, previous ->
        following = if Enum.at(statements, index + 1), do: :tag, else: ending
        {statement(statement, previous, following), statement}
      end)

    printed
  end

  defp statement(%AST.ContentStatement{value: value} = content, previous, following) do
    if String.starts_with?(value, "}") and previous != nil and
         not match?(%AST.CommentStatement{}, previous) do
      unprintable(content, "text starting with } right after a tag")
    end

    {chunks, [last]} = value |> String.split("{{") |> Enum.split(-1)

    escaped =
      Enum.map(chunks, fn chunk ->
        if String.ends_with?(chunk, "\\"),
          do: unprintable(content, "a \\ right before a literal {{")

        [chunk, "\\{{"]
      end)

    [escaped, ending(content, last, following)]
  end

  defp statement(
         %AST.CommentStatement{value: value, strip: strip} = comment,
         _previous,
         _following
       ) do
    short? =
      not String.contains?(value, "}}") and not String.starts_with?(value, "-") and
        not String.ends_with?(value, ["-", "~"])

    cond do
      short? ->
        [open(strip), "!", value, close(strip)]

      String.contains?(value, ["--}}", "--~}}"]) ->
        unprintable(comment, "a comment containing --}}")

      true ->
        [open(strip), "!--", value, "--", close(strip)]
    end
  end

  defp statement(
         %AST.MustacheStatement{escaped: true, strip: strip} = mustache,
         _previous,
         _following
       ),
       do: [open(strip), call(mustache), close(strip)]

  defp statement(%AST.MustacheStatement{strip: strip} = mustache, _previous, _following),
    do: [open(strip), "{", call(mustache), "}", close(strip)]

  defp statement(%AST.Decorator{strip: strip} = decorator, _previous, _following),
    do: [open(strip), "*", call(decorator), close(strip)]

  defp statement(%AST.PartialStatement{strip: strip} = partial, _previous, _following),
    do: [open(strip), "> ", partial_call(partial), close(strip)]

  defp statement(%AST.PartialBlockStatement{} = partial, _previous, _following) do
    [
      open(partial.open_strip),
      "#> ",
      partial_call(partial),
      close(partial.open_strip),
      program(partial.program),
      open(partial.close_strip),
      "/",
      expression(partial.name),
      close(partial.close_strip)
    ]
  end

  defp statement(
         %AST.BlockStatement{inverse: nil, inverse_strip: %{}, program: program} = block,
         _previous,
         _following
       ) do
    text = Enum.map_join(program.body, & &1.value)

    depth =
      ~r/\{\{\{\{(\/?)/
      |> Regex.scan(text, capture: :all_but_first)
      |> Enum.reduce_while(0, fn
        [""], depth -> {:cont, depth + 1}
        ["/"], 0 -> {:halt, -1}
        ["/"], depth -> {:cont, depth - 1}
      end)

    if depth != 0,
      do: unprintable(block, "a raw block with an unbalanced {{{{")

    ["{{{{", call(block), "}}}}", text, "{{{{/", expression(block.path), "}}}}"]
  end

  defp statement(%struct{} = block, _previous, _following)
       when struct in [AST.BlockStatement, AST.DecoratorBlock] do
    sigil = if struct == AST.DecoratorBlock, do: "#*", else: "#"

    {opening, program, inverse_strip, inverse} =
      case block do
        %{program: nil, inverse: inverse} -> {"^", inverse, nil, nil}
        %{program: program, inverse: inverse} -> {sigil, program, block.inverse_strip, inverse}
      end

    [
      open(block.open_strip),
      opening,
      call(block),
      block_params(program),
      close(block.open_strip),
      program(program),
      inverse(inverse_strip, inverse),
      open(block.close_strip),
      "/",
      expression(block.path),
      close(block.close_strip)
    ]
  end

  defp inverse(_strip, nil), do: []

  defp inverse(_strip, %AST.Program{chained: true, body: [chained]}) do
    [
      open(chained.open_strip),
      "else ",
      call(chained),
      block_params(chained.program),
      close(chained.open_strip),
      program(chained.program),
      inverse(chained.inverse_strip, chained.inverse)
    ]
  end

  defp inverse(strip, program), do: [open(strip), "else", close(strip), program(program)]

  defp program(nil), do: []
  defp program(%AST.Program{body: statements}), do: body(statements, :tag)

  defp block_params(%AST.Program{block_params: [_ | _] = params}),
    do: [" as |", Enum.join(params, " "), "|"]

  defp block_params(_program), do: []

  defp ending(content, text, :tag) do
    if String.ends_with?(text, "{"),
      do: unprintable(content, "a { right before a tag")

    if String.ends_with?(text, "\\"), do: [text, "\\"], else: text
  end

  defp ending(_content, text, :eof), do: text

  defp open(strip), do: if(strip[:open], do: "{{~", else: "{{")
  defp close(strip), do: if(strip[:close], do: "~}}", else: "}}")

  defp call(%{path: path} = call), do: [expression(path), arguments(call)]

  defp partial_call(partial), do: [expression(partial.name), arguments(partial)]

  defp arguments(call) do
    params = Enum.map(call.params, &[" ", expression(&1)])
    [params, hash(call.hash)]
  end

  defp hash(nil), do: []
  defp hash(%{pairs: pairs}), do: Enum.map(pairs, &[" ", &1.key, "=", expression(&1.value)])

  defp expression(%AST.SubExpression{} = sexpr), do: ["(", call(sexpr), ")"]
  defp expression(%AST.PathExpression{} = path), do: path(path)
  defp expression(%AST.StringLiteral{value: value}), do: string(value)
  defp expression(%AST.NumberLiteral{value: :infinity}), do: ["1", String.duplicate("0", 400)]

  defp expression(%AST.NumberLiteral{value: :negative_infinity}),
    do: ["-1", String.duplicate("0", 400)]

  defp expression(%AST.NumberLiteral{value: value}), do: Printer.js_number(value)
  defp expression(%AST.BooleanLiteral{value: value}), do: to_string(value)
  defp expression(%AST.UndefinedLiteral{}), do: "undefined"
  defp expression(%AST.NullLiteral{}), do: "null"

  defp path(%AST.PathExpression{} = path) do
    prefix = [if(path.data, do: "@", else: ""), String.duplicate("../", path.depth)]

    segments =
      case path do
        %{head: %AST.SubExpression{} = head, tail: tail} ->
          [expression(head) | Enum.map(tail, &segment/1)]

        %{this: true, parts: parts} ->
          ["this" | Enum.map(parts, &segment/1)]

        %{parts: []} ->
          ["this"]

        %{parts: parts} ->
          Enum.map(parts, &segment/1)
      end

    [prefix, Enum.intersperse(segments, ".")]
  end

  defp segment(segment) do
    plain? =
      segment =~ ~r/\A[^\s!"#%&'()*+,.\/;<=>@\[\\\]^`{|}~]+\z/u and
        segment not in @literal_words and not (segment =~ ~r/\A-?[0-9]+\z/)

    if plain?,
      do: segment,
      else: ["[", String.replace(segment, ~r/[\\\]]/, "\\\\\\0"), "]"]
  end

  defp string(value) do
    cond do
      not String.contains?(value, "\"") -> [?", value, ?"]
      not String.contains?(value, "'") -> [?', value, ?']
      true -> [?", String.replace(value, "\"", "\\\""), ?"]
    end
  end

  defp unprintable(node, what) do
    raise ArgumentError,
          "can't write #{what} as Handlebars source (#{inspect(node, limit: 5)})"
  end
end
