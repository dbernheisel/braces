defmodule Handlebars.TestRenderer do
  @moduledoc """
  Renders Handlebars without custom helpers (variables, `#if`, `#unless`, `#each`, `#with`, each
  with `else`) from `Handlebars.parse/2`'s AST, the way Handlebars.js does.
  """

  alias Handlebars.AST

  def render(source, data) do
    source
    |> Handlebars.parse!()
    |> program([data])
    |> IO.iodata_to_binary()
  end

  @helpers ~w(if unless each with)
  @builtin_helpers ~w(if unless each with lookup log helperMissing blockHelperMissing)

  @doc """
  Whether a template uses only what this renderer supports: content, comments, `{{path}}`,
  `{{{path}}}`, and `#if`, `#unless`, `#each` and `#with` on a path, with `else`.
  """
  def supports?(source) do
    case Handlebars.parse(source) do
      {:ok, program} -> supported?(program)
      {:error, _error} -> false
    end
  end

  defp supported?(nil), do: true
  defp supported?(%AST.Program{body: body, block_params: nil}), do: Enum.all?(body, &supported?/1)
  defp supported?(%AST.ContentStatement{}), do: true
  defp supported?(%AST.CommentStatement{}), do: true

  defp supported?(%AST.MustacheStatement{path: %{parts: [helper]}})
       when helper in @builtin_helpers,
       do: false

  defp supported?(%AST.MustacheStatement{path: path, params: [], hash: nil}),
    do: supported_path?(path)

  defp supported?(%AST.BlockStatement{path: %AST.PathExpression{original: helper}} = block)
       when helper in @helpers do
    match?(%{params: [param], hash: nil} when is_struct(param, AST.PathExpression), block) and
      supported_path?(hd(block.params)) and supported?(block.program) and
      supported?(block.inverse)
  end

  defp supported?(_node), do: false

  defp supported_path?(%AST.PathExpression{data: false, head: head}),
    do: is_binary(head) or head == nil

  defp supported_path?(_path), do: false

  defp program(nil, _stack), do: []
  defp program(%AST.Program{body: body}, stack), do: Enum.map(body, &statement(&1, stack))

  defp statement(%AST.ContentStatement{value: value}, _stack), do: value
  defp statement(%AST.CommentStatement{}, _stack), do: []

  defp statement(%AST.MustacheStatement{path: %{parts: [helper]}}, _stack)
       when helper in @builtin_helpers,
       do: raise(ArgumentError, "{{#{helper}}} calls Handlebars' #{helper} helper")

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
    Enum.reduce(parts, Enum.at(stack, depth), &property/2)
  end

  defp property(part, %{} = context), do: Map.get(context, part)
  defp property("length", list) when is_list(list), do: length(list)

  defp property("length", text) when is_binary(text),
    do: text |> String.to_charlist() |> Enum.map(&if(&1 > 0xFFFF, do: 2, else: 1)) |> Enum.sum()

  defp property(part, list) when is_list(list) do
    case Integer.parse(part) do
      {index, ""} -> Enum.at(list, index)
      _other -> nil
    end
  end

  defp property(_part, _value), do: nil

  defp truthy?(value), do: value not in [nil, false, "", [], 0]

  defp output(nil), do: ""
  defp output(value) when is_binary(value), do: value
  defp output(value) when is_list(value), do: Enum.map_join(value, ",", &output/1)
  defp output(value) when is_map(value), do: "[object Object]"

  defp output(value) when is_float(value) and value == trunc(value),
    do: Integer.to_string(trunc(value))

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
