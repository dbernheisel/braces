# Braces

<img src="assets/docs/logo.png" alt="A smile wearing braces" width="160">

Render, compile, format, and convert templates in Elixir.

| Language | Module | Sigil | Converts from | Converts to |
| --- | --- | --- | --- | --- |
| Handlebars | `Braces.Handlebars` | `~HBS` | ✓ | ✓ |
| Mustache | `Braces.Mustache` | `~MUSTACHE` | ✓ | |
| Liquid | `Braces.Liquid` | `~LIQUID` | ✓ | ✓ |
| Jinja | `Braces.Jinja` | `~JINJA` | ✓ | ✓ |
| Django | `Braces.Django` | `~DJANGO` | ✓ | ✓ |
| Nunjucks | `Braces.Nunjucks` | `~NUNJUCKS` | ✓ | ✓ |
| Twig | `Braces.Twig` | `~TWIG` | ✓ | ✓ |
| Tera | `Braces.Tera` | `~TERA` | ✓ | ✓ |
| HubL (HubSpot) | `Braces.HubL` | `~HUBL` | ✓ | ✓ |
| Mailchimp merge tags | `Braces.Mailchimp` | `~MAILCHIMP` | ✓ | |
| Mustachio (Postmark) | `Braces.Mustachio` | `~MUSTACHIO` | ✓ | |

Each language renders as its own engine does. Every language has a Phoenix engine, such as
`Braces.Jinja.Phoenix.Engine`.

## Installation

```elixir
def deps do
  [
    {:braces, "~> 0.1"}
  ]
end
```

Optional dependencies add integrations:

| Dependency | Adds |
| --- | --- |
| `phoenix_template` | A Phoenix engine for each language |
| `phoenix_live_view` | `Braces.HTML`, to render templates in HEEx |
| `phoenix_html` | `Braces.HTML.safe/1` values as safe HTML |

## Render

Pass `language:` when rendering source. Use `Braces.to_iodata/3` for output you
can pass directly to a file or socket, or `Braces.render_to_string/3` for a string.

```elixir
Braces.render_to_string("Hi {{ name|upper }}", %{"name" => "<ada>"}, language: :jinja)
#=> {:ok, "Hi &lt;ADA&gt;"}

Braces.render_to_string("{{ items | map: 'price' | sum }}", %{"items" => [%{"price" => 2}, %{"price" => 3}]},
  language: :liquid
)
#=> {:ok, "5"}
```

Values are HTML-escaped by default. For plain-text Liquid output, pass `escape: false`:

```elixir
Braces.render_to_string("{{ name }}", %{"name" => "<b>"}, language: :liquid, escape: false)
#=> {:ok, "<b>"}
```

Compile once to render with different data. A compiled template carries its language.

```elixir
template =
  Braces.compile!("{% for u in users %}{{ u.name }}{% if not loop.last %}, {% endif %}{% endfor %}",
    language: :twig
  )

Braces.render_to_string(template, %{"users" => [%{"name" => "Ada"}, %{"name" => "Grace"}]})
#=> {:ok, "Ada, Grace"}
```

Use `Braces.parse/2` with `language:` to inspect the template's `Braces.IR`.

Layouts and includes come from `templates:`:

```elixir
Braces.render_to_string(
  ~s({% extends "base" %}{% block body %}Hi {{ name }}{% endblock %}),
  %{"name" => "Ada"},
  language: :jinja,
  templates: %{"base" => "<main>{% block body %}{% endblock %}</main>"}
)
#=> {:ok, "<main>Hi Ada</main>"}
```

## Every language

Each example renders with this data:

```elixir
data = %{"name" => "Ada", "items" => [%{"title" => "Tea", "price" => 3}, %{"title" => "Cake", "price" => 5}]}
```

Handlebars:

```elixir
template = Braces.Handlebars.compile!(~S"Hi {{name}}!{{#each items}} {{@index}}:{{title}}{{#if @last}}.{{else}},{{/if}}{{/each}}")
Braces.Handlebars.render_to_string(template, data)
#=> {:ok, "Hi Ada! 0:Tea, 1:Cake."}
```

