# Liquid to Handlebars

`Braces.Handlebars.from_liquid/2` converts Liquid to Handlebars. It needs [Solid](https://hex.pm/packages/solid) 1.4 or later, an optional dependency: add `{:solid, "~> 1.4"}` to your deps.

The Handlebars it writes uses only variables, `#if` and `#each`: no helpers, filters or
comparisons, which many Handlebars renderers don't offer. So the converter keeps the Liquid
template's text in the Handlebars template and turns everything Liquid computes into a
variable, filled in for each recipient.

```elixir
{:ok, conversion} = Braces.Handlebars.from_liquid(~s(Hi {{ first_name | default: "there" }}!))

conversion.ast
#=> %Braces.Handlebars.AST.Program{body: [%Braces.Handlebars.AST.ContentStatement{value: "Hi "}, …]}

conversion.handlebars
#=> "Hi {{#if first_name}}{{first_name}}{{else}}there{{/if}}!"

# For each recipient:
Braces.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
#=> {:ok, %{"first_name" => "Ada"}}
```

Solid computes the variables itself. `Solid.parse/2` reads the Liquid, and the converter walks
Solid's parse tree. `conversion.values_template` is a `Solid.Template` built from that same
tree: your template with its text left out and every output, branch and loop wrapped in a
record of its variable. `render_variables/3` renders it with Solid, with the data and options
the Liquid template would get, and collects the records into the variables. No Liquid is
printed or parsed again on the way.

Rendering the Handlebars template with these variables gives what Solid renders for the Liquid
template, with the values HTML-escaped (see [Escaping](#escaping)). Converted with
`escape: false`, it gives exactly what Solid renders. The tests check this by rendering with
Handlebars.js 4.7.10:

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


## Converted

| Liquid | Handlebars |
| --- | --- |
| Text | Text. `{{` is escaped as `\{{`. A `\` or `{` just before a `{{` becomes a variable, since Handlebars would read it as an escape. |
| `{{ x }}`, `{{ x.y \| upcase }}`, `{% echo x %}` | `{{x}}`, `{{x_y_upcase}}`, HTML-escaped. With `escape: false`, `{{{x}}}`, as Liquid doesn't HTML-escape output. |
| `{{ "text" }}` | `text` |
| `{{ x \| default: "there" }}` | `{{#if x}}{{x}}{{else}}there{{/if}}`, when the last filter is `default` with a string. |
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

## Converted to one variable

These become a single `{{{variable}}}` holding their whole output, because Handlebars can't
express them. The output holds your template's markup, so it's written as it is, and the
values inside it are escaped by Solid (see [Escaping](#escaping)):

- `{% tablerow %}`, `{% ifchanged %}`, `{% cycle %}`, `{% increment %}`, `{% decrement %}`
- a `{% for %}` loop that uses `{% break %}` or `{% continue %}`
- the whole template, when it has a `{% break %}` or `{% continue %}` outside a loop, which in
  Solid ends the template

## Escaping

Liquid writes values as they are, so a value with HTML in it is HTML in the page. The converted
template escapes them, as Handlebars escapes `{{value}}`:

```elixir
conversion = Braces.Handlebars.from_liquid!("Hi {{ name }}")
conversion.handlebars
#=> "Hi {{name}}"

# Liquid's output, unescaped:
Braces.Handlebars.from_liquid!("Hi {{ name }}", escape: false).handlebars
#=> "Hi {{{name}}}"
```

- **Outputs the Liquid escapes** aren't escaped again: an output whose filters end in
  `escape` or `escape_once`, followed only by `newline_to_br`, `strip`, `lstrip`, `rstrip` or
  `strip_newlines`, is `{{{name_escape}}}`.
- **What becomes one variable**, such as a `tablerow`, holds your template's markup, so it's
  written as it is, and Solid escapes the outputs inside it. A `cycle` through variables is
  escaped as a whole; one through text isn't.
- **Captured variables** keep their markup. A variable the template `capture`s, and never
  `assign`s or loops over, is written as it is when it's output with no filters or only the
  filters above, and Solid escapes the outputs inside the capture. So a button built with
  `capture` keeps its link:

  ```liquid
  {% capture button %}<a href="{{ url }}">{{ label }}</a>{% endcapture %}{{ button }}
  ```

  Its value only comes from the capture: before the capture runs, it's empty, not the data's
  value of the same name, so the data can't write HTML through it. A captured variable that's
  also assigned or looped over, or output with other filters, is escaped where it's output,
  its markup included.

Escaping changes the output only for values with `&`, `<`, `>`, `"`, `'`, `` ` `` or `=`.

## Not converted

`from_liquid/2` returns a `Braces.Liquid.Error` with the line and column (both from 1, the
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

