defmodule Braces.Handlebars.AST.HashLiteral do
  @moduledoc """
  A mustache or sub-expression that is only `key=value` pairs, such as `{{(a=b)}}`.
  """
  defstruct [:loc, pairs: []]
end
