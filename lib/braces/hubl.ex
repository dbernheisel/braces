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
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.HubL` with `only: :sigils` to compile templates with your code using `~HUBL`.

  ## Paths and filters

  Read properties such as `contact.firstname` with a dotted path. A pipe
  passes a value into a filter, and the resulting value is what the output tag writes.

      iex> source = "{{ contact.firstname|upper }}"
      iex> Braces.HubL.render_to_string(source, %{"contact" => %{"firstname" => "Ada"}})
      {:ok, "ADA"}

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

  ## Looping over personalized content

  Iterate over the contact's items with `for`. Use `loop.index` for the
  display position and `loop.last` to place separators between items.

      iex> source = "{% for item in items %}{{ loop.index }}. {{ item.name|upper }}{% unless loop.last %}, {% endunless %}{% endfor %}"
      iex> Braces.HubL.render_to_string(source, %{"items" => [%{"name" => "Tea"}, %{"name" => "Cake"}]})
      {:ok, "1. TEA, 2. CAKE"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capitalize`](`Braces.Helpers.capitalize/2`), [`center`](`Braces.Jinja.Helpers.center/2`),
    [`format`](`Braces.Jinja.Helpers.format/2`), [`indent`](`Braces.Jinja.Helpers.indent/2`),
    [`lower`](`Braces.Helpers.lower/2`), [`replace`](`Braces.Helpers.replace/3`),
    [`striptags`](`Braces.Helpers.striptags/2`), [`title`](`Braces.Helpers.title/2`),
    [`trim`](`Braces.Helpers.trim/2`), [`truncate`](`Braces.Helpers.truncate/2`),
    [`upper`](`Braces.Helpers.upper/2`), [`urlencode`](`Braces.Helpers.urlencode/2`),
    [`urlize`](`Braces.Jinja.Helpers.urlize/2`), [`wordcount`](`Braces.Jinja.Helpers.wordcount/2`),
    [`wordwrap`](`Braces.Jinja.Helpers.wordwrap/2`).
  - **Collections** — [`batch`](`Braces.Jinja.Helpers.batch/3`),
    [`dictsort`](`Braces.Jinja.Helpers.dictsort/2`), [`first`](`Braces.Helpers.first/2`),
    [`groupby`](`Braces.Jinja.Helpers.groupby/3`), [`items`](`Braces.Jinja.Helpers.items/2`),
    [`join`](`Braces.Helpers.join/2`), [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
    [`list`](`Braces.Jinja.Helpers.list/2`), [`map`](`Braces.Jinja.Helpers.map/2`),
    [`reject`](`Braces.Jinja.Helpers.reject/2`), [`rejectattr`](`Braces.Jinja.Helpers.rejectattr/3`),
    [`reverse`](`Braces.Helpers.reverse/2`), [`select`](`Braces.Jinja.Helpers.select/2`),
    [`selectattr`](`Braces.Jinja.Helpers.selectattr/3`), [`slice`](`Braces.Jinja.Helpers.slice/3`),
    [`sort`](`Braces.Jinja.Helpers.sort/2`), [`unique`](`Braces.Jinja.Helpers.unique/2`).
  - **Numbers and sizes** — [`abs`](`Braces.Helpers.abs/2`),
    [`filesizeformat`](`Braces.Jinja.Helpers.filesizeformat/2`), [`float`](`Braces.Jinja.Helpers.float/2`),
    [`int`](`Braces.Jinja.Helpers.int/2`), [`max`](`Braces.Jinja.Helpers.max/2`),
    [`min`](`Braces.Jinja.Helpers.min/2`), [`round`](`Braces.Helpers.round/2`),
    [`sum`](`Braces.Jinja.Helpers.sum/2`).
  - **Dates** — [`format_date`](`Braces.HubL.Helpers.format_date/3`).
  - **Defaults and escaping** — [`d`](`Braces.Helpers.default/3`), [`default`](`Braces.Helpers.default/3`),
    [`e`](`Braces.Helpers.e/2`), [`escape`](`Braces.Helpers.escape/2`),
    [`escape_html`](`Braces.Helpers.escape_html/2`), [`forceescape`](`Braces.Helpers.force_escape/2`),
    [`safe`](`Braces.Helpers.safe/2`), [`xmlattr`](`Braces.Jinja.Helpers.xmlattr/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.HubL.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.HubL, only: :sigils

      template = ~HUBL"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Filter recipients in the loop

  A loop filter skips entries that fail its condition. The loop index counts the selected entries.

      iex> source = "{% for c in contacts if c.active %}{{ loop.index }}. {{ c.firstname }};{% endfor %}"
      iex> Braces.HubL.render_to_string(source, %{"contacts" => [%{"firstname" => "Bo", "active" => false}, %{"firstname" => "Ada", "active" => true}]})
      {:ok, "1. Ada;"}

  ### Reuse a personalized component

  A macro can wrap a block with markup. `caller()` renders the block passed with `call`.

      iex> source = "{% macro card() %}<section>{{caller()}}</section>{% endmacro %}{% call card() %}Hi {{ contact.firstname }}{% endcall %}"
      iex> Braces.HubL.render_to_string(source, %{"contact" => %{"firstname" => "Ada"}})
      {:ok, "<section>Hi Ada</section>"}

  ### Render a custom module

  Supply the module's template under its `path` in `templates:`. Fields passed
  in the tag are available under `module` in that template.

      iex> source = ~s|{% module "hero" path="./hero", title=contact.firstname %}|
      iex> templates = %{"./hero" => "<h1>{{ module.title }}</h1>"}
      iex> Braces.HubL.render_to_string(source, %{"contact" => %{"firstname" => "Ada"}}, templates: templates)
      {:ok, "<h1>Ada</h1>"}

  ## Compatibility notes

  Standalone HubL writes values as-is by default. Pass `escape: true` to enable
  HTML autoescaping, or use `|escape` on individual values. Phoenix autoescapes
  `.html.hubl` files.

  Custom `module` tags render supplied templates with explicit field values.
  HubSpot's module catalog, editor, and drag-and-drop layout tags require the
  hosted CMS. The built-in `format_date` uses English without extra dependencies.
  Add [Localize](https://hex.pm/packages/localize) to your application for
  locale-specific date styles and patterns. See `Braces.HubL.Helpers.format_date/3`.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the HubL engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, hubl: Braces.HubL.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.hubl` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Template,
    language: :hubl,
    name: "HubL",
    sigil: "HUBL",
    runtime: Braces.Jinja.Runtime.Hubl

  @doc """
  Converts HubL to Handlebars source.
  Returns a `Braces.ParseError` for source that fails to parse or a
  `Braces.ConversionError` when Handlebars cannot express the template.
  Pass `escape: true` to convert HubL used with HTML autoescaping.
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
  Like `convert/2`, raising the error.
  """
  def convert!(source, opts \\ []) do
    case convert(source, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end
end
