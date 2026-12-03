if Code.ensure_loaded?(Solid) do
  defmodule Handlebars.Liquid.Error do
    @moduledoc """
    A Liquid template that can't be converted. `line` counts from 1 and `column` from 1, in
    bytes, as Solid reports them; `description` says what's wrong, and `message` adds the
    position and the template's line with a caret under it.
    """

    defexception [:message, :description, :line, :column]

    @impl true
    def exception(opts) do
      description = Keyword.fetch!(opts, :description)
      line = Keyword.fetch!(opts, :line)
      column = Keyword.fetch!(opts, :column)
      snippet = Handlebars.Snippet.at_byte_column(Keyword.fetch!(opts, :source), line, column)

      %__MODULE__{
        message: "#{description} on line #{line}, column #{column}" <> snippet,
        description: description,
        line: line,
        column: column
      }
    end
  end
end
