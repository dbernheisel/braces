defmodule Handlebars.RenderError do
  @moduledoc """
  A template that can't be rendered with the data it was given, such as a missing value with
  `strict: true` or a helper that isn't defined. `description` is the message Handlebars.js
  gives for the same template and data where it gives one. `line` counts from 1 and `column`
  from 0, in UTF-16 code units, at the tag or path that failed. `message` adds the position and,
  when the template's source is known, its line with a caret under the error.
  """
  defexception [:message, :description, :line, :column]

  @doc false
  def exception(opts) do
    description = Keyword.fetch!(opts, :description)

    case Keyword.get(opts, :loc) do
      %{start: %{line: line, column: column}} ->
        snippet =
          case Keyword.get(opts, :source) do
            nil -> ""
            source -> Handlebars.Snippet.at_utf16_column(source, line, column)
          end

        %__MODULE__{
          message: "#{description} - #{line}:#{column}#{snippet}",
          description: description,
          line: line,
          column: column
        }

      nil ->
        %__MODULE__{message: description, description: description}
    end
  end
end
