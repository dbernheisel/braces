# Language compatibility

This guide lists rendering differences between Braces and the upstream engines.
For translation between languages, see [Conversions](conversions.md).

| Language | Differences in Braces |
| --- | --- |
| [Handlebars](Braces.Handlebars.html#module-compatibility-notes) | Custom decorators are unavailable. Functions in data are treated as values, and missing helper arguments are passed as `nil`. Map iteration order and context equality follow Elixir rules. Adjacent raw numeric outputs are joined as text. |
| [Mustache](Braces.Mustache.html#module-compatibility-notes) | Braces leaves `/` unchanged in escaped output. mustache.js writes `&#x2F;`. |
| [Liquid](Braces.Liquid.html#module-compatibility-notes) | LiquidJS allows dynamic template names and `include … for`. Braces requires literal template names and lacks the `for` clause on `include`. |
| [Jinja](Braces.Jinja.html#module-compatibility-notes) | Braces enables HTML autoescaping by default. A standard Jinja environment defaults to autoescaping off. Braces resolves includes from literal names and limits imports to macros from literal paths. |
| [Nunjucks](Braces.Nunjucks.html#module-compatibility-notes) | Imports require literal template names and can load macros only. Nunjucks also accepts computed paths and exports top-level assignments. |
| [Twig](Braces.Twig.html#module-compatibility-notes) | The escape filter's charset argument is limited to UTF-8, ISO-8859-1, and US-ASCII. Macro imports and embeds require literal template paths. |
| [Tera](Braces.Tera.html#module-compatibility-notes) | Macro imports are unavailable. |
| [HubL](Braces.HubL.html#module-compatibility-notes) | Braces has no access to HubSpot's hosted module catalog. Module field values must be supplied explicitly. Non-English `format_date` locales require [Localize](https://hex.pm/packages/localize). |
| [Mailchimp](Braces.Mailchimp.html#module-compatibility-notes) | Groups, RSS blocks, polls, and merge tags with `[$…]` parameters are unavailable. |
