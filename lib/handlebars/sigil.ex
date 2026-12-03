defmodule Handlebars.Sigil do
  @moduledoc """
  The `~HANDLEBARS` sigil: a Handlebars template parsed at compile time, so a syntax error
  fails the build at the template's line instead of at send time. It gives a
  `Handlebars.Template`.

      iex> import Handlebars.Sigil
      iex> template = ~HANDLEBARS"Hi {{first_name}}!"
      iex> to_string(template)
      "Hi {{first_name}}!"
      iex> [_content, %Handlebars.AST.MustacheStatement{}, _bang] = template.ast.body

  A template that doesn't parse raises a `CompileError` at its line in your file. The message
  gives the line and column in the template, then the template's line with a caret under the
  error:

      # lib/my_app/email.ex, line 3
      ~HANDLEBARS\"\"\"
      {{#if member}}
        Welcome back
      {{/unless}}
      \"\"\"
      # ** (CompileError) lib/my_app/email.ex:4: Handlebars template error: if doesn't match unless - 1:3
      #
      #     {{#if member}}
      #        ^
  """

  alias Handlebars.Template

  defmacro sigil_HANDLEBARS({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    case Handlebars.parse(source) do
      {:ok, ast} ->
        Macro.escape(%Template{source: source, ast: ast})

      {:error, %Handlebars.ParseError{} = error} ->
        template_line = error.line || 1
        first_line = if Keyword.has_key?(meta, :indentation), do: 1, else: 0
        line = __CALLER__.line + first_line + template_line - 1

        raise CompileError,
          file: __CALLER__.file,
          line: line,
          description: "Handlebars template error: #{error.message}"
    end
  end
end
