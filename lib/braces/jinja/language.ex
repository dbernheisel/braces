defmodule Braces.Jinja.Language do
  @moduledoc false
  # The functions of each language of the Jinja family: Braces.Jinja, Braces.Django,
  # Braces.Nunjucks, Braces.Twig and Braces.Tera convert with the same converter, in their
  # dialect.

  defmacro __using__(opts) do
    dialect = Keyword.fetch!(opts, :dialect)
    name = Keyword.fetch!(opts, :name)
    sigil = Keyword.fetch!(opts, :sigil)

    quote bind_quoted: [dialect: dialect, name: name, sigil: sigil] do
      @doc """
      Converts #{name} to Handlebars source, or gives a `Braces.ConversionError` with the line
      and column of what can't be converted. Takes `escape: false` to write values without
      HTML escaping.
      """
      def convert(source, opts \\ []) when is_binary(source),
        do: Braces.Jinja.__convert__(source, unquote(dialect), opts)

      @doc """
      Like `convert/2`, raising `Braces.ConversionError` when the template can't be converted.
      """
      def convert!(source, opts \\ []) do
        case convert(source, opts) do
          {:ok, converted} -> converted
          {:error, error} -> raise error
        end
      end

      @doc """
      Reads #{name} into a `Braces.IR`, for `Braces.convert/2`. Takes `escape: false` when
      the template's values aren't HTML-escaped.
      """
      def to_ir(source, opts \\ []) when is_binary(source),
        do: Braces.Jinja.__to_ir__(source, unquote(dialect), opts)

      @doc """
      Writes a `Braces.IR` as #{name}, or gives a `Braces.ConversionError` for what #{name}
      can't say. The template it writes escapes values as #{name} does with autoescaping on:
      pass `escape: false` for a template without it.
      """
      def from_ir(%Braces.IR{} = ir, opts \\ []),
        do: Braces.Jinja.FromIR.print(ir, unquote(dialect), opts)

      use Braces.Template,
        language: dialect,
        name: name,
        sigil: sigil,
        helpers: [Braces.Filters],
        runtime: Module.concat(Braces.Jinja.Runtime, Macro.camelize(Atom.to_string(dialect)))
    end
  end
end
