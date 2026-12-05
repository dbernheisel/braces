# Braces

<img src="assets/docs/logo.png" alt="A smile wearing braces" width="160">

Templates written in braces, `{{ }}`, in Elixir: render them, compile them into your app, and
convert them from one language to another.

| Language | Module | Sigil | Phoenix engine | Converts from | Converts to |
| --- | --- | --- | --- | --- | --- |
| Handlebars | `Braces.Handlebars` | `~HBS` | `Braces.Handlebars.Phoenix.Engine` | ✓ | ✓ |
| Mustache | `Braces.Mustache` | `~MUSTACHE` | `Braces.Mustache.Phoenix.Engine` | | |
| Liquid | `Braces.Liquid` | `~LIQUID` | `Braces.Liquid.Phoenix.Engine` | ✓ | ✓ |
| Jinja | `Braces.Jinja` | `~JINJA` | `Braces.Jinja.Phoenix.Engine` | ✓ | ✓ |
| Django | `Braces.Django` | `~DJANGO` | `Braces.Django.Phoenix.Engine` | ✓ | ✓ |
| Nunjucks | `Braces.Nunjucks` | `~NUNJUCKS` | `Braces.Nunjucks.Phoenix.Engine` | ✓ | ✓ |
| Twig | `Braces.Twig` | `~TWIG` | `Braces.Twig.Phoenix.Engine` | ✓ | ✓ |
| Tera | `Braces.Tera` | `~TERA` | `Braces.Tera.Phoenix.Engine` | ✓ | ✓ |
| HubL (HubSpot) | `Braces.HubL` | `~HUBL` | `Braces.HubL.Phoenix.Engine` | ✓ | ✓ |
| Mailchimp merge tags | `Braces.Mailchimp` | `~MAILCHIMP` | `Braces.Mailchimp.Phoenix.Engine` | ✓ | |
| Mustachio (Postmark) | `Braces.Mustachio` | `~MUSTACHIO` | `Braces.Mustachio.Phoenix.Engine` | ✓ | |

Every language renders as its own engine does, with the same data. `Braces.SendGrid` adds
SendGrid's Handlebars helpers.

- **Convert between languages** with `Braces.convert/2`:
  `Braces.convert(source, from: :twig, to: :liquid)`. No language sits in the middle: each one
  reads templates into a neutral form, `Braces.IR`, and writes it in its own syntax. The
  converted template renders what the source renders, with the same data. Where the target
  has no syntax for something, it's written another way, and where it can't be said at all,
  the conversion is an error with the line and column.
- **Render templates you have at runtime**, such as ones your users write, without
  generating code or creating atoms: each language's `render/3`, or `compile/2` and
  `Braces.render/3`.
- **Compile templates into your app** with each language's sigil, such as `~JINJA`, or as
  Phoenix templates with its engine. A mistake fails the build at its line.
- **Move email templates into your app** from Mailchimp, Postmark, SendGrid, HubSpot and
  Klaviyo, whose templates are Django's, and render or convert them.
- **Handlebars tooling**: list the data a template reads (`Braces.Handlebars.variables/2`),
  find where it writes values without escaping (`Braces.Handlebars.unescaped_outputs/2`),
  render it as safe HTML in HEEx and LiveView, and format `.hbs` files with `mix format`.

## Installation

```elixir
def deps do
  [
    {:braces, "~> 0.1"}
  ]
end
```

The integrations are defined when their optional dependencies are installed:

| Dependency | Gives |
| --- | --- |
| `phoenix_template` | Phoenix engines for each language |
| `phoenix_live_view` | `Braces.Handlebars.HTML`, to render Handlebars in HEEx |
| `phoenix_html` | `Braces.Handlebars.safe/1` values as safe HTML |

## Quick start

Convert a template:

```elixir
Braces.convert("{% for p in people %}{{ p.name | upcase }}{% endfor %}", from: :liquid, to: :jinja)
#=> {:ok, "{% for p in people %}{{ p.name|upper }}{% endfor %}"}

Braces.convert("Hi *|FNAME|*! *|IF:ORDERS > 1|*Welcome back.*|END:IF|*", from: :mailchimp, to: :liquid)
#=> {:ok, ~s(Hi {{ FNAME | escape }}! {% if ORDERS > "1" %}Welcome back.{% endif %})}

Braces.convert("{% set greeting = 'Hi' %}{{ greeting }} {{ name }}", from: :jinja, to: :handlebars)
#=> {:ok, "Hi {{name}}"}
```

