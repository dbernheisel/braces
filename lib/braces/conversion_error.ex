defmodule Braces.ConversionError do
  @moduledoc """
  A template that can't be converted or rendered: `description` says what, and `line` (from
  1) and `column` (from 0) say where, when they're known.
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
