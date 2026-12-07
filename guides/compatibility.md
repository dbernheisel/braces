# Language compatibility

Braces renders all 11 languages and can read and write each one through
`Braces.convert/2`. The supported syntax and conversion coverage vary by
language. The LiquidJS and Jinja reference corpora currently have zero
pending cases. Those fixtures cover selected upstream behavior.

## Rendering differences

| Language | Compatibility notes |
| --- | --- |
| [Handlebars](Braces.Handlebars.html#module-compatibility-notes) | Inline partials are the only supported decorator. Functions in data are treated as values, and missing helper arguments are passed as `nil`. Map iteration order and context equality follow Elixir rules. Adjacent raw numeric outputs are joined as text. |
| [Mustache](Braces.Mustache.html#module-compatibility-notes) | Braces runs the optional lambda, dynamic partial name, and inheritance spec fixtures. Lambdas are Elixir functions. Braces leaves `/` unchanged in escaped output, while mustache.js writes `&#x2F;`. |
| [Liquid](Braces.Liquid.html#module-compatibility-notes) | Dynamic template names, `ifchanged`, and `render … for` are unsupported. Braces enables HTML autoescaping by default. Use `escape: false` when a template handles escaping through explicit Liquid filters. |
| [Jinja](Braces.Jinja.html#module-compatibility-notes) | Macro imports require literal file names provided through `templates:`. `include … ignore missing` is unsupported. |
| [Django](Braces.Django.html#module-compatibility-notes) | Klaviyo-specific tags such as `unsubscribe` and `web_view` are unsupported. |
| [Nunjucks](Braces.Nunjucks.html#module-compatibility-notes) | `import` and `break` are unsupported. |
| [Twig](Braces.Twig.html#module-compatibility-notes) | `escape` and `e` support the `html` and `js` strategies. `css`, `url`, `html_attr`, `html_attr_relaxed`, and alternate character sets are unsupported. Macro imports from other files, `embed`, `starts with`, and `matches` are also unsupported. |
| [Tera](Braces.Tera.html#module-compatibility-notes) | Macro imports are unsupported. Layout and include sources come from `templates:`. |
| [HubL](Braces.HubL.html#module-compatibility-notes) | HubSpot modules are unsupported. Braces enables HTML autoescaping by default. Supply provider-specific filters such as `format_date` through `helpers:`. |
| [Mailchimp](Braces.Mailchimp.html#module-compatibility-notes) | Groups, RSS blocks, polls, and merge tags with `[$…]` parameters are unsupported. |
| [Mustachio](Braces.Mustachio.html#module-compatibility-notes) | Standalone block tags preserve the line they appear on. Invalid paths and unclosed blocks are parse errors. |

## Conversion limits

As conversion targets, Mustache, Mustachio, and Mailchimp support literal
text and escaped or raw variable interpolation. Mustache and Mustachio can
write dotted paths. Mailchimp requires a flat merge-field name.

Blocks, filters, and computed expressions return `Braces.ConversionError`
when converting to those targets. The destination language applies its
own escaping entities and value coercion when rendering. See
[Conversions](conversions.md) for escaping, truthiness, and feature limits
that apply to other targets.
