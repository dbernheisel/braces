# Changelog

## v0.2.0 (2026-12-07)

- Rewrite for consistency into intermediate representation across all languages
  and settle codebase.

- Standalone Liquid now writes values as-is by default. Pass `escape: true` when
  compiling, rendering source, or converting Liquid that relies on autoescaping.
  Phoenix still autoescapes `.html.liquid` files.
- Liquid supports `ifchanged` and `render … for` with named snippets.

- Standalone HubL now writes values as-is by default. Phoenix still autoescapes
  `.html.hubl`. HubL supports custom modules supplied as templates and the English
  `format_date` filter, with optional CLDR locale formatting through Localize.
- Nunjucks can import macros from named templates.

- Twig supports contextual escaping, external macro imports, embeds, and string
  comparisons with `starts with`, `ends with`, and `matches`.

## v0.1.0

The first release.

- Render Handlebars, Mustache, Liquid, Jinja, Django, Nunjucks, Twig, Tera, HubL, Mailchimp
  merge tags and Mustachio, each as its own engine renders it.
- Convert templates between languages with `Braces.convert/2`.
- Compile templates into your app with each language's sigil, or as Phoenix templates with
  each language's engine.
- List the data a template reads with `Braces.variables/2`, and find where it writes values
  without escaping with `Braces.unescaped_outputs/2`.
- Render templates in HEEx with `Braces.HTML`.
- Format `.hbs` files with `mix format`.
