if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Handlebars.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for `.hbs` files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, hbs: Handlebars.Phoenix.Engine

    Then `embed_templates "emails/*"` in a `Phoenix.Component` module, or a Phoenix view, turns
    `emails/welcome.html.hbs` into a `welcome/1` function. Its assigns are the template's data,
    so `{{first_name}}` reads `@first_name`.

    The file is parsed when your module compiles: a template that doesn't parse raises a
    `CompileError` at its line, with the line and a caret under the error. It renders with
    `Handlebars.render!/3`, so what can't be rendered raises a `Handlebars.RenderError`.

    In an HTML format, as Phoenix decides for `.eex` templates, values are escaped as
    Handlebars.js escapes them, and the result is safe HTML that Phoenix doesn't escape again.
    In other formats, such as `welcome.text.hbs`, values are written as they are.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, _name) do
      template =
        case path |> File.read!() |> Handlebars.compile() do
          {:ok, template} ->
            template

          {:error, error} ->
            raise CompileError,
              file: path,
              line: error.line || 1,
              description: "Handlebars template error: " <> error.message
        end

      quote do
        Handlebars.Phoenix.Engine.__render__(
          unquote(Macro.escape(template)),
          var!(assigns),
          unquote(output(path))
        )
      end
    end

    @doc false
    if Code.ensure_loaded?(Phoenix.Component) do
      def __render__(template, assigns, :html),
        do: Handlebars.Phoenix.__html__(%{html: {:safe, Handlebars.render!(template, assigns)}})
    else
      def __render__(template, assigns, :html), do: {:safe, Handlebars.render!(template, assigns)}
    end

    def __render__(template, assigns, :text),
      do: Handlebars.render!(template, assigns, no_escape: true)

    defp output(path) do
      if path |> Path.rootname() |> Path.extname() |> html_format?(), do: :html, else: :text
    end

    defp html_format?("." <> format) do
      Phoenix.Template.format_encoder(format) == Phoenix.HTML.Engine or
        format in Enum.map(
          Application.get_env(:phoenix_template, :html_formats, []),
          &to_string/1
        )
    end

    defp html_format?(""), do: false
  end
end
