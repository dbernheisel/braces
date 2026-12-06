defmodule Braces.HandlebarsFixturePrinter do
  @moduledoc false
  # Prints a Handlebars AST in the debugging format of handlebars-parser's `print`, so an AST can
  # be compared against Handlebars.js.

  alias Braces.Handlebars.Renderer

  def print(%{type: "Program"} = program) do
    {out, _padding} = node(program, 0)
    out
  end

  defp node(%{type: "Program"} = program, padding) do
    params =
      case program.block_params do
        nil -> ""
        params -> pad(padding, "BLOCK PARAMS: [" <> Enum.map_join(params, &(" " <> &1)) <> " ]")
      end

    {body, padding} =
      Enum.reduce(program.body, {"", padding}, fn statement, {out, padding} ->
        {printed, padding} = node(statement, padding)
        {out <> printed, padding}
      end)

    {params <> body, padding - 1}
  end

  defp node(%{type: "MustacheStatement", params: [], hash: nil} = mustache, padding),
    do: {pad(padding, "{{ " <> expr(mustache.path) <> " }}"), padding}

  defp node(%{type: "MustacheStatement"} = mustache, padding),
    do: {pad(padding, "{{ " <> call_body(mustache) <> " }}"), padding}

  defp node(%{type: "Decorator"} = decorator, padding),
    do: {pad(padding, "{{ DIRECTIVE " <> call_body(decorator) <> " }}"), padding}

  defp node(%{type: type} = block, padding)
       when type in ["BlockStatement", "DecoratorBlock"] do
    prefix = if type == "DecoratorBlock", do: "DIRECTIVE ", else: ""
    out = pad(padding, prefix <> "BLOCK:")
    padding = padding + 1
    out = out <> pad(padding, call_body(block))

    {out, padding} =
      case block.program do
        nil ->
          {out, padding}

        program ->
          out = out <> pad(padding, "PROGRAM:")
          {printed, padding} = node(program, padding + 1)
          {out <> printed, padding - 1}
      end

    {out, padding} =
      case block.inverse do
        nil ->
          {out, padding}

        inverse ->
          padding = if block.program, do: padding + 1, else: padding
          out = out <> pad(padding, "{{^}}")
          {printed, padding} = node(inverse, padding + 1)
          padding = padding - 1
          padding = if block.program, do: padding - 1, else: padding
          {out <> printed, padding}
      end

    {out, padding - 1}
  end

  defp node(%{type: "PartialStatement"} = partial, padding) do
    content = "PARTIAL:" <> js_string(partial.name) <> partial_arguments(partial)
    {pad(padding, "{{> " <> content <> " }}"), padding}
  end

  defp node(%{type: "PartialBlockStatement"} = partial, padding) do
    content =
      "PARTIAL BLOCK:" <>
        js_string(partial.name) <>
        partial_arguments(partial) <> " " <> pad(padding, "PROGRAM:")

    {printed, padding} = node(partial.program, padding + 1)
    padding = padding - 1
    {pad(padding, "{{> " <> content <> printed <> " }}"), padding}
  end

  defp node(%{type: "ContentStatement", value: value}, padding),
    do: {pad(padding, "CONTENT[ '" <> value <> "' ]"), padding}

  defp node(%{type: "CommentStatement", value: value}, padding),
    do: {pad(padding, "{{! '" <> value <> "' }}"), padding}

  defp partial_arguments(partial) do
    param =
      case partial.params do
        [first | _] -> " " <> expr(first)
        [] -> ""
      end

    hash = if partial.hash, do: " " <> expr(partial.hash), else: ""
    param <> hash
  end

  defp call_body(call) do
    params =
      case call.params do
        [] -> ""
        params -> " [" <> Enum.map_join(params, ", ", &expr/1) <> "]"
      end

    hash = if call.hash, do: " " <> expr(call.hash), else: ""
    expr(call.path) <> params <> hash
  end

  defp expr(%{type: "SubExpression"} = sexpr), do: "(" <> call_body(sexpr) <> ")"

  defp expr(%{type: "PathExpression"} = path) do
    head =
      case path.head do
        nil -> "[undefined]"
        head when is_binary(head) -> head
        head -> "[" <> expr(head) <> "]"
      end

    prefix =
      cond do
        path.data -> "@"
        path.this -> "this."
        true -> ""
      end

    "p%" <> prefix <> Enum.join([head | path.tail], "/")
  end

  defp expr(%{type: "StringLiteral", value: value}), do: ~s("#{value}")
  defp expr(%{type: "NumberLiteral", value: value}), do: "n%" <> Renderer.js_string(value)
  defp expr(%{type: "BooleanLiteral", value: value}), do: "b%#{value}"
  defp expr(%{type: "UndefinedLiteral"}), do: "UNDEFINED"
  defp expr(%{type: "NullLiteral"}), do: "NULL"
  defp expr(%{type: "HashLiteral"} = hash), do: "Hash{" <> pairs(hash) <> "}"
  defp expr(%{type: "Hash"} = hash), do: "HASH{" <> pairs(hash) <> "}"

  defp pairs(hash), do: Enum.map_join(hash.pairs, " ", &(&1.key <> "=" <> expr(&1.value)))

  defp js_string(%{original: original})
       when is_number(original) or original in [:infinity, :negative_infinity],
       do: Renderer.js_string(original)

  defp js_string(%{original: original}) when original != nil, do: to_string(original)
  defp js_string(_name), do: "undefined"

  defp pad(padding, string), do: String.duplicate("  ", max(padding, 0)) <> string <> "\n"
end