Mustache:

```elixir
Braces.Mustache.render_to_string(~S"Hi {{name}}!{{#items}} {{title}} ${{price}}{{/items}}{{^items}} Nothing yet.{{/items}}", data)
#=> {:ok, "Hi Ada! Tea $3 Cake $5"}
```

Liquid:

```elixir
Braces.Liquid.render_to_string(~S"Hi {{ name | upcase }}!{% for item in items %} {{ item.title }}{% unless forloop.last %},{% endunless %}{% endfor %} Total: {{ items | map: 'price' | sum }}", data)
#=> {:ok, "Hi ADA! Tea, Cake Total: 8"}
```

Jinja:

```elixir
Braces.Jinja.render_to_string(~S"Hi {{ name|upper }}!{% for item in items %} {{ loop.index }}. {{ item.title }}{% endfor %} Total: {{ items|sum(attribute='price') }}", data)
#=> {:ok, "Hi ADA! 1. Tea 2. Cake Total: 8"}
```

Django:

```elixir
Braces.Django.render_to_string(~S"Hi {{ name|upper }}!{% for item in items %} {{ forloop.counter }}. {{ item.title }}{% empty %} Nothing yet.{% endfor %}", data)
#=> {:ok, "Hi ADA! 1. Tea 2. Cake"}
```

Nunjucks:

```elixir
Braces.Nunjucks.render_to_string(~S"Hi {{ name | upper }}!{% for item in items %} {{ item.title }}{{ ',' if not loop.last }}{% endfor %}", data)
#=> {:ok, "Hi ADA! Tea, Cake"}
```

Twig:

```elixir
Braces.Twig.render_to_string(~S"Hi {{ name|upper }}!{% for item in items %} {{ item.title }}{% if not loop.last %},{% endif %}{% endfor %} {{ (nickname ?? name) ~ ' bought ' ~ items|length }}", data)
#=> {:ok, "Hi ADA! Tea, Cake Ada bought 2"}
```

Tera:

```elixir
Braces.Tera.render_to_string(~S"Hi {{ name | upper }}!{% for item in items %} {{ item.title }}{% if not loop.last %},{% endif %}{% endfor %} Total: {{ items | map(attribute='price') | join(sep='+') }}", data)
#=> {:ok, "Hi ADA! Tea, Cake Total: 3+5"}
```

HubL:

```elixir
Braces.HubL.render_to_string(~S"Hi {{ name|upper }}!{% for item in items %} {{ item.title }}{% unless loop.last %},{% endunless %}{% endfor %}", data)
#=> {:ok, "Hi ADA! Tea, Cake"}
```

Mustachio (Postmark):

```elixir
Braces.Mustachio.render_to_string(~S"Hi {{name}}!{{#each items}} {{title}}{{/each}}{{#vip}} Welcome back.{{/vip}}{{^vip}} Welcome.{{/vip}}", data)
#=> {:ok, "Hi Ada! Tea Cake Welcome."}
```

Mailchimp merge tags, whose names are upper case:

```elixir
Braces.Mailchimp.render_to_string(~S"Hi *|NAME|*! *|IF:COUNT > 1|*You have *|COUNT|* items.*|ELSE:|*You have one item.*|END:IF|*", %{"NAME" => "Ada", "COUNT" => 2})
#=> {:ok, "Hi Ada! You have 2 items."}
```

## Convert

`Braces.convert/2` returns target-language source by default.

