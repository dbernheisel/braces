defmodule Handlebars.ParseErrorTest do
  use ExUnit.Case, async: true

  alias Handlebars.HandlebarsJS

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
      assert {:error, error} = Handlebars.parse(template)
      assert error.message == message
      assert js_message =~ "Parse error on line #{error.line}:"
    end
  end

  test "a closing tag or else with no block is reported where it is" do
    assert {:error, %{line: 2, column: 1}} = Handlebars.parse("a\n {{/if}}")
    assert {:error, %{line: 1, column: 2}} = Handlebars.parse("a {{else}} b")
  end

  test "an unclosed block is reported at the end of the template" do
    assert {:error, %{line: 2, column: 1}} = Handlebars.parse("{{#if a}}\nx")
  end
end
