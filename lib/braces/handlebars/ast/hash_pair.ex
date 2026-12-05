defmodule Braces.Handlebars.AST.HashPair do
  @moduledoc """
  One `key=value` pair.
  """
  defstruct [:key, :value, :loc]
end
