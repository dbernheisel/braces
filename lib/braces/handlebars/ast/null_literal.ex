defmodule Braces.Handlebars.AST.NullLiteral do
  @moduledoc """
  `null`.
  """
  defstruct [:loc, value: nil, original: nil]
end