```elixir
Braces.convert("{% for p in people %}{{ p.name | upcase }}{% endfor %}", from: :liquid, to: :jinja)
#=> {:ok, "{% for p in people %}{{ p.name|upper }}{% endfor %}"}

Braces.convert("{% for item in items %}{{ loop.index }}. {{ item.name|title }}{% endfor %}", from: :jinja, to: :handlebars)
#=> {:ok, "{{#each this.items as |item|}}{{add @index 1}}. {{title item.name}}{{/each}}"}

Braces.convert("Hi *|FNAME|*! *|IF:ORDERS > 1|*Welcome back.*|END:IF|*", from: :mailchimp, to: :liquid)
#=> {:ok, ~s(Hi {{ FNAME | escape }}! {% if ORDERS > 1 %}Welcome back.{% endif %})}
```

What the target can't express is an error, with the line and column:

```elixir
Braces.convert("{% for x in xs %}{% cycle 'a', 'b' %}{% endfor %}", from: :liquid, to: :jinja)
#=> {:error, %Braces.ConversionError{message: "Jinja has no cycle outside a loop's loop.cycle on line 1, column 17"}}
```

Use `as: :template` to convert and compile in one step. Compiled Handlebars conversions
carry their conversion helpers.

```elixir
template =
  Braces.convert!("Hi {{ name | upcase }}!", from: :liquid, to: :handlebars, as: :template)

Braces.render_to_string(template, %{"name" => "Ada"})
#=> {:ok, "Hi ADA!"}
```

If you render exported Handlebars source later, pass
`helpers: Braces.Handlebars.ConversionHelpers`.

## Compile into your app

With a sigil, a broken template fails the build at its line:

```elixir
defmodule MyApp.Greetings do
  import Braces.Twig, only: :sigils

  def hello(data), do: Braces.render!(~TWIG"Hi {{ name ?? 'friend' }}!", data)
end
```

As Phoenix templates:

```elixir
config :phoenix_template, :template_engines,
  jinja: Braces.Jinja.Phoenix.Engine,
  liquid: Braces.Liquid.Phoenix.Engine
```

Handlebars templates as functions, with helpers and partials:

```elixir
defmodule MyApp.Emails do
  use Braces.Handlebars,
    helpers: MyApp.EmailHelpers,
    # lib/my_app/emails/partials/footer.hbs is {{> footer}}
    partials: "emails/partials/*.hbs"

  # lib/my_app/emails/welcome.hbs is welcome(data) and welcome(data, opts)
  embed_templates "emails/*.hbs"
end
```

## Inspect templates

List the data a template reads, in any language:

```elixir
template = Braces.Liquid.compile!("Hi {{ user.first_name }}! {% for o in orders %}{{ o.id }}{% endfor %}")

Braces.variables(template)
#=> ["orders[].id", "user.first_name"]
```

Find where a template writes values without escaping, for templates your users write:

```elixir
Braces.unescaped_outputs(Braces.Jinja.compile!("{{ name }} {{ bio|safe }}"))
#=> [%{kind: :unescaped, name: "bio", description: "\"bio\" is written without escaping", line: 1, column: 11}]
```

## Render in HEEx

`Braces.HTML` renders a template in any language in HEEx, such as a stored email in a
LiveView:

```heex
<Braces.HTML.render template={@email.body} language={:liquid} data={@recipient} />
```

## Format templates

Add `plugins: [Braces.Formatter]` to `.formatter.exs` and include your template
extensions in `:inputs`. The plugin handles files and sigils for all eleven
languages. See [Formatting](guides/compiled-templates.md#formatting).

## Guides

- [Livebook playground](guides/playground.livemd), [Rendering templates](guides/rendering.md), and [Parsing templates](guides/parser.md)
- [Compiled templates and formatting](guides/compiled-templates.md)
- [Helpers, filters, and partials](guides/helpers-and-partials.md) and [Layouts and includes](guides/layouts.md)
- [Conversions](guides/conversions.md) and [Templates from email providers](guides/email-providers.md)
- [Phoenix](guides/phoenix.md) and [Swoosh](guides/swoosh.md)
- [Security](guides/security.md)
- [Language compatibility](guides/compatibility.md)
- [Liquid to Handlebars](guides/liquid-to-handlebars.md) and [Handlebars to Liquid](guides/handlebars-to-liquid.md)
