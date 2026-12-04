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

    The file is compiled into Elixir code with your module, as `Handlebars.embed_templates/2`
    compiles it, and renders as `Handlebars.render!/3` renders it. A template that doesn't
    parse, or that can't render whatever its data, raises a `CompileError` at its line, with
    the line and a caret under the error. The engine has no custom helpers or partials, so a
    partial, or a helper that isn't built in, fails compilation too. It renders in strict mode,
    as embedded templates do, so a missing value raises a `Handlebars.RenderError`.

    In an HTML format, as Phoenix decides for `.eex` templates, values are escaped as
    Handlebars.js escapes them, and the result is safe HTML that Phoenix doesn't escape again.
    In other formats, such as `welcome.text.hbs`, values are written as they are.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name) do
      output = output(path, name)
      source = File.read!(path)
      {_ast, {args, body}} = Handlebars.Compiler.compile!(source, path, & &1)

      quote do
        Handlebars.Phoenix.Engine.__render__(
          fn unquote_splicing(args) -> unquote(body) end,
          unquote(source),
          var!(assigns),
          unquote(output)
        )
      end
    end

    @doc false
    if Code.ensure_loaded?(Phoenix.Component) do
      def __render__(render, source, assigns, :html),
        do: Handlebars.HTML.__html__(%{html: {:safe, render!(render, source, assigns, [])}})
    else
      def __render__(render, source, assigns, :html),
        do: {:safe, render!(render, source, assigns, [])}
    end

    def __render__(render, source, assigns, :text),
      do: render!(render, source, assigns, no_escape: true)

    defp render!(render, source, assigns, opts) do
      case Handlebars.__render__(render, source, assigns, [strict: true] ++ opts) do
        {:ok, iodata} -> iodata
        {:error, error} -> raise error
      end
    end

    defp output(path, name) do
      case path |> Path.rootname() |> Path.extname() do
        "." <> format ->
          if html_format?(format), do: :html, else: :text

        "" ->
          raise CompileError,
            file: path,
            line: 1,
            description:
              "template paths in Phoenix require the format extension, " <>
                "such as #{name}.html.hbs, got: #{Path.basename(path)}"
      end
    end

    defp html_format?(format) do
      Phoenix.Template.format_encoder(format) == Phoenix.HTML.Engine or
        format in Enum.map(
          Application.get_env(:phoenix_template, :html_formats, []),
          &to_string/1
        )
    end
  end
end
