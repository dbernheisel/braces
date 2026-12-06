defmodule Braces.ParseError do
  @moduledoc """
  A template that can't be parsed or compiled from source.

  `description` explains what failed. Positions, when available, start at line 1
  and column 0. Handlebars positions are measured in UTF-16 code units. Some parsers
  include a source excerpt in `message` and provide `end_line` and `end_column`.
  """

  defexception [:message, :description, :line, :column, :end_line, :end_column]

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

  def exception(opts), do: super(opts)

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
