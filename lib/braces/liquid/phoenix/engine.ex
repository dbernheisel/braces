if Code.ensure_loaded?(Phoenix.Template) and Code.ensure_loaded?(Solid) do
  defmodule Braces.Liquid.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for `.liquid` files. Only defined when `phoenix_template` and
    `solid` are installed.

        # config/config.exs
        config :phoenix_template, :template_engines, liquid: Braces.Liquid.Phoenix.Engine

    Then `embed_templates "emails/*"` turns `emails/welcome.html.liquid` into a `welcome/1`
    function, whose assigns are the template's data: `{{ first_name }}` reads `@first_name`.

    The file is converted with `Braces.Liquid.convert/2` when your module compiles, so a
    template that Solid can't parse, or that can't be converted, raises a `CompileError` at its
    line. It renders as `Braces.Liquid.render/3` renders it: Solid computes the template's
    values from the assigns, with their keys as strings, and the converted Handlebars writes
    them.

    In an HTML format, values are HTML-escaped (see `Braces.Liquid`) and the result is safe HTML
    that Phoenix doesn't escape again. In other formats, such as `welcome.text.liquid`, values
    are written as they are, as Liquid writes them.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name) do
      output = Braces.Phoenix.output(path, name)

      conversion =
        case path |> File.read!() |> Braces.Liquid.convert(escape: output == :html) do
          {:ok, conversion} -> conversion
          {:error, error} -> Braces.Phoenix.compile_error!(path, "Liquid", error)
        end

      {_ast, {args, body}} =
        Braces.Handlebars.Compiler.compile!(conversion.handlebars, path, fn _line -> 1 end)

      quote do
        Braces.Liquid.Phoenix.Engine.__render__(
          fn unquote_splicing(args) -> unquote(body) end,
          unquote(Macro.escape(%{conversion | ast: nil})),
          var!(assigns),
          unquote(output)
        )
      end
    end

    @doc false
    def __render__(render, conversion, assigns, output) do
      case Braces.Liquid.render_variables(conversion, Braces.Phoenix.string_keys(assigns)) do
        {:ok, variables} ->
          Braces.Handlebars.Phoenix.Engine.__render__(
            render,
            conversion.handlebars,
            variables,
            output,
            []
          )

        {:error, errors} ->
          raise ArgumentError, "Liquid template error: #{inspect(errors)}"
      end
    end
  end
end
