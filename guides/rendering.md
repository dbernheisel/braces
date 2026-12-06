# Rendering templates

Pass `language:` when rendering source. Braces returns iodata by default. Use
`Braces.render_to_string/3` when the caller needs a binary.

```elixir
Braces.render_to_string("Hi {{ name | upcase }}!", %{"name" => "Ada & Co"}, language: :liquid)
#=> {:ok, "Hi ADA &amp; CO!"}

{:ok, iodata} =
  Braces.to_iodata("Hi {{name}}!", %{"name" => "Ada & Co"}, language: :mustache)

IO.binwrite(iodata)
```

| Function | Returns |
| --- | --- |
| `Braces.render/3` or `Braces.to_iodata/3` | `{:ok, iodata}` or `{:error, exception}` |
| `Braces.render_to_string/3` | `{:ok, binary}` or `{:error, exception}` |
| `Braces.render!/3` | iodata or raises the error |

Pass iodata directly to `IO.binwrite/2` or `File.write/2` to avoid building an
intermediate binary.

## Reusing a template

Compile once when rendering the same source with different data. A
`Braces.Template` carries its language and can be passed directly to the
rendering functions.

```elixir
template =
  Braces.compile!(
    "<ul>{% for item in items %}<li>{{ item.name }}</li>{% else %}<li>None</li>{% endfor %}</ul>",
    language: :jinja
  )

Braces.render_to_string(template, %{"items" => [%{"name" => "Tea & cake"}]})
#=> {:ok, "<ul><li>Tea &amp; cake</li></ul>"}

Braces.render_to_string(template, %{"items" => []})
#=> {:ok, "<ul><li>None</li></ul>"}
```

Compilation can resolve [layouts and includes](layouts.md). Use
`Braces.parse/2` to inspect the shared IR, or use a [sigil](compiled-templates.md)
to catch source errors when your app compiles.

## Data and escaping

Decode JSON into ordinary maps with `Braces.decode_json(payload, objects: :maps)`.
To retain object key order for a Handlebars loop, use `Braces.decode_json(payload)`.
Template syntax,
truthiness, and value formatting follow the selected language. For example,
Liquid treats an empty list as truthy, while a Jinja condition treats it as
falsy.

Braces defaults to HTML escaping. For a Liquid plain-text body, pass
`escape: false` with the source or when compiling it. Handlebars uses
`no_escape: true` as a render option. See the [security guide](security.md)
for HTML contexts and unescaped output.

```elixir
Braces.render_to_string("Welcome, {{ name }}", %{"name" => "Ada & Co"},
  language: :liquid,
  escape: false
)
#=> {:ok, "Welcome, Ada & Co"}
```

## Errors

`Braces.ParseError` reports errors reading or compiling the template.
`Braces.RenderError` reports template execution errors. The error includes a
source location when available. Functions ending in `!` raise the error.

## Handlebars options

- `strict: true` reports missing values as errors.
- `no_escape: true` writes unescaped values.
- `data: %{...}` supplies `@` variables.
- `helpers:` and `partials:` supply [helpers and partials](helpers-and-partials.md).

See [Compatibility notes](Braces.Handlebars.html#module-compatibility-notes) for Handlebars-specific behavior.
