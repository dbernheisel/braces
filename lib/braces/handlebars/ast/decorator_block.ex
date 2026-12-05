defmodule Braces.Handlebars.AST.DecoratorBlock do
  @moduledoc """
  `{{#* path params hash}}program{{/path}}`.
  """
  defstruct [
    :path,
    :hash,
    :program,
    :inverse,
    :loc,
    params: [],
    open_strip: %{},
    inverse_strip: nil,
    close_strip: nil
  ]
end
