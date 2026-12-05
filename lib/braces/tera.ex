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
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Tera` with `only: :sigils` to compile templates with your code using `~TERA`.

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

  `Braces.Tera.Phoenix.Engine` renders `.tera` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

  What `Braces.Jinja` renders, with Tera's differences:

    * Filters take keyword arguments: `default(value="x")`, `replace(from="a", to="b")`,
      `join(sep=", ")`, `split(pat=",")`, `round(precision=2)`, and `truncate(length=20)`,
      which keeps 20 characters and adds `…`.
    * `date(format="%Y-%m-%d")` formats with `strftime`'s format.
    * `{% for key, value in map %}` loops over a map's keys and values.
    * Its tests: `starting_with`, `ending_with`, `containing`, `object`, `iterable`.
    * `default` replaces only a missing value.
    * `{% set %}` sets a variable for the loop it's in, and `{% set_global %}` for the template.
    * `sort(attribute="name")`, telling case apart.
    * `range(end=5)`, with `start=` and `step_by=`, arrays, `[1, x]`, and `{% break %}` and
      `{% continue %}`.

  Values are HTML-escaped, as Tera escapes them in HTML files, except with `| safe`. Macros,
  which Tera imports from other files, and the other tags are a `Braces.ConversionError` with
  the tag's line and column.
  `{% extends %}`, `{% block %}` with `{{ super() }}`, and `{% include %}` render with the
  templates given as `templates:`; see [Layouts and includes](layouts.md).
  """

  use Braces.Jinja.Language, dialect: :tera, sigil: "TERA", name: "Tera"
end
