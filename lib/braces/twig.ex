defmodule Braces.Twig do
  @moduledoc """
  Twig templates, the Jinja of PHP's Symfony, Drupal and Craft, rendered as Twig renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Twig.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Twig.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Twig` with `only: :sigils` to compile templates with your code using `~TWIG`.

  ## Paths and fallback expressions

  Use a dotted path to read a nested key, `??` to fall back from a missing
  value, and `~` to concatenate strings.

      iex> source = "{{ 'Hi ' ~ (user.nickname ?? user.name) }}"
      iex> Braces.Twig.render_to_string(source, %{"user" => %{"name" => "Ada"}})
      {:ok, "Hi Ada"}

  ## Fallback values in a loop

  Use `??` to fall back when a value is missing or null, and `loop.last` to put commas between items.

      iex> source = "{% for p in people %}{{ p.name ?? 'someone'|upper }}{% if not loop.last %}, {% endif %}{% endfor %}"
      iex> Braces.Twig.render_to_string(source, %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "ada, SOMEONE"}

  ## Including a template with selected values

  Pass a hash with `with` and use `only` to limit the include to those values.

      iex> source = "{% include 'card.html' with {name: person.name} only %}"
      iex> Braces.Twig.render_to_string(source, %{"person" => %{"name" => "Ada"}},
      ...>   templates: %{"card.html" => "<b>{{ name }}</b>"}
      ...> )
      {:ok, "<b>Ada</b>"}

  ## Extending a layout

  Override a named block from a parent template. Call `parent()` inside the
  override to reuse the parent block's content.

      iex> page = ~s|{% extends "base" %}{% block body %}{{ parent() }} {{ name }}{% endblock %}|
      iex> Braces.Twig.render_to_string(page, %{"name" => "Ada"},
      ...>   templates: %{"base" => "<main>{% block body %}Hi{% endblock %}</main>"}
      ...> )
      {:ok, "<main>Hi Ada</main>"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capitalize`](`Braces.Helpers.capitalize/2`), [`lower`](`Braces.Helpers.lower/2`),
    [`replace`](`Braces.Helpers.replace/3`), [`split`](`Braces.Helpers.split/3`),
    [`striptags`](`Braces.Helpers.striptags/2`), [`title`](`Braces.Helpers.title/2`),
    [`trim`](`Braces.Helpers.trim/2`), [`upper`](`Braces.Helpers.upper/2`),
    [`url_encode`](`Braces.Helpers.urlencode/2`).
  - **Collections** — [`batch`](`Braces.Jinja.Helpers.batch/3`), [`first`](`Braces.Helpers.first/2`),
    [`join`](`Braces.Helpers.join/2`), [`keys`](`Braces.Twig.Helpers.keys/2`),
    [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
    [`map`](`Braces.Jinja.Helpers.map/2`), [`reverse`](`Braces.Helpers.reverse/2`),
    [`slice`](`Braces.Jinja.Helpers.slice/3`), [`sort`](`Braces.Jinja.Helpers.sort/2`).
  - **Numbers and dates** — [`abs`](`Braces.Helpers.abs/2`), [`date`](`Braces.Helpers.date/3`),
    [`format`](`Braces.Jinja.Helpers.format/2`), [`max`](`Braces.Jinja.Helpers.max/2`),
    [`min`](`Braces.Jinja.Helpers.min/2`), [`round`](`Braces.Helpers.round/2`).
  - **Defaults and escaping** — [`default`](`Braces.Helpers.default/3`), [`e`](`Braces.Helpers.e/2`),
    [`escape`](`Braces.Twig.Helpers.twig_escape/3`),
    [`e`](`Braces.Twig.Helpers.twig_escape/3`), [`raw`](`Braces.Helpers.safe/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.Twig.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Twig, only: :sigils

      template = ~TWIG"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Test empty values and use a fallback

  Use `is empty` as a test and `?:` to select a fallback when a value is falsey.

      iex> source = "{% if list is empty %}{{ name ?: 'Guest' }}{% endif %}"
      iex> Braces.Twig.render_to_string(source, %{"list" => [], "name" => ""})
      {:ok, "Guest"}

  ### Use a range with a local variable

  `with` accepts a map of local bindings. A Twig range includes its end.

      iex> source = "{% with {label: 'Page'} %}{% for i in 1..3 %}{{label}} {{i}};{% endfor %}{% endwith %}"
      iex> Braces.Twig.render_to_string(source, %{})
      {:ok, "Page 1;Page 2;Page 3;"}

  ### Call a local macro

  A macro declared in the same file is available through `_self`. Use `apply` to filter its output.

      iex> source = "{% macro label(name) %}Hi {{name}}{% endmacro %}{% apply upper %}{{ _self.label('Ada') }}{% endapply %}"
      iex> Braces.Twig.render_to_string(source, %{})
      {:ok, "HI ADA"}

  ### Import macros from another template

  Load a namespace with `import`, or select and rename a macro with `from … import`.
  Provide each imported file under its literal path in `templates:`.

      iex> source = ~s|{% import "labels.twig" as labels %}{% from "labels.twig" import badge as label %}{{ labels.badge("Tea") }} {{ label("Cake") }}|
      iex> templates = %{"labels.twig" => "{% macro badge(name) %}<b>{{ name }}</b>{% endmacro %}"}
      iex> Braces.Twig.render_to_string(source, %{}, templates: templates)
      {:ok, "<b>Tea</b> <b>Cake</b>"}

  ### Override a block in an embedded template

  Use `embed` to render a named template with local block overrides. Use
  `parent()` to keep the block's default content.

      iex> source = ~s|{% embed "card.twig" %}{% block title %}{{ parent() }}: {{ name }}{% endblock %}{% endembed %}|
      iex> templates = %{"card.twig" => "<h2>{% block title %}Card{% endblock %}</h2>"}
      iex> Braces.Twig.render_to_string(source, %{"name" => "Ada"}, templates: templates)
      {:ok, "<h2>Card: Ada</h2>"}

  Pass specific values with `with`. Add `only` to limit what the embedded
  template can read to those values. An optional embed can use `ignore missing`
  before `with` and `only`.

      iex> source = ~s|{% embed "card.twig" ignore missing with {name: guest} only %}{% endembed %}|
      iex> Braces.Twig.render_to_string(source, %{"guest" => "Ada"},
      ...>   templates: %{"card.twig" => "<h2>{{ name }}</h2>"}
      ...> )
      {:ok, "<h2>Ada</h2>"}
      iex> Braces.Twig.render_to_string(source, %{"guest" => "Ada"})
      {:ok, ""}

  ### Test strings

  Use `starts with` and `ends with` for literal prefixes and suffixes, or
  `matches` for delimited regular expressions.

      iex> source = ~s|{% if code starts with "SKU-" and code matches "/[0-9]+$/" %}valid{% endif %}|
      iex> Braces.Twig.render_to_string(source, %{"code" => "SKU-42"})
      {:ok, "valid"}

  A pattern includes its delimiters and optional modifiers. For example,
  `"/[.]twig$/i"` matches a Twig file extension regardless of case.

      iex> source = ~s|{{ filename ends with ".twig" ? "exact" : (filename matches "/[.]twig$/i" ? "case-insensitive" : "other") }}|
      iex> Braces.Twig.render_to_string(source, %{"filename" => "card.TWIG"})
      {:ok, "case-insensitive"}

  ## Compatibility notes

  Twig follows PHP truthiness, so the string `"0"` is false. HTML output
  is escaped by default.

  `escape` and `e` support `html`, `js`, `css`, `url`, `html_attr`, and
  `html_attr_relaxed`. The optional charset supports UTF-8, ISO-8859-1, and
  US-ASCII. For attribute names escaped explicitly with `html_attr` or
  `html_attr_relaxed`, use `|raw` to avoid a second pass of HTML escaping.
  See `Braces.Twig.Helpers.twig_escape/3`.

  Use `import` or `from … import` for macros from literal paths. `embed`
  supports literal paths, `with` a mapping of values, `only`, and
  `ignore missing`. Supply named templates via `templates:`.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Twig engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, twig: Braces.Twig.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.twig` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Jinja.Language, dialect: :twig, sigil: "TWIG", name: "Twig"
end
