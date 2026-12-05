defmodule Braces.Handlebars.AST.BooleanLiteral do
  @moduledoc """
  `true` or `false`.
  """
  defstruct [:value, :original, :loc]
end
