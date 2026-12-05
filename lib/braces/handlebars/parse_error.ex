defmodule Braces.Handlebars.ParseError do
  @moduledoc """
  A Handlebars template that doesn't parse. `line` counts from 1 and `column` from 0, in UTF-16
  code units, as Handlebars.js reports them. `description` is Handlebars.js's message, and
  `message` adds the template's line with a caret under the error.
  """
  defexception [:message, :description, :line, :column, :end_line, :end_column]
end
