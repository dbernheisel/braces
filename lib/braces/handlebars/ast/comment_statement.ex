defmodule Braces.Handlebars.AST.CommentStatement do
  @moduledoc """
  `{{! … }}` or `{{!-- … --}}`; `value` is the text inside.
  """
  defstruct [:value, :loc, strip: %{open: false, close: false}]
end
