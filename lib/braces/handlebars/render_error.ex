defmodule Braces.Handlebars.RenderError do
  @moduledoc """
  A template that can't be rendered with the data it was given, such as a missing value with
  `strict: true` or a helper that isn't defined. `description` is the message Handlebars.js
  gives for the same template and data where it gives one, except that a strict lookup names
  the object it missed `data` where Handlebars.js writes `[object Object]`. `line` counts from 1 and `column`
  from 0, in UTF-16 code units, at the tag or path that failed, in the partial named by
  `partial` when it failed in one. `message` adds the position and, when the template's source
  is known, its line with a caret under the error.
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
