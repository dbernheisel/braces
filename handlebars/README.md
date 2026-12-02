# Handlebars

Handlebars templates in Elixir, and a converter from Liquid to the Handlebars that
Mailtrap's email templates render.

- `Handlebars.parse/2`: a port of Handlebars.js's
  [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser) (2.2.4, commit
  `c3c048f`). It gives the same AST, locations and whitespace control.
- `~HANDLEBARS`: a template checked at compile time (`Handlebars.Sigil`).
- `Handlebars.Liquid.convert/2`: Liquid, in [Solid](https://hex.pm/packages/solid)'s dialect, to
  Handlebars.

## Liquid to Handlebars

Mailtrap's Handlebars has variables, `#if`, `#unless`, `#each` and `#with`, but no helpers,
filters or comparisons. So the converter keeps the Liquid template's text in the Handlebars
template and turns everything Liquid computes into a variable, filled in for each recipient.

```elixir
{:ok, conversion} = Handlebars.Liquid.convert(~s(Hi {{ first_name | default: "there" }}!))

conversion.handlebars
#=> "Hi {{#if first_name}}{{{first_name}}}{{else}}there{{/if}}!"

# For each recipient, with Solid installed:
Handlebars.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
#=> {:ok, %{"first_name" => "Ada"}}
```

Liquid computes the variables itself. `conversion.values_template` is your template with its
text left out and every output, branch and loop recorded. Render it with the data the Liquid
template would get, using Solid's default tags, and `Handlebars.Liquid.variables/1` reads the
variables from the result. `render_variables/3` does both when Solid is installed. Solid is an
optional dependency; the converter itself doesn't use it.

Rendering the Handlebars template with these variables gives exactly what Solid renders for
the Liquid template. The tests check this by rendering with Handlebars.js 4.7.10:

- every construct below, with values that contain HTML, quotes and Handlebars syntax;
- Solid 1.5.0's own integration scenarios and whitespace cases, in `test/fixtures/solid`;
- random templates from StreamData properties, which shrink a failure to a small template.

When Solid reports an error while rendering a tag, such as comparing a string with a number,
`render_variables/3` returns that error, `{:error, "Liquid error (line 7): …"}`, with the
line in your template. Errors in an output, such as dividing by zero, become its text, as in
Solid.

### Converted

| Liquid | Handlebars |
| --- | --- |
| Text | Text. `{{` is escaped as `\{{`. A `\` or `{` just before a `{{` becomes a variable, since Handlebars would read it as an escape. |
| `{{ x }}`, `{{ x.y \| upcase }}`, `{% echo x %}` | `{{{x}}}`, `{{{x_y_upcase}}}`: triple braces, since Liquid doesn't HTML-escape output. |
| `{{ "text" }}` | `text` |
| `{{ x \| default: "there" }}` | `{{#if x}}{{{x}}}{{else}}there{{/if}}`, when the last filter is `default` with a string. |
| `{% if %}`, `{% elsif %}`, `{% else %}`, `{% unless %}` | `{{#if if_x}}…{{else}}…{{/if}}`, nested for `elsif`. The flag is true when Liquid takes that branch. |
| `{% case %}` / `{% when %}` / `{% else %}` | One `{{#if}}` per branch, since Solid renders every `when` that matches. |
| `{% for %}` with `limit`, `offset`, `reversed`, ranges, `forloop`, `{% else %}` | `{{#each for_item_in_items}}…{{else}}…{{/each}}`, one set of variables per iteration. |
| `{% assign %}`, `{% capture %}`, `{% comment %}`, `{% # %}`, `{% doc %}` | Nothing: they print nothing. |
| `{% raw %}` | Its text, escaped. |
| `{%-`, `-%}`, `{{-`, `-}}` | Applied, as Solid applies them. |

Variables are named after their Liquid: `{{ user.name | upcase }}` is `user_name_upcase` and
`{% if count > 2 %}` is `if_count_gt_2`. When a name is taken, a number is added: `x_2`. Names
that Handlebars reserves, such as `this`, `if`, `each`, `with` and `lookup`, get `_value`.

Liquid keeps whitespace around block tags on their own lines; Handlebars would remove it. The
converter puts an empty comment, `{{!}}`, inside such blocks, so Handlebars keeps the lines as
Liquid does. It also puts one between a variable and a `}` that follows it, since Handlebars
would read `}}}}` as the end of a raw block. Solid removes the whitespace from blocks with no
output, and so does the converter.

Where Solid differs from Ruby Liquid, the converter follows Solid: a `when` renders once for
each of its values that matches, the branches after a second `else` or `elsif` are skipped,
and an empty `elsif` right before `else` or `endif` is dropped.

### Converted to one variable

These become a single `{{{variable}}}` holding their whole output, because Handlebars can't
express them:

- `{% tablerow %}`, `{% ifchanged %}`, `{% cycle %}`, `{% increment %}`, `{% decrement %}`
- `{% liquid %}`, whose lines are checked like any other tags
- a `{% for %}` loop that uses `{% break %}` or `{% continue %}`
- the whole template, when it has a `{% break %}` or `{% continue %}` outside a loop, which in
  Solid ends the template

### Not converted

`convert/2` returns a `Handlebars.Liquid.Error` with the line and column (both from 1) for:

- `{% render %}` and `{% include %}`, which need a file system
- unknown tags
- filters that aren't Solid's standard filters, unless named in the `:filters` option. Solid
  renders an unknown filter as if it weren't there; the converter won't guess.
- syntax errors, and blocks that aren't closed

Filters inside `if` conditions, which Solid allows with an option, are a syntax error.

## Handlebars parser

`Handlebars.parse/2` gives `Handlebars.AST` structs, with each node's `loc` (`line` from 1,
`column` from 0, in UTF-16 code units as Handlebars.js counts them). `Handlebars.Printer.print/1` prints an AST as
handlebars-parser's `PrintVisitor` does.

The tests compare it with upstream:

- `test/handlebars/handlebars_js_corpus_test.exs` takes every template in handlebars.js 4.7.10's
  spec files and its Mustache spec, 731 of them. Our AST, locations included, and its printed
  form must equal what @handlebars/parser 2.2.4 gives, and templates it rejects we reject.
  209 of them are rendered by Handlebars.js in the spec; the ones in Mailtrap's subset must
  render the same with the tests' renderer. `test/fixtures/handlebars_js_corpus.json` holds
  upstream's results; `test/js/extract_handlebars_corpus.js` rebuilds it from a handlebars.js
  checkout.
- `test/handlebars/parser_spec_test.exs` runs handlebars-parser's `spec/parser.js`, whose 105
  cases are copied into `test/fixtures/handlebars_parser_spec.json`, and
  `test/handlebars/ast_spec_test.exs` ports `spec/ast.js`.

## Development

Both parsers are written with [NimbleParsec](https://hex.pm/packages/nimble_parsec), in
`lib/handlebars/combinators.ex.exs` and `lib/handlebars/liquid/combinators.ex.exs`. The `.ex`
files beside them are generated, so the library doesn't need NimbleParsec at runtime. After
changing a grammar, regenerate them:

```sh
mix compile.nimble
```

The tests render with Handlebars.js, so they need Node.js and the packages pinned in
`test/js/package.json`:

```sh
npm ci --prefix test/js
```

`mix precommit` compiles with warnings as errors, checks for unused dependencies and
formatting, and runs the tests.

The upstream fixtures are rebuilt from checkouts of the upstream projects:

```sh
node test/js/extract_handlebars_corpus.js <handlebars.js checkout> test/fixtures/handlebars_js_corpus.json
mix run scripts/extract_solid_corpus.exs <solid checkout>
```
