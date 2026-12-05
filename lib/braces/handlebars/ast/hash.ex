defmodule Braces.Handlebars.AST.Hash do
  @moduledoc """
  The `key=value` pairs after a helper's params.
  """
  defstruct [:loc, pairs: []]
end
