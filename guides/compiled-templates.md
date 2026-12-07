# Compiled templates

Use a sigil for template source that ships with your Elixir code. Every Braces
language has one. The sigil checks the source as the module compiles and
returns a `Braces.Template` for `Braces.to_iodata/3` or
`Braces.render_to_string/3`.

```elixir
defmodule MyApp.Welcome do
  import Braces.Jinja, only: :sigils
  import Braces.Liquid, only: :sigils

  @subject ~LIQUID"Welcome, {{ name | upcase }}!"
  @body ~JINJA"<p>Welcome, {{ name }}!</p>"

  def subject(data), do: Braces.render_to_string(@subject, data)
  def body(data), do: Braces.to_iodata(@body, data)
end
```

For templates read from a database or uploaded at runtime, compile their source
with `Braces.compile/2` and pass `language:`. In Phoenix, register the
[engine for your language](phoenix.md) and use Phoenix's `embed_templates`
for template files. Outside Phoenix, Handlebars also provides its own file
embedding API.

## Formatting

Register `Braces.Formatter` in `.formatter.exs` and include the extensions your
project uses. Leave Elixir files in `:inputs` to format template sigils in them.

```elixir
[
  plugins: [Braces.Formatter],
  inputs: [
    "*.exs",
    "{lib,test}/**/*.{ex,exs}",
    "templates/**/*.{hbs,mustache,liquid,jinja,djhtml,njk,twig,tera,hubl,mailchimp,mustachio}"
  ]
]
```

Run `mix format` for all matching files, `mix format templates/card.html.twig`
for one template, or `mix format --check-formatted` in CI. Mix chooses the
language from the sigil or final file extension. Both `welcome.djhtml` and
`welcome.html.django` select Django.

### Before and after

Outer tag padding and helper arguments follow these formatting rules.
Whitespace inside a Liquid or Jinja-family expression stays as written,
including spacing around pipes.

| Language | Before | After |
| --- | --- | --- |
| Handlebars | `{{#if   ready}}Hi {{ name }}{{/if}}` | `{{#if ready}}Hi {{name}}{{/if}}` |
| Mustache | `Hi {{ name }}!` | `Hi {{name}}!` |
| Liquid | `{%-if active-%}{{name\|upcase}}{%-endif-%}` | `{%- if active -%}{{ name\|upcase }}{%- endif -%}` |
| Jinja | `{%for p in people%}{{p.name}}{%endfor%}` | `{% for p in people %}{{ p.name }}{% endfor %}` |
| Django | `{{name\|default:"Guest"}}` | `{{ name\|default:"Guest" }}` |
| Nunjucks | `{%if ready%}{{name}}{%endif%}` | `{% if ready %}{{ name }}{% endif %}` |
| Twig | `{{~name~}}` | `{{~ name ~}}` |
| Tera | `{{name\|default(value="Guest")}}` | `{{ name\|default(value="Guest") }}` |
| HubL | `{{contact.firstname\|upper}}` | `{{ contact.firstname\|upper }}` |
| Mailchimp | `*\|IF: VIP \|*Hello *\|FNAME\|**\|END:IF\|*` | `*\|IF:VIP\|*Hello *\|FNAME\|**\|END:IF\|*` |
| Mustachio | `Hi {{ name }}!` | `Hi {{name}}!` |

In an Elixir file, `~JINJA"Hi {{name}}"` becomes `~JINJA"Hi {{ name }}"`
when you run `mix format`.

### Newlines and indentation

The formatter preserves whitespace between tags, including indentation,
blank lines, and whether the file ends in a newline. It keeps whitespace
control markers such as Liquid's `{%-` and Twig's `{{~`. Those markers can
still trim whitespace when the template renders.

For example, the two spaces before `<li>` and the line breaks in this
Liquid template survive formatting:

```liquid
{%- for person in people -%}
  <li>{{ person.name }}</li>
{%- endfor -%}
```

The formatter can change **source** line breaks inside a Handlebars tag.
For example, this tag spans three lines:

```handlebars
A {{lookup
    person
    "name" }} B
```

It becomes `A {{lookup person "name"}} B`. The spaces around the tag
remain, so both versions render the same output. Liquid, the Jinja family,
Mustache, Mustachio, and Mailchimp keep multiline tags intact. For example,
the statements inside a multiline Liquid `{% liquid %}` tag retain their
indentation and line breaks.

Braces reparses the formatted source and keeps the original when a rewrite
would change the template's IR. This can leave some tags as written.

## Handlebars code generation and embedding

Handlebars can generate Elixir render functions for templates declared in your
module or embedded from a file.

