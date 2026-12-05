defmodule Braces.ASTCase do
  @moduledoc """
  Compares Handlebars ASTs by what they render: without locations, original spellings or
  stripping flags, and with adjacent text joined, since `\\{{` splits text in two.
  """

  alias Braces.Handlebars.AST

  def comparable(%AST.Program{} = program),
    do: %{
      type: :program,
      body: body(program.body),
      params: program.block_params,
      chained: program.chained
    }

  def comparable(%struct{} = node) do
    node
    |> Map.from_struct()
    |> Map.drop([:loc, :original, :left_stripped, :right_stripped])
    |> Map.new(fn {key, value} -> {key, comparable(value)} end)
    |> Map.put(:type, struct)
  end

  def comparable(list) when is_list(list), do: Enum.map(list, &comparable/1)
  def comparable(value), do: value

  defp body(statements) do
    statements
    |> Enum.chunk_by(&match?(%AST.ContentStatement{}, &1))
    |> Enum.flat_map(fn
      [%AST.ContentStatement{} | _] = contents ->
        case Enum.map_join(contents, & &1.value) do
          "" -> []
          text -> [%{type: :content, value: text}]
        end

      statements ->
        Enum.map(statements, &comparable/1)
    end)
  end
end
