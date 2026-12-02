defmodule Handlebars.Template do
  @moduledoc """
  A Handlebars template checked at compile time by `Handlebars.Sigil`: its `source`, which is
  what a renderer such as Mailtrap takes, and its parsed `ast`. `to_string/1` gives the source.
  """
  @enforce_keys [:source, :ast]
  defstruct [:source, :ast]

  defimpl String.Chars do
    def to_string(template), do: template.source
  end
end
