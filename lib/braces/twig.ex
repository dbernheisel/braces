defmodule Braces.Twig do
  @moduledoc """
  Twig templates, the Jinja of PHP's Symfony, Drupal and Craft, rendered as Twig renders them.

      iex> Braces.Twig.render_to_string("{% for p in people %}{{ p.name ?? 'someone'|upper }}{% if not loop.last %}, {% endif %}{% endfor %}", %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "ada, SOMEONE"}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~TWIG`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.Twig, only: :sigils
      Braces.render(~TWIG"Hi {{ name }}", data)

  `Braces.Twig.Phoenix.Engine` renders ``.twig`` files in Phoenix. `Braces.convert/2` converts Twig
  to and from the other languages.

  ## What renders

  What `Braces.Jinja` renders, with Twig's names and rules:

    * `a ?? b`, `{{ html|raw }}`, `{{ q|url_encode }}`, `same as`, and `default`, which replaces
      a missing, `null`, `false`, empty string or empty array value, and not `0`.
    * `{% elseif %}`, and `{% for key, value in map %}`.
    * `loop.length`, `loop.revindex`, `loop.revindex0` and `loop.parent.loop`.
    * Tests: `x is null`, `x is empty`, `x is divisible by(3)`, `x is same as(y)`.
    * `{%~ … ~%}`, which strips the spaces and tabs next to the tag, and not the newlines.
    * Values are true and false as in PHP: `0`, `"0"`, `""` and `[]` are false.
    * `{% set %}` in a loop is set after it, as in Twig.

  Values are HTML-escaped, as Twig escapes them, except with `|raw`. String interpolation
  (`"\#{x}"`), ranges (`1..5`), the ternary `?:`, `starts with`, `matches`, macros,
  `{% include %}`, `{% extends %}` and blocks, and the other tags are a
  `Braces.ConversionError` with the line and column.
  """

  use Braces.Jinja.Language, dialect: :twig, sigil: "TWIG", name: "Twig"
end
