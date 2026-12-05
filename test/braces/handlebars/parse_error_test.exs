defmodule Braces.ParseErrorTest do
  use ExUnit.Case, async: true

  alias Braces.HandlebarsJS

  @nested [
    {"{{#each items}}\n  <p>{{name}}</p>\n  {{foo bar=}}\n{{/each}}",
     "Parse error on line 3, column 2: unexpected \"{{foo bar=}}\\n{{/each\"\n\n      {{foo bar=}}\n      ^"},
    {"{{#if a}}\n  x\n  {{ name\n{{/if}}",
     "Parse error on line 3, column 2: unexpected \"{{ name\\n{{/if}}\"\n\n      {{ name\n      ^"},
    {"{{#with a}}\n{{#if b}}\n  x\n{{a.[b}}\n{{/if}}\n{{/with}}",
     "Parse error on line 4, column 0: unexpected \"{{a.[b}}\\n{{/if}}\\n{{/\"\n\n    {{a.[b}}\n    ^"},
    {"{{#if a}}x{{else}}\n{{#each b}}{{else}}\n {{foo bar=}}{{/each}}{{/if}}",
     "Parse error on line 3, column 1: unexpected \"{{foo bar=}}{{/each}\"\n\n     {{foo bar=}}{{/each}}{{/if}}\n     ^"}
  ]

  test "a syntax error inside blocks is reported where it is, on the line Handlebars.js reports" do
    expected = HandlebarsJS.render_many(for {template, _message} <- @nested, do: {template, %{}})

    for {{template, message}, js_result} <- Enum.zip(@nested, expected) do
      assert {:error, js_message} = js_result
      assert {:error, error} = Braces.Handlebars.parse(template)
      assert error.message == message
      assert js_message =~ "Parse error on line #{error.line}:"
    end
  end

  @misplaced [
    {"{{#if a}}\nx\n{{else}}\ny\n{{else}}\nz\n{{/if}}", 5, 0},
    {"{{#if a}}\nx\n{{else}}\ny\n{{^}}\nz\n{{/if}}", 5, 0},
    {"{{#if a}}\nx\n{{else}}\ny\n{{else if b}}\nz\n{{/if}}", 5, 0},
    {"{{#if a}}x{{else if b}}y{{else}}z{{else if c}}w{{/if}}", 1, 33},
    {"{{^a}}\nx\n{{else if b}}\nz\n{{/a}}", 3, 0},
    {"{{^a}}x{{else}}y{{else}}z{{/a}}", 1, 16},
    {"{{#> p}}\nx\n{{else}}\nz\n{{/p}}", 3, 0},
    {"{{#if a}}\n{{#each b}}\n{{else}}{{else}}{{/each}}", 3, 8}
  ]

  test "an else that its block can't have is reported where it is, on Handlebars.js's line" do
    expected =
      HandlebarsJS.render_many(for {template, _line, _column} <- @misplaced, do: {template, %{}})

    for {{template, line, column}, js_result} <- Enum.zip(@misplaced, expected) do
      assert {:error, js_message} = js_result
      assert js_message =~ "Parse error on line #{line}:"
      assert {:error, error} = Braces.Handlebars.parse(template)
      assert {error.line, error.column} == {line, column}
      assert error.description =~ "Parse error on line #{line}, column #{column}: unexpected \"{{"
    end
  end

  @mismatched [
    {"{{#if a}}\n{{#each b}}\nx\n{{/if}}", "each doesn't match if - 2:3"},
    {"{{#if a}}\n{{#each b}}\n{{else}}{{/if}}{{else}}{{/each}}", "each doesn't match if - 2:3"},
    {"{{#if a}}{{/each}} {{#if b}}", "if doesn't match each - 1:3"},
    {"{{#a}}{{#b}}{{/c}}{{/a}} {{foo bar=}}", "b doesn't match c - 1:9"},
    {"{{#a}}{{#b}}{{/b}}{{/c}} {{foo bar=}}", "a doesn't match c - 1:3"},
    {"{{#if a}}{{else if b}}{{#c}}{{/if}}", "c doesn't match if - 1:25"},
    {"{{#> p}}\n{{#if a}}{{/p}}", "if doesn't match p - 2:3"},
    {"{{#> p}}{{#> q}}{{/p}}", "q doesn't match p - 1:13"},
    {"{{#a}}{{a.this}}{{/a}}{{#b}}", "Invalid path: a.this - 1:8"},
    {"{{#*inline \"x\"}}a{{else}}b{{/inline}} {{#if}}", "Unexpected inverse block on decorator"}
  ]

  test "a block error before a syntax error is reported first, as Handlebars.js does" do
    expected =
      HandlebarsJS.render_many(for {template, _description} <- @mismatched, do: {template, %{}})

    for {{template, description}, js_result} <- Enum.zip(@mismatched, expected) do
      assert {:error, ^description} = js_result
      assert {:error, error} = Braces.Handlebars.parse(template)
      assert error.description == description
    end

    assert {:error, error} = Braces.Handlebars.parse("{{#if a}}\n{{#each b}}\nx\n{{/if}}")
    assert error.message == "each doesn't match if - 2:3\n\n    {{#each b}}\n       ^"
  end

  @unterminated_comments [
    "{{!-- x }}",
    "a {{!-- TODO }} b",
    "{{~!-- x ~}}",
    "{{!-- a --}} {{!-- b }}"
  ]

  test "a {{!-- comment needs its --}}, as in Handlebars.js" do
    expected =
      HandlebarsJS.render_many(for template <- @unterminated_comments, do: {template, %{}})

    for {template, js_result} <- Enum.zip(@unterminated_comments, expected) do
      assert {:error, "Lexical error on line 1. Unrecognized text." <> _} = js_result
      assert {:error, error} = Braces.Handlebars.parse(template)
      assert binary_part(template, error.column, 4) in ["{{!-", "{{~!"]
    end

    assert {:error, error} = Braces.Handlebars.parse("{{#if a}}\n  {{!-- x }}\n{{/if}}")
    assert {error.line, error.column} == {2, 2}

    for template <- ["{{!-- x --}}", "{{!--}}", "{{!---}}", "{{!-- a }} --}}", "{{!- x }}"] do
      assert {:ok, _template} = Braces.Handlebars.parse(template)
    end
  end

  test "the caret counts wide characters as two columns" do
    assert {:error, error} = Braces.Handlebars.parse("🎉中{{foo bar=}}")
    assert error.message =~ "\n\n    🎉中{{foo bar=}}\n        ^"

    assert {:error, error} = Braces.Handlebars.parse("é\t{{foo bar=}}")
    assert error.message =~ "\n\n    é\t{{foo bar=}}\n     \t^"
  end

  test "a closing tag or else with no block is reported where it is" do
    assert {:error, %{line: 2, column: 1}} = Braces.Handlebars.parse("a\n {{/if}}")
    assert {:error, %{line: 1, column: 2}} = Braces.Handlebars.parse("a {{else}} b")
  end

  test "an unclosed block is reported at the end of the template" do
    assert {:error, %{line: 2, column: 1}} = Braces.Handlebars.parse("{{#if a}}\nx")
  end
end
