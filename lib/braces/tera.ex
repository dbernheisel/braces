defmodule Braces.Tera do
  @moduledoc """
  Tera templates, the Jinja of Rust, rendered as Tera renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Tera.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Tera.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Tera` with `only: :sigils` to compile templates with your code using `~TERA`.

  ## Paths and conditional blocks

  Use `{{ ... }}` to interpolate a value and `{% ... %}` for block tags.
  An `if` block can compare a nested value and supply an `else` branch.

      iex> source = "{% if order.total > 0 %}Total: {{ order.total }}{% else %}Free{% endif %}"
      iex> Braces.Tera.render_to_string(source, %{"order" => %{"total" => 12}})
      {:ok, "Total: 12"}

  ## Filters with named arguments

  Supply the fallback as `value=` and give the date filter a `strftime` format.

      iex> Braces.Tera.render_to_string(~s|{{ name \\| default(value="friend") \\| title }}, {{ day \\| date(format="%d %B") }}|, %{"day" => ~D[2026-12-04]})
      {:ok, "Friend, 04 December"}

  ## Sorting inside a layout

  Choose a base layout with `extends`, then sort the data by a field as you fill a block.

      iex> source = ~s|{% extends "base.tera" %}{% block body %}| <>
      ...>   ~s|{% for p in people \\| sort(attribute="name") %}<b>{{ p.name }}</b>{% endfor %}| <>
      ...>   "{% endblock %}"
      iex> data = %{"people" => [%{"name" => "Bo"}, %{"name" => "Ada"}]}
      iex> Braces.Tera.render_to_string(source, data,
      ...>   templates: %{"base.tera" => "<main>{% block body %}{% endblock %}</main>"}
      ...> )
      {:ok, "<main><b>Ada</b><b>Bo</b></main>"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capitalize`](`Braces.Helpers.capitalize/2`), [`lower`](`Braces.Helpers.lower/2`),
    [`replace`](`Braces.Helpers.replace/3`), [`split`](`Braces.Helpers.split/3`),
    [`striptags`](`Braces.Helpers.striptags/2`), [`title`](`Braces.Helpers.title/2`),
    [`trim`](`Braces.Helpers.trim/2`), [`truncate`](`Braces.Helpers.truncate_after/3`),
    [`upper`](`Braces.Helpers.upper/2`), [`urlencode`](`Braces.Helpers.urlencode/2`),
    [`wordcount`](`Braces.Jinja.Helpers.wordcount/2`).
  - **Collections** — [`first`](`Braces.Helpers.first/2`), [`groupby`](`Braces.Jinja.Helpers.groupby/3`),
    [`join`](`Braces.Helpers.join/2`), [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
    [`map`](`Braces.Jinja.Helpers.map/2`), [`reverse`](`Braces.Helpers.reverse/2`),
    [`slice`](`Braces.Jinja.Helpers.slice/3`), [`sort`](`Braces.Jinja.Helpers.sort/2`),
    [`unique`](`Braces.Jinja.Helpers.unique/2`).
  - **Numbers and dates** — [`abs`](`Braces.Helpers.abs/2`), [`date`](`Braces.Helpers.strftime/3`),
    [`float`](`Braces.Jinja.Helpers.float/2`), [`int`](`Braces.Jinja.Helpers.int/2`),
    [`max`](`Braces.Jinja.Helpers.max/2`), [`min`](`Braces.Jinja.Helpers.min/2`),
    [`round`](`Braces.Helpers.round/2`), [`sum`](`Braces.Jinja.Helpers.sum/2`).
  - **Defaults and escaping** — [`default`](`Braces.Helpers.default/3`), [`escape`](`Braces.Helpers.escape/2`),
    [`safe`](`Braces.Helpers.safe/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.Tera.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Tera, only: :sigils

      template = ~TERA"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Test a value and format a date

  Use the `starting_with` test in a condition. Tera's date filter takes a named `format` argument.

      iex> source = "{% if name is starting_with('A') %}{{ day|date(format='%Y-%m-%d') }}{% endif %}"
      iex> Braces.Tera.render_to_string(source, %{"name" => "Ada", "day" => ~D[2026-12-05]})
      {:ok, "2026-12-05"}

  ### Update a value outside a loop

  `set_global` keeps the assigned value after the loop. The `range` function accepts named bounds and a step.

      iex> source = "{% set total = 0 %}{% for n in range(start=1, end=6, step_by=2) %}{% set_global total = total + n %}{% endfor %}{{total}}"
      iex> Braces.Tera.render_to_string(source, %{})
      {:ok, "9"}

  ## Compatibility notes

  Tera values are HTML-escaped by default. Imported macros are parse errors.
  Layouts and includes use the sources provided in `templates:`.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Tera engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, tera: Braces.Tera.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.tera` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Jinja.Language, dialect: :tera, sigil: "TERA", name: "Tera"
end
