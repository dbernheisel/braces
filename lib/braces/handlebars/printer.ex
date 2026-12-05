defmodule Braces.Handlebars.Printer do
  @moduledoc """
  Prints a Handlebars AST in the debugging format of handlebars-parser's `print`, so an AST can
  be compared against Handlebars.js.

      iex> "{{#if ok}}yes{{/if}}" |> Braces.Handlebars.parse!() |> Braces.Handlebars.Printer.print()
      "BLOCK:\\n  p%if [p%ok]\\n  PROGRAM:\\n    CONTENT[ 'yes' ]\\n"
  """

  alias Braces.Handlebars.AST

  def print(%AST.Program{} = program) do
    {out, _padding} = node(program, 0)
    out
  end

  defp node(%AST.Program{} = program, padding) do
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

  defp node(%AST.MustacheStatement{params: [], hash: nil} = mustache, padding),
    do: {pad(padding, "{{ " <> expr(mustache.path) <> " }}"), padding}

  defp node(%AST.MustacheStatement{} = mustache, padding),
    do: {pad(padding, "{{ " <> call_body(mustache) <> " }}"), padding}

  defp node(%AST.Decorator{} = decorator, padding),
    do: {pad(padding, "{{ DIRECTIVE " <> call_body(decorator) <> " }}"), padding}

  defp node(%struct{} = block, padding)
       when struct in [AST.BlockStatement, AST.DecoratorBlock] do
    prefix = if struct == AST.DecoratorBlock, do: "DIRECTIVE ", else: ""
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

  defp node(%AST.PartialStatement{} = partial, padding) do
    content = "PARTIAL:" <> js_string(partial.name) <> partial_arguments(partial)
    {pad(padding, "{{> " <> content <> " }}"), padding}
  end

  defp node(%AST.PartialBlockStatement{} = partial, padding) do
    content =
      "PARTIAL BLOCK:" <>
        js_string(partial.name) <>
        partial_arguments(partial) <> " " <> pad(padding, "PROGRAM:")

    {printed, padding} = node(partial.program, padding + 1)
    padding = padding - 1
    {pad(padding, "{{> " <> content <> printed <> " }}"), padding}
  end

  defp node(%AST.ContentStatement{value: value}, padding),
    do: {pad(padding, "CONTENT[ '" <> value <> "' ]"), padding}

  defp node(%AST.CommentStatement{value: value}, padding),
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

  defp expr(%AST.SubExpression{} = sexpr), do: "(" <> call_body(sexpr) <> ")"

  defp expr(%AST.PathExpression{} = path) do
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

  defp expr(%AST.StringLiteral{value: value}), do: ~s("#{value}")
  defp expr(%AST.NumberLiteral{value: value}), do: "n%" <> js_number(value)
  defp expr(%AST.BooleanLiteral{value: value}), do: "b%#{value}"
  defp expr(%AST.UndefinedLiteral{}), do: "UNDEFINED"
  defp expr(%AST.NullLiteral{}), do: "NULL"
  defp expr(%AST.HashLiteral{} = hash), do: "Hash{" <> pairs(hash) <> "}"
  defp expr(%AST.Hash{} = hash), do: "HASH{" <> pairs(hash) <> "}"

  defp pairs(hash), do: Enum.map_join(hash.pairs, " ", &(&1.key <> "=" <> expr(&1.value)))

  @doc false
  def js_number(:infinity), do: "Infinity"
  def js_number(:negative_infinity), do: "-Infinity"
  def js_number(integer) when is_integer(integer), do: Integer.to_string(integer)
  def js_number(zero) when zero == 0, do: "0"
  def js_number(float) when float < 0, do: "-" <> js_number(-float)

  def js_number(float) do
    [mantissa, exponent] =
      case String.split(:erlang.float_to_binary(float, [:short]), "e") do
        [mantissa, exponent] -> [mantissa, String.to_integer(exponent)]
        [decimal] -> [decimal, 0]
      end

    [whole, fraction] = String.split(mantissa, ".")
    digits = String.trim_leading(whole <> fraction, "0")
    leading_zeros = byte_size(whole <> fraction) - byte_size(digits)
    digits = String.trim_trailing(digits, "0")
    point = byte_size(whole) - leading_zeros + exponent
    js_decimal(digits, byte_size(digits), point)
  end

  defp js_decimal(digits, count, point) when count <= point and point <= 21,
    do: digits <> String.duplicate("0", point - count)

  defp js_decimal(digits, _count, point) when 0 < point and point <= 21,
    do:
      binary_part(digits, 0, point) <>
        "." <> binary_part(digits, point, byte_size(digits) - point)

  defp js_decimal(digits, _count, point) when -6 < point and point <= 0,
    do: "0." <> String.duplicate("0", -point) <> digits

  defp js_decimal(<<first::binary-size(1), rest::binary>>, _count, point) do
    exponent = point - 1
    sign = if exponent < 0, do: "-", else: "+"
    fraction = if rest == "", do: "", else: "." <> rest
    first <> fraction <> "e" <> sign <> Integer.to_string(abs(exponent))
  end

  defp js_string(%{original: original})
       when is_number(original) or original in [:infinity, :negative_infinity],
       do: js_number(original)

  defp js_string(%{original: original}) when original != nil, do: to_string(original)
  defp js_string(_name), do: "undefined"

  defp pad(padding, string), do: String.duplicate("  ", max(padding, 0)) <> string <> "\n"
end
