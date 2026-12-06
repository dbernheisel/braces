if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Mustache.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for `.mustache` files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, mustache: Braces.Mustache.Phoenix.Engine

    Then `embed_templates "emails/*"` turns `emails/welcome.html.mustache` into a `welcome/1`
    function, whose assigns are the template's data: `{{first_name}}` reads `@first_name`.

    The file is parsed when your module compiles, so a template that doesn't parse raises a
    `CompileError` at its line. It renders as `Braces.Mustache.render/3` renders it: a missing
    value renders nothing, as Mustache says. To supply partials or parent templates,
    use `Braces.render/3` with `partials:`.

    In an HTML format, values are HTML-escaped and the result is safe HTML that Phoenix doesn't
    escape again. In other formats, such as `welcome.text.mustache`, values are written as they
    are.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name) do
      output = Braces.Phoenix.output(path, name)

      template =
        case path |> File.read!() |> Braces.Mustache.compile() do
          {:ok, template} -> template
          {:error, error} -> Braces.Phoenix.compile_error!(path, "Mustache", error)
        end

      quote do
        Braces.Mustache.Phoenix.Engine.__render__(
          unquote(Macro.escape(template)),
          var!(assigns),
          unquote(output)
        )
      end
    end

    @doc false
    def __render__(template, assigns, output) do
      case Braces.Mustache.render(template, assigns, escape: output == :html) do
        {:ok, iodata} -> Braces.Phoenix.result(iodata, output)
        {:error, error} -> raise error
      end
    end
  end
end
