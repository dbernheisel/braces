if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Handlebars.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for `.hbs` files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, hbs: Braces.Handlebars.Phoenix.Engine

    Then `embed_templates "emails/*"` in a `Phoenix.Component` module, or a Phoenix view, turns
    `emails/welcome.html.hbs` into a `welcome/1` function. Its assigns are the template's data,
    so `{{first_name}}` reads `@first_name`.

    The file is compiled into Elixir code with your module, as `Braces.Handlebars.embed_templates/2`
    compiles it, and renders as `Braces.Handlebars.render!/3` renders it. A template that doesn't
    parse, or that can't render whatever its data, raises a `CompileError` at its line, with
    the line and a caret under the error. The engine has no custom helpers or partials, so a
    partial, or a helper that isn't built in, fails compilation too. It renders in strict mode,
    as embedded templates do, so a missing value raises a `Braces.Handlebars.RenderError`.

    In an HTML format, as Phoenix decides for `.eex` templates, values are escaped as
    Handlebars.js escapes them, and the result is safe HTML that Phoenix doesn't escape again.
    In other formats, such as `welcome.text.hbs`, values are written as they are.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name) do
      output = Braces.Phoenix.output(path, name)
      source = File.read!(path)
      {_ast, {args, body}} = Braces.Handlebars.Compiler.compile!(source, path, & &1)

      quote do
        Braces.Handlebars.Phoenix.Engine.__render__(
          fn unquote_splicing(args) -> unquote(body) end,
          unquote(source),
          var!(assigns),
          unquote(output)
        )
      end
    end

    @doc false
    def __render__(render, source, assigns, output, opts \\ [strict: true]) do
      opts = if output == :text, do: [no_escape: true] ++ opts, else: opts

      case Braces.Handlebars.__render__(render, source, assigns, opts) do
        {:ok, iodata} -> Braces.Phoenix.result(iodata, output)
        {:error, error} -> raise error
      end
    end
  end
end
