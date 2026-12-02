defmodule Handlebars.ParseError do
  @moduledoc """
  A Handlebars template that doesn't parse. `line` counts from 1 and `column` from 0, as
  Handlebars.js reports them.
  """
  defexception [:message, :line, :column, :end_line, :end_column]
end
