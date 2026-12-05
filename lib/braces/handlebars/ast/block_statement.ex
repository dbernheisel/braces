defmodule Braces.Handlebars.AST.BlockStatement do
  @moduledoc """
  `{{#path params hash}}program{{else}}inverse{{/path}}`, an inverted `{{^path}}` block, or a `{{{{raw}}}}` block.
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
