defmodule Braces.Mustache.ParseError do
  @moduledoc """
  A Mustache template that doesn't parse. `description` says what's wrong, `line` counts from
  1 and `column` from 0, and `message` adds the template's line with a caret under the error.
  """

  defexception [:message, :description, :line, :column]

  @doc false
  def new(description, source, offset) do
    before = binary_part(source, 0, offset)
    lines = String.split(before, "\n")
    line = length(lines)
    column = lines |> List.last() |> String.length()
    snippet = Braces.Snippet.at_byte_column(source, line, byte_size(List.last(lines)) + 1)

    %__MODULE__{
      message: "#{description} on line #{line}, column #{column}" <> to_string(snippet),
      description: description,
      line: line,
      column: column
    }
  end
end