```elixir
defmodule MyApp.Emails do
  use Braces.Handlebars

  # lib/my_app/emails/welcome.hbs becomes welcome(data) and welcome(data, opts)
  embed_templates "emails/*.hbs"

  def reminder(data), do: Braces.Handlebars.render(~HBS"Hi {{first_name}}!", data)
end

MyApp.Emails.welcome(%{first_name: "Ana", items: [%{name: "Tea & cake"}]})
#=> iodata

MyApp.Emails.welcome(%{})
#=> ** (Braces.RenderError) "first_name" not defined in data - 1:5 …

MyApp.Emails.welcome(%{}, strict: false)
#=> iodata, with "" for first_name
```

`use Braces.Handlebars` imports `Braces.Handlebars.embed_templates/2` and `~HBS` (`Braces.Handlebars.sigil_HBS/2`).

### `~HBS`

`~HBS` gives a `Braces.Template`, as `Braces.Handlebars.compile/2` does. Its compiled data
includes a generated function that `Braces.Handlebars.render/3` runs. In a module the function is a
hidden function of the module, named after a hash of its code, so the template can be kept in a
module attribute. While the module compiles, before that function exists, `render/3` interprets
the template's IR, even with an earlier version of the module loaded, as after IEx's
`r/1`.

### `embed_templates`

`embed_templates "emails/*.hbs"` turns each file that matches into a function named after the
file up to its first dot: `welcome.hbs` and `welcome.html.hbs` are `welcome/1` and
`welcome/2`. So `welcome.html.hbs` and `welcome.text.hbs` can't share a module: embed each
format in its own (see [the Swoosh guide](swoosh.md) for an example).

- They render to iodata and raise a `Braces.RenderError` for what can't be rendered, as
  `Braces.Handlebars.render!/3` does, the signature of the functions Phoenix's `embed_templates`
  defines.
- They render in strict mode unless you pass `strict: false`, so a missing value is an error,
  and they take `render/3`'s other options, such as `no_escape: true`.
- The pattern is relative to the module's file, or to `root: "…"`.
- Each file is an `@external_resource`, so editing one recompiles the module, as does adding or
  removing a file that matches.

### How compiled code renders

Compiled code renders exactly as `render/3` interprets the IR, data, options, errors and carets
included. A path's segments are compiled to atoms, so `{{user.name}}` finds `:user` and `:name`
in atom-keyed data without looking atoms up at render time. A segment longer than an atom can
be (255 characters) is looked up as a string only, as at runtime.

### Compile errors

A template that doesn't parse, or that can't render whatever its data, is a `CompileError` at
its line in your file, or in the `.hbs` file, with the line and a caret under the error: a
syntax error, a built-in helper with the wrong number of arguments (`{{#if}}`, `{{#with a b}}`,
`{{#each}}`), `#if`, `#unless`, `#with` or `#each` without a block, decorators, and helpers and
partials that aren't defined (below).

```
** (CompileError) lib/my_app/emails/welcome.hbs:3: Handlebars template error: #if requires exactly one argument - 3:2

      {{#if}}x{{/if}}
      ^
```

## Helpers and partials

`use Braces.Handlebars` takes the helpers and partials of the module's templates:

```elixir
defmodule MyApp.Emails do
  use Braces.Handlebars,
    helpers: MyApp.EmailHelpers,
    # lib/my_app/emails/partials/footer.hbs is {{> footer}}
    partials: "emails/partials/*.hbs"

  embed_templates "emails/*.hbs"
end
```

- `helpers:` is a module that uses `Braces.Handlebars.Helpers`, or a list of them. `partials:` is a
  wildcard relative to the module's file, and each file is a partial named after it up to its
  first dot. Partial files are compiled into the module too, and are `@external_resource`s, so
  editing, adding or removing one recompiles the module.
- The module's `embed_templates` and `~HBS` templates render with these helpers and
  partials only: `render/3` raises `ArgumentError` when given `helpers:` or `partials:` for
  them. A `~HBS` template in a module without `use Braces.Handlebars` has none.
- So what they call is known when the module compiles, and these are `CompileError`s with a
  caret, even in a branch that wouldn't render: a helper that isn't defined
  (`Missing helper: "shout"`), including in a subexpression or with only a hash; a helper
  called with a number of arguments it doesn't take (`Helper "shout" can't take 2 arguments`);
  and `{{> footer}}` when `footer` is neither a partial file nor an `{{#*inline}}` partial of
  the template (`The partial footer could not be found`). A partial file may call an inline
  partial that a template of the module defines, as a layout calls the `{{#*inline
  "content"}}` of the templates that use it.
- These are left to render time, as in Handlebars.js: a `{{> (lookup . "name")}}` partial,
  whose name comes from the data; `{{#> layout}}…{{/layout}}`, which renders its block when
  there's no `layout`; and, with a `helperMissing` helper, helpers that aren't defined.
