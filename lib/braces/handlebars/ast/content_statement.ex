defmodule Braces.Handlebars.AST.ContentStatement do
  @moduledoc """
  Text between mustaches. `original` is the text as written and `value` the text after whitespace control.
  """
  defstruct [:value, :original, :loc, left_stripped: false, right_stripped: false]
end
