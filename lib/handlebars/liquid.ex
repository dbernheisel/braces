if Code.ensure_loaded?(Solid) do
  defmodule Handlebars.Liquid do
    @moduledoc """
    How `Handlebars.from_liquid/2` converts Liquid templates to Handlebars templates, and how to
    compute their variables. Both need [Solid](https://hex.pm/packages/solid): Solid parses
    the Liquid, and Solid renders the variables.

    The Handlebars it writes uses only variables, `#if` and `#each`, with no helpers, filters or
    comparisons. So the text of the Liquid template stays in the Handlebars template, and
    everything Liquid computes becomes a variable that the caller supplies for each recipient:

      * Each output, such as `{{ first_name | capitalize }}`, becomes `{{{first_name_capitalize}}}`.
        Triple braces, because Liquid doesn't HTML-escape output.
      * `{{ x | default: "there" }}` becomes `{{#if x}}{{{x}}}{{else}}there{{/if}}`.
      * Each `if`, `elsif`, `unless` and `when` branch becomes `{{#if flag}}`, where `flag` is
        true when Liquid would take that branch.
      * A `for` loop becomes `{{#each list}}`, a list holding one set of variables per
        iteration; its `else` becomes `{{else}}`.
      * `assign` and `capture` produce no output, so they're left out.
      * `tablerow`, `ifchanged`, `cycle`, `increment`, `decrement`, and `for` loops that use
        `break` or `continue` become one variable holding their output.

    The variables are computed by Solid itself: the conversion's `values_template` is your
    template's parse tree with its text left out and every output, branch and loop recorded.
    `render_variables/3` renders it with the data the Liquid template would get.

        iex> {:ok, conversion} = Handlebars.from_liquid(~s(Hi {{ first_name | default: "there" }}!))
        iex> conversion.handlebars
        "Hi {{#if first_name}}{{{first_name}}}{{else}}there{{/if}}!"
        iex> Handlebars.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
        {:ok, %{"first_name" => "Ada"}}
    """

    alias Handlebars.Liquid.{Conversion, Converter, Error}

    @doc false
    def convert(liquid, opts) do
      with {:ok, template} <- parse(liquid),
           :ok <- check(template, liquid, Keyword.get(opts, :filters, [])) do
        {ast, values} = Converter.convert(template.parsed_template)

        {:ok,
         %Conversion{
           ast: ast,
           handlebars: Handlebars.to_string(ast),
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
