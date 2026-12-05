defmodule Braces.Nunjucks do
  @moduledoc """
  Nunjucks templates, Mozilla's Jinja for JavaScript, rendered as Nunjucks renders them.

      iex> Braces.Nunjucks.render_to_string("{% for p in people %}{{ loop.index }}/{{ loop.length }} {{ p.name|upper }} {% endfor %}", %{"people" => [%{"name" => "ada"}, %{"name" => "bo"}]})
      {:ok, "1/2 ADA 2/2 BO "}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~NUNJUCKS`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.Nunjucks, only: :sigils
      Braces.render(~NUNJUCKS"Hi {{ name }}", data)

  `Braces.Nunjucks.Phoenix.Engine` renders ``.njk`` files in Phoenix. `Braces.convert/2` converts Nunjucks
  to and from the other languages.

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
