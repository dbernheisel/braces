defmodule Braces.HubL do
  @moduledoc """
  HubSpot's HubL templates, its Jinja for emails and pages.

      iex> Braces.HubL.render_to_string("Hi {{ contact.firstname|default('there') }}!", %{"contact" => %{}})
      {:ok, "Hi there!"}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~HUBL`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.HubL, only: :sigils
      Braces.render(~HUBL"Hi {{ contact.firstname }}", data)

  `Braces.HubL.Phoenix.Engine` renders ``.hubl`` files in Phoenix. `Braces.convert/2` converts HubL
  to and from the other languages.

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
