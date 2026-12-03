defmodule Handlebars.ConversionError do
  @moduledoc """
  A Handlebars template that `Handlebars.to_liquid/1` can't convert: `description` says what,
  and `line` (from 1) and `column` (from 0) say where, when the AST has locations.
  """
  defexception [:message, :description, :line, :column]

  @impl true
  def exception(description: description, loc: %{start: %{line: line, column: column}}) do
    %__MODULE__{
      message: "#{description} on line #{line}, column #{column}",
      description: description,
      line: line,
      column: column
    }
  end

  def exception(description: description, loc: nil),
    do: %__MODULE__{message: description, description: description}
end
