# Handlebars

Handlebars templates in Elixir, and converters between Handlebars and Liquid. The library
parses only Handlebars; Liquid is read and checked by [Solid](https://hex.pm/packages/solid)
1.4 or later, an optional dependency. The Handlebars AST is the hub: Liquid converts to it,
and it prints as Handlebars source or converts to Liquid.

- `Handlebars.parse/2`: a port of Handlebars.js's
  [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser) (2.2.4, commit
  `c3c048f`). It gives the same AST, locations and whitespace control.
- `Handlebars.to_string/1`: an AST as Handlebars source.
- `Handlebars.compile/2` and `Handlebars.render/3`: render a template with data, your helpers
  and partials, as Handlebars.js 4.7.10 renders it.
- `~HANDLEBARS` (`Handlebars.Sigil`) and `embed_templates/2`: templates compiled into Elixir
  code with your module, as HEEx compiles `~H`.
- Phoenix: `.hbs` templates (`Handlebars.Phoenix.Engine`), and safe HTML for HEEx
  (`Handlebars.HTML`), defined when Phoenix is installed.
- `Handlebars.from_liquid/2`: Liquid, as Solid parses it, to a Handlebars AST and its source.
  Only defined when Solid is available.
- `Handlebars.to_liquid/1`: a Handlebars AST without custom helpers to Liquid that Solid
  renders as Handlebars.js renders the Handlebars. When Solid is installed, the Liquid is
  checked with `Solid.parse/2`.

| | Without Solid | With Solid |
| --- | --- | --- |
| `parse/2`, `to_string/1`, `~HANDLEBARS`, `embed_templates/2`, `compile/2`, `render/3` | ✓ | ✓ |
| `to_liquid/1` | ✓ | ✓, its Liquid checked by Solid |
| `from_liquid/2`, `Handlebars.Liquid.render_variables/3` | not defined | ✓ |

## Rendering

```elixir
template = Handlebars.compile!("<ul>{{#each items}}<li>{{name}}</li>{{else}}None{{/each}}</ul>")

Handlebars.render_to_string(template, %{"items" => [%{"name" => "Tea & cake"}]})
#=> {:ok, "<ul><li>Tea &amp; cake</li></ul>"}

Handlebars.render(template, %{items: [%{name: "Ada"}]})
#=> {:ok, iodata}

{:ok, data} = Handlebars.decode_json(~s({"items": [{"name": "Bo"}]}))
Handlebars.render_to_string(template, data)
#=> {:ok, "<ul><li>Bo</li></ul>"}
```

`compile/2` parses once; render the template as many times as you like. `render/3` reads its
AST as it renders, as it does an AST from `parse/2`: no code is generated and no atoms are
created. A template you have when your code compiles can be compiled into Elixir code instead
(see [Compiled templates](#compiled-templates)).

Data is looked up and written as Handlebars.js does:

- Each key is looked up in maps, then in struct fields. A key is tried as a string first, then
  as an atom that already exists, so decoded JSON and atom-keyed maps both work. Lists have
  `length` and indexes (`items.[0]`), and strings have `length`.
- A list of `{key, value}` tuples with string keys is an object whose keys keep their order.
  `Handlebars.decode_json/1` decodes JSON objects into such lists (and `{}` into `%{}`), so
  `#each` walks them as Handlebars.js does. Keyword lists are lists, not objects.
- `false`, `nil`, `""`, `0` and `[]` are false in `#if` and `#unless`, where `includeZero=true`
  counts `0` as true. `#with` renders its `{{else}}` for all of them but `0`.
- Numbers and booleans are written as JavaScript writes them (`1.0` is `1`), lists as their
  elements joined with commas, and maps and objects as `[object Object]`. Structs that
  implement `String.Chars`, such as `Date`, are written with it.
- `{{value}}` escapes `&`, `<`, `>`, `"`, `'`, `` ` `` and `=`. `{{{value}}}`, `{{&value}}`,
  values made with `Handlebars.safe/1` and `{:safe, iodata}` tuples are written as they are.

The helpers are Handlebars.js's built-ins: `if`, `unless`, `each`, `with`, `lookup` and `log`
(to `Logger`), with `{{else}}`, `{{else if}}`, block params (`{{#each items as |item i|}}`),
`@index`, `@key`, `@first`, `@last`, `@root` and `../`. A block named after a value renders as
a Mustache section. Add your own with `helpers:` and `partials:` (below).

Options: `strict: true` makes a missing value an error, `no_escape: true` turns escaping off,
and `data: %{...}` adds `@` variables, as Handlebars.js's options of the same names do.
`helpers:` and `partials:` add helpers and partials.

### Helpers

A helper is an Elixir function that takes the template's arguments, then a
`Handlebars.Helpers.Options`, as a Handlebars.js helper takes its arguments and `options`. Write
them as the public functions of a module that uses `Handlebars.Helpers`, or pass anonymous
functions in a map:

```elixir
defmodule MyApp.EmailHelpers do
  use Handlebars.Helpers

  # {{shout first_name}}
  def shout(text, _options), do: String.upcase(text)

  # {{#link url}}Your account{{/link}}
  def link(url, options) do
    Handlebars.safe(~s(<a href="#{Handlebars.escape(url)}">#{options.fn.(options.this)}</a>))
  end

  # {{money amount currency="EUR"}}
  def money(amount, options), do: "#{options.hash["currency"] || "USD"} #{amount}"
end

Handlebars.render(template, data, helpers: MyApp.EmailHelpers)
Handlebars.render(template, data, helpers: %{"shout" => fn text, _options -> String.upcase(text) end})
Handlebars.render(template, data, helpers: [MyApp.EmailHelpers, %{"shout" => &my_shout/2}])
```

- A helper called with two arguments is called with three: the two and the options. A module
  can define a helper for several numbers of arguments; a helper called with a number it
  doesn't take is a `RenderError`.
- `options` has `name`, `hash` (the `key=value` arguments, with string keys), `data` (the `@`
  variables, with string keys), `this` (the current context), and, in a block helper, `fn` and
  `inverse`, which render the block and its `{{else}}` with a context and give text.
  `Handlebars.Helpers.render_block/3` also takes `data:` to add `@` variables and
  `block_params:` for `as |a b|`.
- What a helper returns is a value like any other: escaped in `{{helper}}` unless it's made
  with `Handlebars.safe/1`, and written as it is in `{{{helper}}}` and by block helpers. Return
  a string: a list is written as JavaScript writes arrays. `Handlebars.escape/1` escapes text
  for the HTML a helper builds.
- Subexpressions pass a helper's value to another: `{{shout (lookup user "name")}}`, and
  `{{link url label=(t "Home")}}`.
- A helper takes the place of a built-in helper or a value of the same name; a block param of
  the same name takes the place of the helper.
- `helperMissing` is called for a helper that isn't defined, with its arguments and the name
  in `options.name`, and for a missing value, as in Handlebars.js. `blockHelperMissing` is
  called for a block named after a value, with the value. Without them, a missing helper with
  arguments is a `RenderError` (`Missing helper: "shout"`) and a missing value is empty.
- A helper that raises lets the exception through; `render/3` doesn't rescue it.

### Partials

Pass partials as a map of names to their source, to a compiled template or to an AST:

```elixir
partials = %{
  "header" => "<h1>{{title}}</h1>",
  "footer" => Handlebars.compile!("<p>{{company}}</p>"),
  "layout" => "<main>{{> @partial-block}}</main>"
}

Handlebars.render(template, data, partials: partials)
```

Partials render as in Handlebars.js:

- `{{> header}}` renders with the current context, `{{> header user}}` with `user`, and
  `{{> header title="Hi"}}` with the hash's keys added to the context. A partial sees `@`
  variables such as `@index` and `@root`, but not the block params or `../` contexts of the
  template that calls it.
- `{{> (whichPartial)}}` takes the partial's name from a subexpression.
- `{{#> layout}}…{{/layout}}` renders `layout`, where `{{> @partial-block}}` renders the block;
  without a `layout` partial, it renders the block.
- `{{#*inline "name"}}…{{/inline}}` defines a partial for the block it's in, and the partials it
  calls. Defined in a partial block, it's a partial of the partial: the usual layout pattern,
  `{{#> layout}}{{#*inline "content"}}…{{/inline}}{{/layout}}`.
- A partial alone on its line indents each line it renders by the line's indentation.
- Source is parsed once for each render; partial files of `use Handlebars` are compiled
  instead (see Compiled templates). A partial that doesn't parse is a `RenderError` when
  it's rendered, and an error inside a partial gives its line in the partial and the partial's
  name (`Missing helper: "y" - 2:1 in partial footer`).
- A partial that isn't defined is a `RenderError`: `The partial footer could not be found`.

What can't be rendered is a `Handlebars.RenderError`, at the tag that failed, with the line and
the same caret as a `ParseError`:

```
"name" not defined in [object Object] - 1:5

    Hi {{name}}
         ^
```

Where it differs from Handlebars.js:

- Decorators other than `{{#*inline}}` are errors. A value called with arguments, like
  `{{name "x"}}`, is `name is not a function`, where Handlebars.js reports a JavaScript
  `TypeError` from its generated code. Functions in data aren't called as helpers.
- A missing value is `nil` to a helper, where Handlebars.js tells `undefined` from `null`.
- `#each` over a map can't follow the order keys were added in, since Elixir maps don't keep
  it. It walks keys that are array indexes in numeric order, then the others sorted. Decode
  JSON with `Handlebars.decode_json/1` to keep its order.
- `#with` and blocks only step into a new context, for `../`, when the value isn't equal to
  the current one. Handlebars.js compares objects by identity, and we compare them by value,
  so a block over an equal copy of the context doesn't add a level: in
  `{{#with a}}{{#with ../b}}{{../k}}{{/with}}{{/with}}` with equal `a` and `b`, `../k` is
  `a.k` in Handlebars.js and the root's `k` here.
- Output is joined as text. Handlebars.js joins a block's outputs with JavaScript's `+`, which
  adds numbers: `{{{a}}}{{{b}}}` with 1 and 2 gives `3` there, and `12` here.
- Templates are parsed by our port of @handlebars/parser 2.2.4, not by the parser Handlebars.js
  4.7.10 bundles. That parser rejects a few templates 2.2.4 accepts (`{{a.0}}`, `{{(helper)}}`),
  and strips the whitespace around a few `{{else if}}` chains differently.

The tests compare it with Handlebars.js 4.7.10 rendering @handlebars/parser 2.2.4's AST: the
spec's renders, those with custom helpers through Elixir equivalents of its JavaScript helpers
(test/support/corpus_helpers.ex), cases for each feature in strict mode and not, and a
StreamData property of random templates and data.

## Compiled templates

A template written in your code, or kept in a file next to it, is compiled into Elixir code
when your module compiles, as HEEx compiles `~H`:

```elixir
defmodule MyApp.Emails do
  use Handlebars

  # lib/my_app/emails/welcome.hbs becomes welcome(data) and welcome(data, opts)
  embed_templates "emails/*.hbs"

  def reminder(data), do: Handlebars.render(~HANDLEBARS"Hi {{first_name}}!", data)
end

MyApp.Emails.welcome(%{first_name: "Ana", items: [%{name: "Tea & cake"}]})
#=> iodata

MyApp.Emails.welcome(%{})
#=> ** (Handlebars.RenderError) "first_name" not defined in [object Object] - 1:5 …

MyApp.Emails.welcome(%{}, strict: false)
#=> iodata, with "" for first_name
```

- `~HANDLEBARS` gives a `Handlebars.Template`, as `compile/2` does, with a `render` function
  generated from it, which `render/3` runs. In a module the function is a hidden function of
  the module, named after a hash of its code, so the template can be kept in a module
  attribute. While the module compiles, before that function exists, `render/3` reads the
  template's AST instead, even with an earlier version of the module loaded, as after IEx's
  `r/1`.
- `embed_templates "emails/*.hbs"` turns each file that matches into a function named after
  the file up to its first dot: `welcome.hbs` and `welcome.html.hbs` are `welcome/1` and
  `welcome/2`. They render to iodata and raise a `Handlebars.RenderError` for what can't be
  rendered, as `render!/3` does, the signature of the functions Phoenix's `embed_templates`
  defines. They render in strict mode unless you pass `strict: false`, so a missing value is an
  error, and they take `render/3`'s other options. The pattern is relative to
  the module's file, or to `root: "…"`. Each file is an `@external_resource`, so editing one
  recompiles the module, as does adding or removing a file that matches.
  `use Handlebars` imports `embed_templates/2` and `~HANDLEBARS`.
- Compiled code renders exactly as `render/3` renders the AST, data, options, errors and
  carets included. A path's segments are compiled to atoms, so `{{user.name}}` finds
  `:user` and `:name` in atom-keyed data without looking atoms up at render time. A segment
  longer than an atom can be (255 characters) is looked up as a string only, as at runtime.
- A template that doesn't parse, or that can't render whatever its data, is a `CompileError`
  at its line in your file, or in the `.hbs` file, with the line and a caret under the error:
  a syntax error, a built-in helper with the wrong number of arguments (`{{#if}}`,
  `{{#with a b}}`, `{{#each}}`), `#if`, `#unless`, `#with` or `#each` without a block,
  decorators, and helpers and partials that aren't defined (below).

```
** (CompileError) lib/my_app/emails/welcome.hbs:3: Handlebars template error: #if requires exactly one argument - 3:2

      {{#if}}x{{/if}}
      ^
```

### Helpers and partials in compiled templates

`use Handlebars` takes the helpers and partials of the module's templates:

```elixir
defmodule MyApp.Emails do
  use Handlebars,
    helpers: MyApp.EmailHelpers,
    # lib/my_app/emails/partials/footer.hbs is {{> footer}}
    partials: "emails/partials/*.hbs"

  embed_templates "emails/*.hbs"
end
```

- `helpers:` is a module that uses `Handlebars.Helpers`, or a list of them. `partials:` is a
  wildcard relative to the module's file, and each file is a partial named after it up to its
  first dot. Partial files are compiled into the module too, and are `@external_resource`s, so
  editing, adding or removing one recompiles the module.
- The module's `embed_templates` and `~HANDLEBARS` templates render with these helpers and
  partials only: `render/3` raises `ArgumentError` when given `helpers:` or `partials:` for
  them. A `~HANDLEBARS` template in a module without `use Handlebars` has none.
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

The tests compile every template of the Handlebars.js corpus with a recorded render, with its
helpers and partials, and the random templates of the StreamData property, and check that each
renders as `render/3` does. A module with helpers and partial files is checked against
Handlebars.js too.

## Phoenix

The integration is defined only when its optional dependencies are installed:
`phoenix_template` for `.hbs` templates, `phoenix_live_view` for `Handlebars.HTML`, and
`phoenix_html` for `Handlebars.safe/1` as safe HTML.

### `.hbs` templates

Add the engine to your config:

```elixir
config :phoenix_template, :template_engines, hbs: Handlebars.Phoenix.Engine
```

Then `.hbs` files work wherever `.heex` files do, such as with `embed_templates`:

```elixir
defmodule MyAppWeb.Emails do
  use Phoenix.Component

  embed_templates "emails/*"
end
```

```handlebars
{{! emails/welcome.html.hbs }}
<p>Hi {{first_name}}</p>
<ul>{{#each items}}<li>{{name}}</li>{{/each}}</ul>
```

`welcome/1` takes assigns, which are the template's data: `{{first_name}}` reads
`@first_name`. Call it as a component, `<MyAppWeb.Emails.welcome first_name="Ada" items={[]} />`,
or render it with `Phoenix.Template`. Values are escaped once, as Handlebars.js escapes them;
Phoenix doesn't escape the result again. In formats that aren't HTML, such as
`welcome.text.hbs`, values are written as they are, as Phoenix writes them in `.text.eex`.
A file needs its format, as in Phoenix: `welcome.hbs` fails compilation, since Phoenix can't
tell whether to escape it. Name it `welcome.html.hbs`.

The file is compiled into Elixir code with your module, as `embed_templates/2` compiles it
(see Compiled templates), so a template that doesn't parse, or that can't render whatever its
data, fails the build at its line. The engine has no custom helpers or partials, so
`{{> footer}}`, or a helper that isn't built in, fails it too:

```
** (CompileError) lib/my_app_web/emails/welcome.html.hbs:2: Handlebars template error: if doesn't match unless - 2:3

    {{#if member}}
       ^
```

It renders in strict mode, as embedded templates do: a missing value raises a
`Handlebars.RenderError`, as a missing assign does in HEEx.

Use Phoenix's `embed_templates` for `.hbs` files in a `Phoenix.Component` module, not
`use Handlebars`, whose `embed_templates/2` would clash with it.

### The component

`Handlebars.HTML.render/1` renders a template you have at runtime, such as a stored email
previewed in a LiveView:

```heex
<Handlebars.HTML.render template={@email.body} data={@recipient}>
  <:error :let={error}>This template has an error: {error.message}</:error>
</Handlebars.HTML.render>
```

`template` is Handlebars source, parsed on each render, or a template from
`Handlebars.compile/2` or `~HANDLEBARS`. Without the `:error` slot, a template that doesn't
parse or render raises. `strict` makes a missing value an error.

### Safe HTML

`Handlebars.render!/3` returns iodata, which HEEx would escape again. In HEEx, render with
`Handlebars.HTML.render!/3`, which returns safe HTML, `{:safe, iodata}`:

```heex
<div>{Handlebars.HTML.render!(@template, @data)}</div>
```

`Handlebars.safe/1` values are safe HTML to Phoenix too. Phoenix's safe values, such as
`Phoenix.HTML.raw/1`'s, aren't escaped when you pass them in the data.

## Liquid to Handlebars

The Handlebars it writes uses only variables, `#if` and `#each`: no helpers, filters or
comparisons, which many Handlebars renderers don't offer. So the converter keeps the Liquid
template's text in the Handlebars template and turns everything Liquid computes into a
variable, filled in for each recipient.

```elixir
{:ok, conversion} = Handlebars.from_liquid(~s(Hi {{ first_name | default: "there" }}!))

conversion.ast
#=> %Handlebars.AST.Program{body: [%Handlebars.AST.ContentStatement{value: "Hi "}, …]}

conversion.handlebars
#=> "Hi {{#if first_name}}{{{first_name}}}{{else}}there{{/if}}!"

# For each recipient:
Handlebars.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
#=> {:ok, %{"first_name" => "Ada"}}
```

Solid computes the variables itself. `Solid.parse/2` reads the Liquid, and the converter walks
Solid's parse tree. `conversion.values_template` is a `Solid.Template` built from that same
tree: your template with its text left out and every output, branch and loop wrapped in a
record of its variable. `render_variables/3` renders it with Solid, with the data and options
the Liquid template would get, and collects the records into the variables. No Liquid is
printed or parsed again on the way.

Rendering the Handlebars template with these variables gives exactly what Solid renders for
the Liquid template. The tests check this by rendering with Handlebars.js 4.7.10:

- every construct below, with values that contain HTML, quotes and Handlebars syntax;
- Solid 1.5.0's own integration scenarios and whitespace cases, in `test/fixtures/solid`;
  with Solid 1.4, the scenarios for what 1.4 lacks (`ifchanged`, `liquid` inside `liquid`,
  comparing with `empty` in `cycle` and `if`) are excluded;
- random templates from StreamData properties, which shrink a failure to a small template.

When Solid reports an error while rendering a tag, such as comparing a string with a number,
`render_variables/3` returns that error, `{:error, "Liquid error (line 7): …"}`, with the
line in your template. Errors in an output, such as dividing by zero, become its text, as in
Solid. With Solid's `strict_variables` or `strict_filters` options, it returns the errors Solid
collects, `{:error, [exception]}`.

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
| `{% liquid %}` | Its tags, converted like any others, as Solid parses them. |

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
- a `{% for %}` loop that uses `{% break %}` or `{% continue %}`
- the whole template, when it has a `{% break %}` or `{% continue %}` outside a loop, which in
  Solid ends the template

### Not converted

`from_liquid/2` returns a `Handlebars.Liquid.Error` with the line and column (both from 1, the
column in bytes, as Solid counts) for:

- what `Solid.parse/2` rejects, with Solid's description: syntax errors, blocks that aren't
  closed, and tags Solid doesn't know, such as `{% include %}`
- `{% render %}`, which needs a file system
- filters that aren't in `Solid.StandardFilter`, unless named in the `:filters` option. Solid
  renders an unknown filter as if it weren't there; the converter won't guess.

Filters inside `if` conditions, which Solid allows with an option, are a syntax error.

The error's message shows the template's line with a caret under the column:

```
Unknown filter 'shout' on line 2, column 11

    {{ name | shout }}
              ^
```

## Handlebars to Liquid

`Handlebars.to_liquid/1` takes what `Handlebars.parse/2` gives, so Handlebars' whitespace
control is already applied, and writes Liquid that renders the same text:

```elixir
"{{#each items}}{{@index}}: {{name}} {{/each}}"
|> Handlebars.parse!()
|> Handlebars.to_liquid()
#=> {:ok, "{% for __each_1 in items %}{{ forloop.index0 | join: \",\" | escape | … }}: …{% endfor %}"}
```

It converts templates without custom helpers: text, `{{value}}` and `{{{value}}}` with paths
(`a.b`, `a.[0]`, `this`, `../`), `{{#if}}`, `{{#unless}}`, `{{#each}}` and `{{#with}}` with
`{{else}}` and `{{else if …}}`, block parameters, and `@index`, `@first`, `@last`, `@key` and
`@root`. Comments are left out. When Solid is installed, `to_liquid/1` parses its Liquid with
`Solid.parse/2` before returning it, and a Liquid Solid rejects is a `Handlebars.ConversionError`.

The Liquid does what Handlebars does, not what Liquid would:

| Handlebars | Liquid |
| --- | --- |
| `{{value}}` | `join: ","` writes lists as JavaScript does, then `escape` and `replace` escape `'`, `` ` `` and `=` as Handlebars does |
| `{{{value}}}` | `join: ","`, unescaped |
| `{{#if x}}` | Handlebars' falsy values, `false`, `null`, `""`, `0` and `[]`, through `{% unless %}` and an `assign`, since Liquid's are only `nil` and `false` |
| `{{#with x}}` | The same, except that `0` isn't empty |
| `{{#each list}}` | `{% for __each_1 in list %}`, with paths inside it rewritten, since Liquid has no context |
| `{{x.length}}` | `x.size`, the same for lists and most strings |
| Text with `{{` or `{%` | `{{ "{{" }}`, `{{ "{%" }}` |
| Whitespace-only text in a block body with no output | `{{ " " }}`, since Solid would remove it |

`to_liquid/1` returns a `Handlebars.ConversionError` with the line (from 1) and column (from 0)
for helpers with arguments, other block helpers, partials, decorators, `{{^…}}`, raw blocks,
subexpressions, literals as values, `{{this}}` at the top, and `@index` outside `#each`.

Solid renders a few values differently from Handlebars.js, which the Liquid can't know about:

- an object as a value: Handlebars writes `[object Object]`
- `{{#each}}` over an object, which Handlebars iterates by value, or over a string, which it
  doesn't iterate
- `a.[0]` on a string or on an object with a key `"0"`, and keys named `size`, `first` or
  `last`, which Liquid reads as properties
- a float with no fraction, `1.0`, which JavaScript writes as `1`
- `length` of an object, which Handlebars reads as a key and Liquid's `size` counts, and of a
  string with characters such as emoji, which JavaScript counts as two
- a `#with` or `#each` whose value is the context it's in: Handlebars adds no `../` level for
  it. The Liquid gets this right for `{{#with this}}`, not for other paths to the same value.

Names like `__each_1` and `__joined_1` are the Liquid's own variables, so a top-level value
with such a name is a `Handlebars.ConversionError`.

The tests render with Handlebars.js and with Solid: every construct above, the renders in
handlebars.js's spec that the subset covers, and random templates from StreamData properties.

## Handlebars parser

`Handlebars.parse/2` gives `Handlebars.AST` structs, with each node's `loc` (`line` from 1,
`column` from 0, in UTF-16 code units as Handlebars.js counts them).
`Handlebars.Printer.print/1` prints an AST as handlebars-parser's `PrintVisitor` does, and
`Handlebars.to_string/1` prints it as Handlebars source.

A template that doesn't parse is a `Handlebars.ParseError`. Its `description` is
Handlebars.js's message, and its `message` adds the template's line with a caret under the
error, as does the `CompileError` from `~HANDLEBARS`:

```
if doesn't match each - 1:3

    {{#if a}}{{/each}}
       ^
```

A syntax error has its own description instead, on the line Handlebars.js reports, with the
caret at the start of the tag that doesn't parse, even inside blocks (Handlebars.js points at
the token inside the tag). That includes an `{{else}}`, `{{^}}` or `{{else if}}` its block can't
have, and a `{{!--` comment with no `--}}`. When a block closes with another block's name, or
has an invalid path, before the syntax error, that error is reported instead, as Handlebars.js
does. The caret counts a wide character, such as an emoji or a CJK character, as two columns:

```
Parse error on line 3, column 2: unexpected "{{foo bar=}}\n{{/each"

      {{foo bar=}}
      ^
```

The tests compare it with upstream:

- `test/handlebars/handlebars_js_corpus_test.exs` takes every template in handlebars.js 4.7.10's
  spec files and its Mustache spec, 731 of them. Our AST, locations included, and its printed
  form must equal what @handlebars/parser 2.2.4 gives, and templates it rejects we reject.
  `Handlebars.to_string/1` of each AST must parse back to the same AST.
  209 of them are rendered by Handlebars.js in the spec without custom helpers or partials,
  and 139 with them; all must render the same with `Handlebars.render/3`, the second with
  Elixir equivalents of the spec's JavaScript helpers, except the 3 renders whose helpers
  `test/support/corpus_helpers.ex` lists as having none, with why. `test/fixtures/handlebars_js_corpus.json` holds
  upstream's results; `test/js/extract_handlebars_corpus.js` rebuilds it from a handlebars.js
  checkout.
- `test/handlebars/parser_spec_test.exs` runs handlebars-parser's `spec/parser.js`, whose 105
  cases are copied into `test/fixtures/handlebars_parser_spec.json`, and
  `test/handlebars/ast_spec_test.exs` ports `spec/ast.js`.

## Development

The Handlebars parser is written with [NimbleParsec](https://hex.pm/packages/nimble_parsec), in
`lib/handlebars/combinators.ex.exs`. The `.ex` file beside it is generated, so the library
doesn't need NimbleParsec at runtime. After changing the grammar, regenerate it:

```sh
mix compile.nimble
```

The tests render with Handlebars.js and with Solid, so they need Node.js and the packages pinned in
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
