defmodule Handlebars do
  @moduledoc """
  Handlebars templates in Elixir: a parser ported from Handlebars.js's
  [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser), a printer back to
  source (`to_string/1`), the `~HANDLEBARS` sigil (`Handlebars.Sigil`), and converters to
  Liquid (`to_liquid/1`) and, when [Solid](https://hex.pm/packages/solid) is installed, from
  Liquid (`from_liquid/2`, explained in `Handlebars.Liquid`).

  The parser gives the same AST as handlebars-parser, as `Handlebars.AST` structs, with each
  node's `loc` (`line` from 1, `column` from 0, in UTF-16 code units as Handlebars.js counts). `parse/2` applies Handlebars' whitespace
  control: `~` strips, and block, comment and partial tags alone on a line take the line
  with them. `parse_without_processing/1` leaves the text as written.
  """

  import Kernel, except: [to_string: 1]

  alias Handlebars.{Parser, Source, WhitespaceControl}

  @doc """
  Parses a Handlebars template into its AST, after whitespace control.

  Pass `ignore_standalone: true` to keep the lines around block, comment and partial tags
  alone on their line, as Handlebars.js's `ignoreStandalone` does.

      iex> {:ok, ast} = Handlebars.parse("Hi {{name}}")
      iex> [%Handlebars.AST.ContentStatement{value: "Hi "}, %Handlebars.AST.MustacheStatement{}] = ast.body

      iex> {:error, error} = Handlebars.parse("{{#if a}}{{/each}}")
      iex> error.description
      "if doesn't match each - 1:3"
      iex> error.message
      "if doesn't match each - 1:3\\n\\n    {{#if a}}{{/each}}\\n       ^"
  """
  def parse(source, opts \\ []) when is_binary(source) do
    with {:ok, program} <- Parser.parse(source) do
      {:ok, WhitespaceControl.process(program, opts)}
    end
  end

  @doc """
  Like `parse/2`, raising `Handlebars.ParseError` when the template doesn't parse.
  """
  def parse!(source, opts \\ []) do
    case parse(source, opts) do
      {:ok, program} -> program
      {:error, error} -> raise error
    end
  end

  @doc """
  Parses a Handlebars template into its AST with no whitespace control: each
  `Handlebars.AST.ContentStatement`'s `value` is the text as written.
  """
  def parse_without_processing(source) when is_binary(source), do: Parser.parse(source)

  @doc """
  Prints an AST as Handlebars source.

  The text is printed as it is in the AST, so print what `parse_without_processing/1` gives, or
  an AST you built: printing what `parse/2` gives and parsing the result would apply whitespace
  control twice. Raises `ArgumentError` for an AST that no source parses to, such as text
  ending in `{` right before a tag.

      iex> Handlebars.to_string(Handlebars.parse!("{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"))
      "{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"
  """
  def to_string(%Handlebars.AST.Program{} = program), do: Source.print(program)

  @doc """
  Converts a Handlebars AST, as `parse/2` gives it, to a Liquid template that Solid renders as
  Handlebars.js renders the Handlebars. It covers templates without custom helpers: variables,
  paths, `#if`, `#unless`, `#each` and `#with` with `{{else}}`, and `@index`, `@first`, `@last`
  and `@key` in `#each`. Anything else, such as helpers, partials or `{{^…}}`, is a
  `Handlebars.ConversionError` with its line and column.

  Values are written as JavaScript writes them, and HTML-escaped as Handlebars escapes them.
  The data has to be what JSON gives, with lists for `#each`. See the README for the few
  values that render differently.

  When Solid is installed, the Liquid is checked with `Solid.parse/2` before it's returned.

      iex> {:ok, liquid} = Handlebars.to_liquid(Handlebars.parse!("{{#each items}}{{@index}}: {{{name}}} {{/each}}"))
      iex> liquid
      ~s({% for __each_1 in items %}{{ forloop.index0 | join: "," | escape | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;" }}: {{ __each_1.name | join: "," }} {% endfor %})

      iex> {:error, error} = Handlebars.to_liquid(Handlebars.parse!("Hi\\n{{> footer}}"))
      iex> error.message
      "Partials aren't supported on line 2, column 0"
  """
  def to_liquid(%Handlebars.AST.Program{} = program) do
    with {:ok, liquid} <- Handlebars.ToLiquid.convert(program),
         :ok <- check_liquid(liquid) do
      {:ok, liquid}
    end
  end

  if Code.ensure_loaded?(Solid) do
    defp check_liquid(liquid) do
      case Solid.parse(liquid) do
        {:ok, _template} ->
          :ok

        {:error, error} ->
          description = "Solid can't parse the Liquid: " <> Exception.message(error)
          {:error, Handlebars.ConversionError.exception(description: description, loc: nil)}
      end
    end
  else
    defp check_liquid(_liquid), do: :ok
  end

  @doc """
  Like `to_liquid/1`, raising `Handlebars.ConversionError` when the template can't be converted.
  """
  def to_liquid!(program) do
    case to_liquid(program) do
      {:ok, liquid} -> liquid
      {:error, error} -> raise error
    end
  end

  if Code.ensure_loaded?(Solid) do
    @doc """
    Converts a Liquid template to Handlebars: a `Handlebars.Liquid.Conversion` with the
    Handlebars AST, its source, and the values template that computes its variables. Solid
    parses the Liquid, so this is only defined when Solid is installed. See `Handlebars.Liquid`
    for how it converts.

    Returns a `Handlebars.Liquid.Error` with the line and column of the first thing that can't be
    converted: a syntax error or unknown tag, as Solid reports it, a filter Solid doesn't have,
    or `render`.

    ## Options

      * `:filters` - names of custom filters your Solid renderer knows, on top of Solid's
        standard filters.

    ## Examples

        iex> {:ok, conversion} = Handlebars.from_liquid("{% if vip %}Welcome back{% else %}Hello{% endif %}")
        iex> conversion.handlebars
        "{{#if if_vip}}Welcome back{{else}}Hello{{/if}}"
        iex> [%Handlebars.AST.BlockStatement{path: %{original: "if"}}] = conversion.ast.body

        iex> {:error, error} = Handlebars.from_liquid("Hi\\n{{ name | shout }}")
        iex> {error.description, error.line, error.column}
        {"Unknown filter 'shout'", 2, 11}
        iex> error.message
        "Unknown filter 'shout' on line 2, column 11\\n\\n    {{ name | shout }}\\n              ^"
    """
    def from_liquid(liquid, opts \\ []) when is_binary(liquid),
      do: Handlebars.Liquid.convert(liquid, opts)

    @doc """
    Like `from_liquid/2`, raising `Handlebars.Liquid.Error` when the template can't be converted.
    """
    def from_liquid!(liquid, opts \\ []) do
      case from_liquid(liquid, opts) do
        {:ok, conversion} -> conversion
        {:error, error} -> raise error
      end
    end
  end
end
