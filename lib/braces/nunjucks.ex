defmodule Braces.Nunjucks do
  @moduledoc """
  Nunjucks templates, Mozilla's Jinja for JavaScript, rendered as Nunjucks renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Nunjucks.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Nunjucks.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Nunjucks` with `only: :sigils` to compile templates with your code using `~NUNJUCKS`.

  ## Variables and conditional expressions

  Assign a template variable with `set`. The inline `if … else` expression
  selects a value inside an output tag.

      iex> source = "{% set label = \\"Member\\" if active else \\"Guest\\" %}{{ label }}"
      iex> Braces.Nunjucks.render_to_string(source, %{"active" => true})
      {:ok, "Member"}

  ## Filters and loops

  Use `loop.index` and `loop.length` to show an item's position and the total.

      iex> source = "{% for p in people %}{{ loop.index }}/{{ loop.length }} {{ p.name|upper }} {% endfor %}"
      iex> Braces.Nunjucks.render_to_string(source, %{"people" => [%{"name" => "ada"}, %{"name" => "bo"}]})
      {:ok, "1/2 ADA 2/2 BO "}

  ## Extending a layout

  Define a named block in a base template, then override it in a child template. `super()` renders the base block.

      iex> source = ~s|{% extends "base.njk" %}{% block body %}{{ super() }} {{ name }}{% endblock %}|
      iex> Braces.Nunjucks.render_to_string(source, %{"name" => "Ada"},
      ...>   templates: %{"base.njk" => "<main>{% block body %}Hi{% endblock %}</main>"}
      ...> )
      {:ok, "<main>Hi Ada</main>"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capitalize`](`Braces.Helpers.capitalize/2`), [`center`](`Braces.Jinja.Helpers.center/2`),
    [`indent`](`Braces.Jinja.Helpers.indent/2`), [`lower`](`Braces.Helpers.lower/2`),
    [`replace`](`Braces.Helpers.replace/3`), [`string`](`Braces.Jinja.Helpers.string/2`),
    [`striptags`](`Braces.Helpers.striptags/2`), [`title`](`Braces.Helpers.title/2`),
    [`trim`](`Braces.Helpers.trim/2`), [`truncate`](`Braces.Helpers.truncate/2`),
    [`upper`](`Braces.Helpers.upper/2`), [`urlencode`](`Braces.Helpers.urlencode/2`),
    [`urlize`](`Braces.Jinja.Helpers.urlize/2`), [`wordcount`](`Braces.Jinja.Helpers.wordcount/2`).
  - **Collections** — [`batch`](`Braces.Jinja.Helpers.batch/3`),
    [`dictsort`](`Braces.Jinja.Helpers.dictsort/2`), [`first`](`Braces.Helpers.first/2`),
    [`groupby`](`Braces.Jinja.Helpers.groupby/3`), [`join`](`Braces.Helpers.join/2`),
    [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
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
  - **Defaults and escaping** — [`d`](`Braces.Helpers.default/3`), [`default`](`Braces.Helpers.default/3`),
    [`e`](`Braces.Helpers.e/2`), [`escape`](`Braces.Helpers.escape/2`),
    [`forceescape`](`Braces.Helpers.force_escape/2`), [`safe`](`Braces.Helpers.safe/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.Nunjucks.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Nunjucks, only: :sigils

      template = ~NUNJUCKS"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Use strict comparisons

  Use `===` to compare values without coercing their types. An `elseif` branch supplies another condition.

      iex> source = "{% if x === 1 %}number{% elseif x === '1' %}text{% else %}other{% endif %}"
      iex> Braces.Nunjucks.render_to_string(source, %{"x" => "1"})
      {:ok, "text"}

  ### Iterate over an object's values and keep a count

  A Nunjucks assignment made inside the loop remains visible afterward.

      iex> source = "{% set count = 0 %}{% for key, value in people %}{% set count = count + 1 %}{{key}}={{value}};{% endfor %}{{count}}"
      iex> Braces.Nunjucks.render_to_string(source, %{"people" => %{"name" => "Ada"}})
      {:ok, "name=Ada;1"}

  ### Apply a filter to a block

  A filter block transforms everything its body renders.

      iex> source = "{% filter upper %}Hi {{ name }}{% endfilter %}"
      iex> Braces.Nunjucks.render_to_string(source, %{"name" => "Ada"})
      {:ok, "HI ADA"}

  ### Import macros from a named template

      iex> source = ~s|{% import "labels.njk" as labels %}{{ labels.badge("Tea") }}|
      iex> templates = %{"labels.njk" => "{% macro badge(name) %}[{{ name }}]{% endmacro %}"}
      iex> Braces.Nunjucks.render_to_string(source, %{}, templates: templates)
      {:ok, "[Tea]"}

  ## Compatibility notes

  Nunjucks uses JavaScript truthiness, including for empty arrays and objects.
  HTML output is escaped by default. Use `import` or `from … import` with a literal
  template name to load macros via `templates:`. Imports support macros.
  Nunjucks has no built-in `break` or `continue` tags.

  `forceescape` applies another escaping pass to values already marked safe.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Nunjucks engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, njk: Braces.Nunjucks.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.njk` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Jinja.Language, dialect: :nunjucks, sigil: "NUNJUCKS", name: "Nunjucks"
end
