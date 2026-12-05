defmodule Braces.Handlebars.AST.StringLiteral do
  @moduledoc """
  A quoted string.
  """
  defstruct [:value, :original, :loc]
end
