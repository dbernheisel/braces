# Parsing templates

Use `Braces.parse/2` with `language:` to inspect the shared `Braces.IR`.
Parsing uses the syntax and whitespace rules of that language.

All languages use NimbleParsec for syntax recognition. The Jinja-family
dialects share a grammar. Braces applies language-specific whitespace,
block, and expression rules when building the shared IR.

```elixir
{:ok, %Braces.IR{language: :django}} =
  Braces.parse("{% if user %}Hi {{ user.name }}{% endif %}", language: :django)

{:ok, %Braces.IR{language: :mustache}} =
  Braces.parse("{{#user}}Hi {{name}}{{/user}}", language: :mustache)
```

Use `Braces.compile/2` for a reusable renderable template. Compilation also
resolves [layouts and includes](layouts.md) where supported. Pass the compiled
template to `Braces.variables/2` to list the data paths it reads.

## Parse errors

All languages use `Braces.ParseError`. Check its `description`, `line`, and
`column` fields when displaying a validation error. Positions are supplied
where available. `Braces.parse!/2` raises the same exception.

```elixir
{:error, %Braces.ParseError{} = error} =
  Braces.parse("{% unknown_tag %}", language: :liquid)
```

### Handlebars whitespace and diagnostics

A `~` strips adjacent whitespace. Standalone block, comment, and partial tags
consume their line. Pass `ignore_standalone: true` to keep those lines.

Handlebars diagnostics include a source excerpt. Columns use zero-based UTF-16
offsets to match Handlebars.js.

```
if doesn't match each - 1:3

    {{#if a}}{{/each}}
       ^
```
