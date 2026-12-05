defmodule Braces.HubL do
  @moduledoc """
  HubSpot's HubL templates, its Jinja for emails and pages.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ contact.firstname }}!"
      iex> data = %{"contact" => %{"firstname" => "Ada"}}
      iex> Braces.HubL.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.HubL.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.HubL` with `only: :sigils` to compile templates with your code using `~HUBL`.

  ## Defaults for contact fields

  Use `default` to supply a greeting when a contact field is missing.

      iex> source = "Hi {{ contact.firstname|default('there') }}!"
      iex> Braces.HubL.render_to_string(source, %{"contact" => %{}})
      {:ok, "Hi there!"}

  ## Conditional personalization

  Use `personalization_token` to look up a contact field with a fallback. Wrap the greeting in `unless` to skip it when a flag is true.

      iex> source = "{% unless preview %}Hi {{ personalization_token('contact.firstname', 'there') }}!{% endunless %}"
      iex> Braces.HubL.render_to_string(source, %{"contact" => %{"firstname" => "Ada"}})
      {:ok, "Hi Ada!"}

  `Braces.HubL.Phoenix.Engine` renders `.hubl` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

  What `Braces.Jinja` renders, and HubL's own:

    * `{% unless a %}` … `{% endunless %}`.
    * `personalization_token("contact.firstname", "there")`.
    * Loop filters, macros and `{% call %}`, inline ifs, lists, dicts and `range`, as in `Braces.Jinja`.

  Filters HubSpot has and `Braces.Filters` doesn't, such as `format_date`, are yours to give
  as `helpers:`.

  Values are HTML-escaped, except with `|safe`. HubSpot doesn't escape them: pass
  `escape: false` to render as HubSpot does, where `|escape` still escapes.

  `{% set %}` sets a variable, as in `Braces.Jinja`. `{% extends %}`, `{% block %}`
  and `{% include %}` render with the templates given as `templates:` (see
  [Layouts and includes](layouts.md)). Modules and the other tags are a
  `Braces.ConversionError` with the tag's line and column.
  """

  use Braces.Template,
    language: :hubl,
    name: "HubL",
    sigil: "HUBL",
    helpers: [Braces.Filters],
    runtime: Braces.Jinja.Runtime.Hubl

  @doc """
  Converts HubL to Handlebars source, or gives a `Braces.ConversionError`. Takes
  `escape: false` to write values without HTML escaping, as HubSpot does.
  """
  def convert(source, opts \\ []) when is_binary(source),
    do: Braces.Jinja.__convert__(source, :hubl, opts)

  @doc """
  Reads the template into a `Braces.IR`, for `Braces.convert/2`.
  """
  def to_ir(source, opts \\ []) when is_binary(source),
    do: Braces.Jinja.__to_ir__(source, :hubl, opts)

  @doc """
  Writes a `Braces.IR` as HubL, or gives a `Braces.ConversionError` for what HubL can't say.
  """
  def from_ir(%Braces.IR{} = ir, opts \\ []), do: Braces.Jinja.FromIR.print(ir, :hubl, opts)

  @doc """
  Like `convert/2`, raising `Braces.ConversionError` when the template can't be converted.
  """
  def convert!(source, opts \\ []) do
    case convert(source, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end
end
