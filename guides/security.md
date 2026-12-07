# Security

Standalone Liquid and HubL write values as-is by default. Enable autoescaping
with `escape: true` or escape individual values with `| escape`. Phoenix
autoescapes `.html.liquid` and `.html.hubl` files. Treat template authors and
the data supplied to their templates as separate sources of trust. A template
author can write literal HTML and choose language features that bypass
escaping.

## Escaped output

For ordinary variables, Braces applies the selected language's escaping
rules. For example, Jinja escapes angle brackets in HTML text.

```elixir
Braces.render_to_string("<p>{{ name }}</p>", %{"name" => "<Ada>"}, language: :jinja)
#=> {:ok, "<p>&lt;Ada&gt;</p>"}
```

## What escaping doesn't protect

Escaping makes a value safe in HTML text and in a quoted attribute. It doesn't make it safe
elsewhere:

| Template | Value | Result |
| --- | --- | --- |
| `<a href="{{url}}">` | `javascript:alert(1)` | A link that runs JavaScript. Check URL schemes in a helper. |
| `<script>var a = "{{x}}", b = "{{y}}"</script>` | `\` and `;alert(1);//` | The `\` escapes the closing quote, and `y` runs. Keep values out of `<script>`: pass them in a `data-` attribute. |
| `<div style="color: {{c}}">` | `red; background: url(//evil)` | Injected CSS. Keep values out of `style`. |
| `<a href={{u}}>` | `x autofocus onfocus` | Added attributes. `=` is escaped, so they get no values, but always quote attributes. |

Serve your pages as UTF-8, which Phoenix does.

## What's written without escaping

Jinja's `|safe` and Liquid's `| raw` write values without HTML escaping.
Handlebars and Mustache support triple braces. A plain-text render can also
disable escaping through the language's options.

Handlebars also writes these values as they are:

- `{{{value}}}` and `{{&value}}`.
- A block helper's result: `{{#lookup . "bio"}}{{/lookup}}` writes `bio` as it is, and so does
  the raw block `{{{{lookup . "bio"}}}}{{{{/lookup}}}}`. `#if`, `#unless`, `#each` and `#with`
  only render their blocks, whose values are escaped.
- Your helpers' `Braces.HTML.safe/1` results, and what your block helpers return. A helper that
  builds HTML escapes what it puts in it with `Braces.Handlebars.escape/1`.
- Rendering with `no_escape: true`, for text that isn't HTML. `Braces.HTML.render!/3`
  marks its result as safe HTML even then.
- Phoenix `.hbs` templates in formats that aren't HTML, such as `.text.hbs`, `.xml.hbs` or
  `.svg.hbs`, as Phoenix writes `.eex` templates in those formats. Don't put data you don't
  trust in an `.svg.hbs`.

## Templates people write

When people other than your developers write templates, such as email templates in your app,
there are two risks:

1. **The author writes HTML.** A template's text is HTML, so its author can write a
   `<script>`. Render templates from authors you don't trust with your page in a sandbox, such
   as `<iframe sandbox srcdoc="…">`, or sanitize the HTML they render.
2. **The author writes someone else's data as it is.** A trusted author, such as your marketing
   team, writes `{{{first_name}}}` in a template sent to thousands of people, and one of them
   signs up with a name that is a `<script>`. Find these when the template is saved with
   `Braces.unescaped_outputs/2`. For example, inspect a stored Jinja template for raw output:

```elixir
template = Braces.compile!("Hi {{ name }}! {{ bio|safe }}", language: :jinja)

Enum.map(Braces.unescaped_outputs(template), & &1.name)
#=> ["bio"]
```

For Handlebars, pass the helpers you render with so the analysis can flag
unescaped block-helper calls. Pass `no_escape: true` to the analysis when
rendering in that mode. An empty result describes the template syntax that
the analysis recognized. Literal markup, runtime helper results, and values
already marked safe can still end up in the HTML. See
[Validating on save](phoenix.md#validating-on-save).

## Passing trusted HTML between Braces and Phoenix

All languages accept fragments created with `Braces.HTML.safe/1` or supplied
as Phoenix `{:safe, iodata}` tuples. Use a trust marker for markup your
application produced or has sanitized. Escape untrusted text in the
appropriate context before composing it into a trusted fragment.

`Braces.HTML.render!/3` and the `Braces.HTML.render/1` component pass the
whole result to Phoenix as trusted HTML. That includes the template's literal
markup, raw values, and values rendered with autoescaping disabled.

Mustache can invoke application-provided functions in its data. Supply
callbacks deliberately or pass `lambdas: false` when rendering stored
Mustache templates. The template can still be slow when it iterates over
large or deeply nested data.

## Errors contain data

A `Braces.RenderError`'s message can contain the data's values, as in
`Cannot use 'in' operator to search for 'x' in <img src=x>`. HEEx escapes it in
`{error.message}`. Don't write it into HTML with `raw/1`.

## Conversions

A conversion keeps which values are escaped: a value escaped in the source is escaped in the
converted template, and one written as it is, such as `{{{value}}}`, `|safe` or `|raw`, is
written as it is. Liquid and Jinja engines that don't autoescape get explicit filters:
`| escape` in Liquid and HubL. Their source is read with autoescaping off unless
`escape: true` is supplied. The Jinja family defaults to autoescaping. Pass
`escape: false` to read its templates as an engine without autoescaping does. Explicit forced escaping remains a distinct operation.
Conversion returns an error when the target cannot preserve it (see [Conversions](conversions.md) and
[Liquid to Handlebars](liquid-to-handlebars.md#escaping)).
