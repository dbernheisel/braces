if Code.ensure_loaded?(Solid) do
  defmodule Braces.Liquid do
    @moduledoc """
    Liquid templates, rendered with [Solid](https://hex.pm/packages/solid), which computes their
    values as Liquid does. Defined when Solid is installed: add `{:solid, "~> 1.4"}` to your deps.

        iex> Braces.Liquid.render_to_string("Hi {{ name | upcase }}!", %{"name" => "<ada>"})
        {:ok, "Hi &lt;ADA&gt;!"}

    ## Rendering

    `render/3` renders a template with its data. `compile/2` compiles one to render many times,
    and the `~LIQUID` sigil compiles it with your code, so a template Solid can't parse, or that
    uses a tag Braces can't render, is a `CompileError` at its line:

        import Braces.Liquid, only: :sigils
        Braces.render(~LIQUID"Hi {{ name }}", data)

    `Braces.Liquid.Phoenix.Engine` renders `.liquid` files in Phoenix. `Braces.convert/2`
    converts Liquid to and from the other languages.

    ## What renders

    The tags and filters Solid has, and your own filters with Solid's `custom_filters:`
    option. Values are HTML-escaped, where Liquid writes them as they are, except those written
    with `escape` or `escape_once`, and the captured markup of a `capture`; pass `escape: false`
    to write them as Liquid does. See `Braces.Liquid.Conversion` for the details.
    """

    alias Braces.Liquid.{Conversion, Converter, Error}

    @doc """
    Converts a Liquid template to Handlebars: a `Braces.Liquid.Conversion` with the Handlebars
    AST, its source, and the values template that computes its variables, or a
    `Braces.Liquid.Error`. Takes `escape: false` to write values without HTML escaping, as
    Liquid does, and `filters:`, your Solid custom filters module.
    """
    def convert(liquid, opts \\ []) when is_binary(liquid) do
      with {:ok, template} <- parse(liquid),
           :ok <- check(template, liquid, Keyword.get(opts, :filters, [])) do
        {ast, values} = Converter.convert(template.parsed_template, opts)

        {:ok,
         %Conversion{
           ast: ast,
           handlebars: Braces.Handlebars.to_string(ast),
           values_template: %{template | parsed_template: values}
         }}
      end
    end

    defp parse(liquid) do
      case Solid.parse(liquid) do
        {:ok, template} ->
          {:ok, template}

        {:error, %Solid.TemplateError{errors: [error | _]}} ->
          {:error,
           Error.exception(
             description: error.reason,
             line: error.meta.line,
             column: error.meta.column,
             source: liquid
           )}
      end
    end

    defp check(template, liquid, filters) do
      case Converter.unsupported(template.parsed_template, filters) do
        nil ->
          :ok

        {loc, description} ->
          {:error,
           Error.exception(
             description: description,
             line: loc.line,
             column: loc.column,
             source: liquid
           )}
      end
    end

    @doc """
    Reads Liquid into a `Braces.IR`, for `Braces.convert/2`: values are HTML-escaped unless
    `escape: false` is given, as `convert/2` does. Filters become `Braces.Filters` calls, and
    tags Braces can't write in another language, such as `tablerow` or `cycle`, are a
    `Braces.ConversionError`.
    """
    def to_ir(liquid, opts \\ []) when is_binary(liquid) do
      case Solid.parse(liquid) do
        {:ok, template} ->
          Braces.Liquid.ToIR.convert(template, opts)

        {:error, %Solid.TemplateError{errors: [error | _]}} ->
          {:error,
           Braces.ConversionError.exception(
             description: error.reason,
             loc: %{start: %{line: error.meta.line, column: error.meta.column - 1}}
           )}
      end
    end

    @doc """
    Writes a `Braces.IR` as Liquid, for any Liquid engine: an escaped value is written with
    `| escape`, so render it without escaping, as Solid and Shopify do. Another language's
    truth is tested in full, `{% unless x == nil or x == false or x == 0 … %}`, and values
    with filters in a condition are assigned to variables first, named `__value_1` and so on.
    Gives a `Braces.ConversionError` for what Liquid can't say, such as Mustache sections or
    helpers with no Liquid filter.
    """
    def from_ir(%Braces.IR{} = ir, opts \\ []), do: Braces.Liquid.FromIR.print(ir, opts)

    @doc """
    Like `convert/2`, raising `Braces.Liquid.Error` when the template can't be converted.
    """
    def convert!(liquid, opts \\ []) do
      case convert(liquid, opts) do
        {:ok, conversion} -> conversion
        {:error, error} -> raise error
      end
    end

    @doc group: "Rendering"
    @doc """
    Compiles Liquid into a `Braces.Template` for `render/3`, or gives a `Braces.Liquid.Error`.
    Takes `escape: false` to write values without HTML escaping, as Liquid does.
    """
    @spec compile(String.t(), keyword) :: {:ok, Braces.Template.t()} | {:error, Exception.t()}
    def compile(liquid, opts \\ []) when is_binary(liquid) do
      with {:ok, conversion} <- convert(liquid, opts) do
        {:ok,
         %Braces.Template{
           language: :liquid,
           source: liquid,
           template: %Braces.Handlebars.Template{
             source: conversion.handlebars,
             ast: conversion.ast
           },
           values: conversion.values_template
         }}
      end
    end

    @doc group: "Rendering"
    @doc """
    Like `compile/2`, raising the error.
    """
    @spec compile!(String.t(), keyword) :: Braces.Template.t()
    def compile!(liquid, opts \\ []) do
      case compile(liquid, opts) do
        {:ok, template} -> template
        {:error, error} -> raise error
      end
    end

    @doc group: "Rendering"
    @doc """
    The `~LIQUID` sigil: Liquid compiled with your code into a `Braces.Template`, so a
    template Solid can't parse, or that uses a tag or filter Braces can't render, is a
    `CompileError` at its line. Import it with `import Braces.Liquid, only: :sigils`.
    """
    defmacro sigil_LIQUID({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
      line = Braces.Handlebars.Sigil.__line__(meta, __CALLER__)

      conversion =
        case convert(source) do
          {:ok, conversion} ->
            conversion

          {:error, error} ->
            Braces.Template.__compile_error__(__CALLER__.file, line, "Liquid", error)
        end

      {ast, function} =
        Braces.Handlebars.Compiler.compile!(conversion.handlebars, __CALLER__.file, fn _ ->
          line.(1)
        end)

      template =
        Braces.Handlebars.Sigil.__template__(conversion.handlebars, ast, function, __CALLER__)

      quote do
        %Braces.Template{
          language: :liquid,
          source: unquote(source),
          template: unquote(template),
          values: unquote(Macro.escape(conversion.values_template))
        }
      end
    end

    @doc group: "Rendering"
    @doc """
    Renders Liquid, a `Braces.Template` of it, or a conversion, with `data`, to iodata: Solid
    computes the template's values, as `render_variables/3` does, and Braces writes them,
    HTML-escaped unless the template was compiled with `escape: false`.

        iex> Braces.Liquid.render_to_string("Hi {{ name | upcase }}!", %{"name" => "<ada>"})
        {:ok, "Hi &lt;ADA&gt;!"}

    `opts` are `Solid.render/3`'s, with `escape: false` when converting Liquid source.
    Errors are a `Braces.Liquid.Error`, or what `render_variables/3` gives.
    """
    def render(liquid, data, opts \\ [])

    def render(liquid, data, opts) when is_binary(liquid) do
      {convert_opts, opts} = Keyword.split(opts, [:escape])

      with {:ok, conversion} <- convert(liquid, convert_opts), do: render(conversion, data, opts)
    end

    def render(%Braces.Template{language: :liquid} = template, data, opts) do
      with {:ok, variables} <-
             render_variables(%Conversion{values_template: template.values}, data, opts),
           do: Braces.Handlebars.render(template.template, variables)
    end

    def render(%Conversion{} = conversion, data, opts) do
      with {:ok, variables} <- render_variables(conversion, data, opts),
           do: Braces.Handlebars.render(conversion.ast, variables)
    end

    @doc group: "Rendering"
    @doc """
    Like `render/3`, giving a string.
    """
    def render_to_string(liquid, data, opts \\ []) do
      with {:ok, iodata} <- render(liquid, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
    end

    @doc """
    Renders a conversion's variables for one recipient: a map of names to strings, `true` for
    branches taken, and lists of maps for loops, ready to pass to a Handlebars renderer with the
    conversion's `handlebars`. `data` and `opts` are what `Solid.render/3` takes for the
    original template.

    When Solid reports an error rendering a tag, such as comparing a string with a number, the
    result is that error's text, `{:error, "Liquid error (line 7): …"}`. Errors in an output,
    such as dividing by zero, become its text, as Solid renders them. With Solid's
    `strict_variables` or `strict_filters` options, what Solid collects is
    `{:error, [exception]}`.
    """
    def render_variables(%Conversion{values_template: template}, data, opts \\ []) do
      case Solid.render(template, data, opts) do
        {:ok, output, _errors} -> collect(output, %{})
        {:error, errors, _output} -> {:error, errors}
      end
    end

    defp collect([], variables), do: {:ok, variables}

    defp collect([head | tail], variables) do
      with {:ok, variables} <- collect(head, variables), do: collect(tail, variables)
    end

    defp collect({:value, name, value}, variables), do: {:ok, Map.put(variables, name, value)}
    defp collect({:flag, name}, variables), do: {:ok, Map.put(variables, name, true)}

    defp collect({:loop, name, output}, variables) do
      with {:ok, variables, frames} <- frames(output, variables, []) do
        {:ok, Map.put(variables, name, Enum.reverse(frames))}
      end
    end

    defp collect(text, variables) when is_binary(text) do
      case String.trim(text) do
        "" -> {:ok, variables}
        error -> {:error, error}
      end
    end

    defp frames([], variables, frames), do: {:ok, variables, frames}

    defp frames([head | tail], variables, frames) do
      with {:ok, variables, frames} <- frames(head, variables, frames),
           do: frames(tail, variables, frames)
    end

    defp frames({:frame, nil, output}, variables, frames) do
      with {:ok, frame} <- collect(output, %{}), do: {:ok, variables, [frame | frames]}
    end

    defp frames(output, variables, frames) do
      with {:ok, variables} <- collect(output, variables), do: {:ok, variables, frames}
    end
  end
end
