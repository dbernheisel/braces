defmodule Braces.Handlebars.AST.PartialStatement do
  @moduledoc """
  `{{> name params hash}}`; `indent` is the whitespace before a standalone partial.
  """
  defstruct [:name, :hash, :loc, params: [], indent: "", strip: %{open: false, close: false}]
end
