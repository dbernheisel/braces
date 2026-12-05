defmodule Braces.Tera do
  @moduledoc """
  Tera templates, the Jinja of Rust, rendered as Tera renders them.

      iex> Braces.Tera.render_to_string(~s|{{ name \\| default(value="friend") \\| title }}, {{ day \\| date(format="%d %B") }}|, %{"day" => ~D[2026-12-04]})
      {:ok, "Friend, 04 December"}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~TERA`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.Tera, only: :sigils
      Braces.render(~TERA"Hi {{ name }}", data)

  `Braces.Tera.Phoenix.Engine` renders ``.tera`` files in Phoenix. `Braces.convert/2` converts Tera
  to and from the other languages.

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
