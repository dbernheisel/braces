defmodule Braces.Handlebars.Template do
  @moduledoc """
  A Handlebars template for `Braces.Handlebars.render/3`: its `source`, its parsed `ast` and, for a
  `~HBS` template, `render`, the function compiled from it that renders it.
  `Braces.Handlebars.compile/2` leaves `render` as `nil`, and `render/3` reads the AST instead.
  `to_string/1` gives the source.
  """
  @enforce_keys [:source, :ast]
  defstruct [:source, :ast, :render]

  defimpl String.Chars do
    def to_string(template), do: template.source
  end
end
