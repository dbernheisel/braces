# Liquid to Handlebars

`Braces.convert/2` converts Liquid to Handlebars, as `Braces.Liquid.convert/2` does:

```elixir
Braces.convert(~s(Hi {{ first_name | default: "there" }}!), from: :liquid, to: :handlebars)
#=> {:ok, ~s(Hi {{{default first_name "there" empty=true}}}!)}
```

Pass `as: :template` to compile the output with the conversion helpers attached:

```elixir
template =
  Braces.convert!("Hi {{ first_name | upcase }}!", from: :liquid, to: :handlebars, as: :template)

Braces.render_to_string(template, %{"first_name" => "Ada"})
#=> {:ok, "Hi ADA!"}
```

When rendering exported Handlebars source, pass
`helpers: Braces.Handlebars.ConversionHelpers`. See the [Conversions guide](conversions.md).

Braces renders Liquid itself, as [LiquidJS](https://liquidjs.com) does, without converting it:
`Braces.Liquid.render/3`, the `~LIQUID` sigil and `Braces.Liquid.Phoenix.Engine`. The tests
check this against LiquidJS 10.31 with its own test suite, in `test/fixtures/liquidjs`; the cases
Braces doesn't render the same yet are listed in `pending.json`.

## Converted

| Liquid | Handlebars |
| --- | --- |
| Text | Text, with `{{` escaped as `\{{`. |
| `{{ x }}`, `{{ x.y \| upcase }}`, `{% echo x %}` | `{{{x}}}` and `{{{upper x.y}}}` by default. With `escape: true`, `{{x}}` and `{{upper x.y}}`. |
| `{% if %}`, `{% elsif %}`, `{% else %}`, `{% unless %}` | `{{#if}}`, `{{else if}}`, `{{else}}`, with Liquid's truth: only `nil` and `false` are false. |
| `{% case %}` / `{% when %}` / `{% else %}` | One `{{#if}}` per `when`, since Liquid renders every `when` that matches, and an `{{#unless}}` for the `else`. |
| `{% for %}` with `limit`, `offset`, `reversed`, ranges, `forloop` and `{% else %}` | `{{#each … as \|item\|}}…{{else}}…{{/each}}`, with `@index`, `@first` and `@last`. |
| `{% assign %}`, `{% capture %}` | Their values, put where they're used. |
| `{% comment %}`, `{% # %}`, `{% doc %}` | Nothing. |
| `{% raw %}` | Its text, escaped. |
| `{%-`, `-%}`, `{{-`, `-}}` | Applied. |
| `{% liquid %}` | Its tags, converted like any others. |
| `{% layout %}`, `{% block %}`, `{% include %}`, `{% render %}` | The templates given as `templates:`, put in place (see [Layouts and includes](layouts.md)). |

## Escaping

Liquid writes values as-is by default. Conversion preserves that behavior
with Handlebars triple braces. Pass `escape: true` when the Liquid source
relies on autoescaping.

```elixir
Braces.convert("Hi {{ name }}", from: :liquid, to: :handlebars)
#=> {:ok, "Hi {{{name}}}"}

Braces.convert("Hi {{ name }}", from: :liquid, to: :handlebars, escape: true)
#=> {:ok, "Hi {{name}}"}
```

An explicit Liquid `escape` filter still escapes its value. With autoescaping
enabled, an unfiltered captured variable keeps its markup and interpolations
inside the capture are escaped.

## Not converted

These are a `Braces.ConversionError` with their line and column, as Handlebars has nothing
like them. `Braces.Liquid` renders them.

- `{% cycle %}`, `{% increment %}`, `{% decrement %}` and `{% tablerow %}`
- `{% break %}` and `{% continue %}`
- a variable whose value depends on which way an `if` or a loop went, read after it
- `{% ifchanged %}` and `{% render … for %}`
