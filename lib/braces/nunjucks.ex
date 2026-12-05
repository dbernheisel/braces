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
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Nunjucks` with `only: :sigils` to compile templates with your code using `~NUNJUCKS`.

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

  `Braces.Nunjucks.Phoenix.Engine` renders `.njk` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

  What `Braces.Jinja` renders, with Nunjucks' differences:

    * `{% elseif %}` is `{% elif %}`, and `===` and `!==` compare.
    * `{% for key, value in object %}` loops over an object's keys and values.
    * Values are true and false as in JavaScript: `[]` and `{}` are true.
    * `default` replaces only a missing value, unless its second argument is true.
    * `{% set %}` in a loop is set after it, as in Nunjucks.
    * Macros and `{% call %}`, inline ifs, lists, objects, `range`, keys of any value, and
      `sort(reverse, caseSensitive, attribute)`, as in `Braces.Jinja`, and
      `{% filter upper %}…{% endfilter %}`.

  Values are HTML-escaped, as Nunjucks escapes them with `autoescape`, except with `|safe`.
  `{% extends %}`, `{% block %}` with `{{ super() }}`, and `{% include %}` render with the
  templates given as `templates:` (see [Layouts and includes](layouts.md)). `{% import %}`,
  `{% break %}` and the other tags are a `Braces.ConversionError` with the tag's line and
  column.
  """

  use Braces.Jinja.Language, dialect: :nunjucks, sigil: "NUNJUCKS", name: "Nunjucks"
end
