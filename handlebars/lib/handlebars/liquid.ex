defmodule Handlebars.Liquid do
  @moduledoc """
  Converts Liquid templates, in Solid's dialect, to Handlebars templates that Mailtrap can
  render.

  Mailtrap's Handlebars has no helpers, filters or comparisons: only variables, `#if`,
  `#unless`, `#each` and `#with`. So the text of the Liquid template stays in the Handlebars
  template, and everything Liquid computes becomes a variable that the caller supplies for
  each recipient:

    * Each output, such as `{{ first_name | capitalize }}`, becomes `{{{first_name_capitalize}}}`.
      Triple braces, because Liquid doesn't HTML-escape output.
    * `{{ x | default: "there" }}` becomes `{{#if x}}{{{x}}}{{else}}there{{/if}}`.
    * Each `if`, `elsif`, `unless` and `when` branch becomes `{{#if flag}}`, where `flag` is
      true when Liquid would take that branch.
    * A `for` loop becomes `{{#each list}}`, a list holding one set of variables per
      iteration; its `else` becomes `{{else}}`.
    * `assign` and `capture` produce no output, so they're left out.
    * `tablerow`, `ifchanged`, `liquid`, `cycle`, `increment`, `decrement`, and `for` loops that
      use `break` or `continue` become one variable holding their output.

  The variables are computed by Liquid itself: `convert/2` also returns a values template,
  your template with its text left out and every output, branch and loop recorded. Render it
  with Solid, with the same data, and `variables/1` reads the variables from the result. With
  Solid installed, `render_variables/3` does both.

      iex> {:ok, conversion} = Handlebars.Liquid.convert(~s(Hi {{ first_name | default: "there" }}!))
      iex> conversion.handlebars
      "Hi {{#if first_name}}{{{first_name}}}{{else}}there{{/if}}!"
      iex> Handlebars.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
      {:ok, %{"first_name" => "Ada"}}
  """

  alias Handlebars.Liquid.{Conversion, Converter, Error, Parser}

  @doc """
  Converts a Liquid template to a `Handlebars.Liquid.Conversion`.

  Returns a `Handlebars.Liquid.Error` with the line and column of the first thing that can't be
  converted: a syntax error, an unknown tag or filter, `render` or `include`, or a `break`
  outside a loop.

  ## Options

    * `:filters` - names of custom filters the values template's Liquid renderer knows, on top
      of Solid's standard filters.

  ## Examples

      iex> {:ok, conversion} = Handlebars.Liquid.convert("{% if vip %}Welcome back{% else %}Hello{% endif %}")
      iex> conversion.handlebars
      "{{#if if_vip}}Welcome back{{else}}Hello{{/if}}"

      iex> {:error, error} = Handlebars.Liquid.convert("Hi\\n{{ name | shout }}")
      iex> {error.description, error.line, error.column}
      {"Unknown filter 'shout'", 2, 11}
  """
  @spec convert(String.t(), keyword) :: {:ok, Conversion.t()} | {:error, Error.t()}
  def convert(liquid, opts \\ []) when is_binary(liquid) do
    with {:ok, nodes} <- Parser.parse(liquid, opts) do
      {handlebars, values_template} = Converter.convert(nodes, liquid)
      {:ok, %Conversion{handlebars: handlebars, values_template: values_template}}
    end
  end

  @doc """
  Like `convert/2`, raising `Handlebars.Liquid.Error` when the template can't be converted.
  """
  @spec convert!(String.t(), keyword) :: Conversion.t()
  def convert!(liquid, opts \\ []) do
    case convert(liquid, opts) do
      {:ok, conversion} -> conversion
      {:error, error} -> raise error
    end
  end

  @doc """
  Reads a recipient's variables from the rendered values template: a map of names to strings,
  `true` for branches taken, and lists of maps for loops, ready to send to Mailtrap as
  template variables.

      iex> Handlebars.Liquid.variables("Vname=QWRh;Tif_vip;[for_item_in_items;(Vitem=YQ==;)(Vitem=Yg==;)]")
      {:ok, %{"name" => "Ada", "if_vip" => true, "for_item_in_items" => [%{"item" => "a"}, %{"item" => "b"}]}}
  """
  @spec variables(String.t()) :: {:ok, map} | {:error, String.t()}
  def variables(rendered) when is_binary(rendered), do: decode(rendered, [{:frame, %{}}])

  if Code.ensure_loaded?(Solid) do
    @doc """
    Renders the conversion's values template with Solid and reads the variables from it.
    `data` and `opts` are what `Solid.render/3` takes for the original template.

    Only defined when Solid is installed.
    """
    @spec render_variables(Conversion.t(), map, keyword) :: {:ok, map} | {:error, term}
    def render_variables(%Conversion{values_template: values_template}, data, opts \\ []) do
      with {:ok, template} <- Solid.parse(values_template),
           {:ok, rendered, _errors} <- Solid.render(template, data, opts) do
        variables(IO.iodata_to_binary(rendered))
      end
    end
  end

  defp decode(<<c, rest::binary>>, stack) when c in ~c" \t\r\n", do: decode(rest, stack)

  defp decode("V" <> rest, stack) do
    with {:ok, name, "=" <> rest} <- name(rest),
         [encoded, rest] <- :binary.split(rest, ";"),
         {:ok, value} <- Base.decode64(encoded) do
      decode(rest, put(stack, name, value))
    else
      _ -> {:error, "Invalid value record"}
    end
  end

  defp decode("T" <> rest, stack) do
    case name(rest) do
      {:ok, name, ";" <> rest} -> decode(rest, put(stack, name, true))
      _ -> {:error, "Invalid branch record"}
    end
  end

  defp decode("[" <> rest, stack) do
    case name(rest) do
      {:ok, name, ";" <> rest} -> decode(rest, [{:list, name, []} | stack])
      _ -> {:error, "Invalid loop record"}
    end
  end

  defp decode("(" <> rest, [{:list, _, _} | _] = stack), do: decode(rest, [{:frame, %{}} | stack])

  defp decode(")" <> rest, [{:frame, frame}, {:list, name, frames} | stack]),
    do: decode(rest, [{:list, name, [frame | frames]} | stack])

  defp decode("]" <> rest, [{:list, name, frames} | stack]),
    do: decode(rest, put(stack, name, Enum.reverse(frames)))

  defp decode("", [{:frame, variables}]), do: {:ok, variables}
  defp decode("", _stack), do: {:error, "Unexpected end of the rendered values"}

  defp decode(<<c::utf8, _::binary>>, _stack),
    do: {:error, "Unexpected #{inspect(<<c::utf8>>)} in the rendered values"}

  defp decode(_rendered, _stack), do: {:error, "Invalid rendered values"}

  defp name(text) do
    case Regex.run(~r/\A[a-z0-9_]+/, text) do
      [name] -> {:ok, name, binary_part(text, byte_size(name), byte_size(text) - byte_size(name))}
      nil -> :error
    end
  end

  defp put([{:frame, frame} | stack], name, value),
    do: [{:frame, Map.put(frame, name, value)} | stack]

  defp put([list | stack], name, value), do: [list | put(stack, name, value)]
end
