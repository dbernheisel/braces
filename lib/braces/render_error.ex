defmodule Braces.RenderError do
  @moduledoc """
  A template that can't be rendered with the data and options it was given.

  `description` explains what failed. When a location is available, `line` starts at 1
  and `column` starts at 0. Handlebars columns count UTF-16 code units.
  `partial` names the partial where the error occurred, when available.
  `message` includes the location and a source excerpt when the renderer has one.
  """
  defexception [:message, :description, :line, :column, :partial]

  @doc false
  def exception(opts) do
    description = Keyword.fetch!(opts, :description)

    case Keyword.get(opts, :loc) do
      %{start: %{line: line, column: column}} ->
        snippet =
          case Keyword.get(opts, :source) do
            nil -> ""
            source -> Braces.Snippet.at_utf16_column(source, line, column)
          end

        partial = Keyword.get(opts, :partial)
        where = if partial, do: " in partial #{partial}", else: ""

        %__MODULE__{
          message: "#{description} - #{line}:#{column}#{where}#{snippet}",
          description: description,
          line: line,
          column: column,
          partial: partial
        }

      nil ->
        %__MODULE__{message: description, description: description}
    end
  end
end
