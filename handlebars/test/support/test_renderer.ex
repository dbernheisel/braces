defmodule Handlebars.TestRenderer do
  @moduledoc """
  Renders Mailtrap's Handlebars subset (variables, `#if`, `#unless`, `#each`, `#with`, each
  with `else`) from `Handlebars.parse/2`'s AST, the way Handlebars.js does.
  """

  alias Handlebars.AST

  def render(source, data) do
    source
    |> Handlebars.parse!()
    |> program([data])
    |> IO.iodata_to_binary()
  end

  defp program(nil, _stack), do: []
  defp program(%AST.Program{body: body}, stack), do: Enum.map(body, &statement(&1, stack))

  defp statement(%AST.ContentStatement{value: value}, _stack), do: value
  defp statement(%AST.CommentStatement{}, _stack), do: []

  defp statement(%AST.MustacheStatement{path: path, params: [], escaped: escaped}, stack) do
    value = path |> lookup(stack) |> output()
    if escaped, do: escape(value), else: value
  end

  defp statement(%AST.BlockStatement{path: %{original: helper}, params: [param]} = block, stack) do
    value = lookup(param, stack)

    case {helper, truthy?(value)} do
      {"if", true} -> program(block.program, stack)
      {"unless", false} -> program(block.program, stack)
      {"with", true} -> program(block.program, [value | stack])
      {"each", true} when is_list(value) -> Enum.map(value, &program(block.program, [&1 | stack]))
      _otherwise -> program(block.inverse, stack)
    end
  end

  defp lookup(%AST.PathExpression{parts: parts, depth: depth}, stack) do
    Enum.reduce(parts, Enum.at(stack, depth), fn
      part, %{} = context -> Map.get(context, part)
      _part, _value -> nil
    end)
  end

  defp truthy?(value), do: value not in [nil, false, "", [], 0]

  defp output(nil), do: ""
  defp output(value) when is_binary(value), do: value
  defp output(value), do: to_string(value)

  defp escape(text) do
    String.replace(text, ~w(& < > " ' ` =), fn
      "&" -> "&amp;"
      "<" -> "&lt;"
      ">" -> "&gt;"
      ~s(") -> "&quot;"
      "'" -> "&#x27;"
      "`" -> "&#x60;"
      "=" -> "&#x3D;"
    end)
  end
end
