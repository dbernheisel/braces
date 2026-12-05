# Changelog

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
