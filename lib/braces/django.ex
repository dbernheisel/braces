defmodule Braces.Django do
  @moduledoc """
  Django templates, rendered as Django renders them.

      iex> Braces.Django.render_to_string("{% for p in people %}{{ forloop.counter }}. {{ p.name|default:'?'|title }} {% empty %}none{% endfor %}", %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "1. Ada 2. ? "}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~DJANGO`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.Django, only: :sigils
      Braces.render(~DJANGO"Hi {{ name }}", data)

  `Braces.Django.Phoenix.Engine` renders ``.django`` files in Phoenix. `Braces.convert/2` converts Django
  to and from the other languages.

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
