defmodule Braces.Django do
  @moduledoc """
  Django templates, rendered as Django renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Django.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Django.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Django` with `only: :sigils` to compile templates with your code using `~DJANGO`.

  ## Filters and loops

  Django puts filter arguments after a colon. Use `forloop.counter` for numbering and `{% empty %}` for the fallback branch.

      iex> source = "{% for p in people %}{{ forloop.counter }}. {{ p.name|default:'?'|title }} {% empty %}none{% endfor %}"
      iex> Braces.Django.render_to_string(source, %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "1. Ada 2. ? "}

  ## Including a template with its own context

  Use `with` to pass values to an include and `only` to limit the context it receives.

      iex> source = ~s({% include "card.html" with name=person.name only %})
      iex> Braces.Django.render_to_string(source, %{"person" => %{"name" => "Ada"}},
      ...>   templates: %{"card.html" => "<b>{{ name }}</b>"}
      ...> )
      {:ok, "<b>Ada</b>"}

  `Braces.Django.Phoenix.Engine` renders `.django` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

  What `Braces.Jinja` renders, with Django's names and rules:

    * `{{ items.0.name }}`, and filters with `:` arguments: `{{ total|floatformat:2 }}`,
      `{{ date|date:'F j, Y' }}`, `{{ x|default:'none' }}`, `{{ x|default_if_none:'none' }}`.
    * `{% for %}` with `{% empty %}`, and `{% for key, value in map.items %}`;
      `forloop.counter`, `counter0`, `revcounter`, `revcounter0`, `first`, `last` and
      `parentloop`.
    * `{% comment %}` and `{% verbatim %}`.
    * `dictsort:"key"` and `dictsortreversed:"key"`.
    * `{% with a=1 b=x %}` and `{% with x as a %}`, and `{% autoescape on %}` and
      `{% autoescape off %}`.

  Values are written as Python writes them, `True` and `['a', 1]`, and HTML-escaped, as Django escapes them, except with `|safe`. `default` replaces any
  value that's false, as in Django.

  `{% extends %}`, `{% block %}` with `{{ block.super }}`, and
  `{% include "card.html" with name=value only %}` render with the templates given as
  `templates:` (see [Layouts and includes](layouts.md)). `{% cycle %}`,
  `{% load %}` and the other tags are a `Braces.ConversionError` with the tag's line and
  column. Klaviyo's templates are Django's:
  render them with this module. Klaviyo's own tags, such as `{% unsubscribe %}`, `{% web_view %}`
  and `{% current_year %}`, are a `Braces.ConversionError` too; its filters, such as
  `lookup` and `format_date_string`, are in `Braces.Filters`.
  """

  use Braces.Jinja.Language, dialect: :django, sigil: "DJANGO", name: "Django"
end