Render one, in any language:

```elixir
Braces.Jinja.render_to_string("Hi {{ name|upper }}", %{"name" => "<ada>"})
#=> {:ok, "Hi &lt;ADA&gt;"}

template = Braces.Liquid.compile!("Hi {{ name | upcase }}")
Braces.render_to_string(template, %{"name" => "<ada>"})
#=> {:ok, "Hi &lt;ADA&gt;"}
```

Compile one with your code, with its language's sigil:

```elixir
defmodule MyApp.Greetings do
  import Braces.Twig, only: :sigils

  def hello(data), do: Braces.render!(~TWIG"Hi {{ name ?? 'friend' }}!", data)
end
```

Render templates as Phoenix templates by registering their engines:

```elixir
config :phoenix_template, :template_engines,
  jinja: Braces.Jinja.Phoenix.Engine,
  liquid: Braces.Liquid.Phoenix.Engine
```

Compile Handlebars templates into your module, with helpers and partials:

```elixir
defmodule MyApp.Emails do
  use Braces.Handlebars,
    helpers: MyApp.EmailHelpers,
    # lib/my_app/emails/partials/footer.hbs is {{> footer}}
    partials: "emails/partials/*.hbs"

  # lib/my_app/emails/welcome.hbs is welcome(data) and welcome(data, opts)
  embed_templates "emails/*.hbs"
end

MyApp.Emails.welcome(%{first_name: "Ana"})
#=> iodata
```

## Guides

Converting:

- [Conversions](guides/conversions.md): `Braces.convert/2` between any two languages, what's
  written another way, what can't be converted, and the known differences.
- [Email providers](guides/email-providers.md): templates from Mailchimp, Postmark, SendGrid,
  HubSpot and Klaviyo.
- [Liquid to Handlebars](guides/liquid-to-handlebars.md) and
  [Handlebars to Liquid](guides/handlebars-to-liquid.md): Liquid written as Handlebars, and
  Handlebars written as Liquid.

Integrations:

- [Phoenix](guides/phoenix.md): templates in each language, LiveView previews and
  user-written templates.
- [Swoosh](guides/swoosh.md): HTML and text email bodies, layouts, and templates from your
  database.

Handlebars:

- [Rendering templates](guides/rendering.md): data, escaping, options and errors.
- [Helpers and partials](guides/helpers-and-partials.md): your own helpers and partials at
  runtime.
- [Compiled templates](guides/compiled-templates.md): `~HBS`, `embed_templates` and
  compile-time errors.
- [Parser and AST](guides/parser.md): `parse/2`, `to_string/1` and parse errors.
- [Compatibility with Handlebars.js](guides/compatibility.md): where it differs, and how it's
  tested.

Security:

- [Security](guides/security.md): what escaping protects, and templates written by people you
  don't trust.

## Development

The Handlebars parser is written with [NimbleParsec](https://hex.pm/packages/nimble_parsec), in
`lib/braces/handlebars/combinators.ex.exs`. The `.ex` file beside it is generated, so the library
doesn't need NimbleParsec at runtime. After changing the grammar, regenerate it:

```sh
mix compile.nimble
```

The tests compare Braces with Handlebars.js, LiquidJS and Python's Jinja2, so they need
Node.js and the packages pinned in `test/js/package.json`, and Python with
`test/python/requirements.txt`:

```sh
npm ci --prefix test/js
uv venv test/python/.venv
uv pip install --python test/python/.venv -r test/python/requirements.txt
```

`mix precommit` compiles with warnings as errors, checks for unused dependencies and
formatting, and runs the tests.

The upstream fixtures are rebuilt from checkouts of the upstream projects:

```sh
node test/js/extract_handlebars_corpus.js <handlebars.js checkout> test/fixtures/handlebars_js_corpus.json
scripts/extract_liquidjs_corpus.sh <liquidjs checkout>
scripts/extract_jinja_corpus.sh <jinja checkout>
```
