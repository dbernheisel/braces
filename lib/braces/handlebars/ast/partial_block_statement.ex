defmodule Braces.Handlebars.AST.PartialBlockStatement do
  @moduledoc """
  `{{#> name params hash}}program{{/name}}`.
  """
  defstruct [:name, :hash, :program, :loc, params: [], open_strip: %{}, close_strip: nil]
end
