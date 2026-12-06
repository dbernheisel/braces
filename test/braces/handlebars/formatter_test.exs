defmodule Braces.FormatterTest do
  use ExUnit.Case, async: true

  alias Braces.Formatter
  alias Braces.ASTCase

  @corpus "test/fixtures/handlebars_js_corpus.json"
  @external_resource @corpus

  defp format(source), do: Formatter.format(source, language: :handlebars)

  test "features: .hbs and .handlebars files and the ~HBS sigil" do
    features = Formatter.features([])
    assert :HBS in features[:sigils]
    assert ".hbs" in features[:extensions]
    assert ".handlebars" in features[:extensions]
  end

  test "formats the inside of tags" do
    assert format(~s({{ name }} {{  money  total  currency = "EUR" }} {{& raw}} {{{ b }}})) ==
             ~s({{name}} {{money total currency="EUR"}} {{{raw}}} {{{b}}})

    assert format("{{#each items as | item i |}}{{ item }}{{ else }}{{/each}}") ==
             "{{#each items as |item i|}}{{item}}{{else}}{{/each}}"

    assert format("{{#if  a }}{{ else if  b }}{{/if}}{{^ x }}{{/ x }}") ==
             "{{#if a}}{{else if b}}{{/if}}{{^x}}{{/x}}"

    assert format("{{>  card  user  title=t }}{{#>  layout }}x{{/layout}}") ==
             "{{> card user title=t}}{{#> layout}}x{{/layout}}"

    assert format("{{~ name ~}}") == "{{~name~}}"
  end

  test "keeps the text between tags, and comments, as they're written" do
    source = "  {{#if  a }}\n    {{!-- é 🎉 --}}\n\t{{! short }}  {{ else }}\n  y  \n  {{/if}}\n"

    assert format(source) ==
             "  {{#if a}}\n    {{!-- é 🎉 --}}\n\t{{! short }}  {{else}}\n  y  \n  {{/if}}\n"

    assert format("🎉 {{ x }} {{!-- a }} b --}} {{~!-- strip --~}} {{ y }}") ==
             "🎉 {{x}} {{!-- a }} b --}} {{~!-- strip --~}} {{y}}"

    assert format("{{{{raw}}}} {{ x }} {{{{/raw}}}}") == "{{{{raw}}}} {{ x }} {{{{/raw}}}}"
    assert format("\\{{ x }} {{ y }}") == "\\{{ x }} {{y}}"
  end

  test "a template that doesn't parse raises its ParseError" do
    assert_raise Braces.ParseError, ~r/Parse error/, fn -> format("{{#if a}}") end
  end

  test "every template of the Handlebars.js corpus formats to the same template, once" do
    for %{"template" => template} <-
          @corpus |> File.read!() |> JSON.decode!() |> Map.fetch!("parses"),
        match?({:ok, _ast}, Braces.HandlebarsParserFixture.parse(template)) do
      formatted = format(template)

      assert ASTCase.comparable(Braces.HandlebarsParserFixture.processed!(formatted)) ==
               ASTCase.comparable(Braces.HandlebarsParserFixture.processed!(template)),
             "#{inspect(template)} formats to #{inspect(formatted)}"

      assert format(formatted) == formatted, "#{inspect(template)} isn't formatted in one pass"
    end
  end
end
