defmodule Braces.VariablesTest do
  use ExUnit.Case, async: true

  defp variables(source, opts \\ []),
    do: Braces.Handlebars.variables(Braces.Handlebars.compile!(source), opts)

  test "lists the deepest paths, sorted" do
    assert variables("{{user.name}} {{#if user}}{{user.email}}{{/if}} {{title}}") ==
             ["title", "user.email", "user.name"]
  end

  test "#each lists each element's paths with []" do
    assert variables("{{#each items}}{{this}}{{name}}{{../title}}{{@index}}{{@key}}{{/each}}") ==
             ["items[].name", "title"]

    assert variables("{{#each items}}{{this}}{{/each}}") == ["items[]"]

    assert variables(
             "{{#each a as |x|}}{{#each x.b as |y i|}}{{y.c}}{{i}}{{../d}}{{/each}}{{else}}{{e}}{{/each}}"
           ) == ["a[].b[].c", "a[].d", "e"]
  end

  test "#with, block params, ../, this and @root" do
    assert variables(
             "{{#with company as |c|}}{{name}}{{c.city}}{{../user}}{{this.id}}{{@root.z}}{{else}}{{none}}{{/with}}"
           ) == ["company.city", "company.id", "company.name", "none", "user", "z"]
  end

  test "conditions and else-if chains" do
    assert variables(
             "{{#if a}}{{b}}{{else if c}}{{d}}{{else}}{{e}}{{/if}}{{#unless f}}{{/unless}}"
           ) ==
             ["a", "b", "c", "d", "e", "f"]
  end

  test "helper names aren't listed, their arguments are" do
    helpers = %{"shout" => fn text, _options -> text end, "now" => fn _options -> "" end}

    assert variables(~s|{{shout name}} {{now}} {{#shout title x=(lookup . "y")}}{{z}}{{/shout}}|,
             helpers: helpers
           ) == ["name", "title", "y", "z"]

    assert variables("{{now}}") == ["now"]
    assert variables("{{other a b=c}}") == ["a", "c"]
  end

  test "lookup with a literal key reads that key" do
    assert variables(~s({{lookup user "first name"}} {{lookup items 0}} {{lookup user key}})) ==
             ["items.0", "key", "user.[first name]"]
  end

  test "sections read their block in the value's context" do
    assert variables("{{#people}}{{name}}{{/people}}{{^empty}}none{{/empty}}") ==
             ["empty", "people.name"]
  end

  test "partials are followed when given, in the context they're called with" do
    partials = %{
      "card" => Braces.Handlebars.compile!("{{name}} {{title}} {{@root.site}}"),
      "layout" => Braces.Handlebars.compile!("<h1>{{heading}}</h1>{{> @partial-block}}"),
      "self" => Braces.Handlebars.compile!("{{n}}{{> self}}")
    }

    assert variables("{{> card user title=headline}}", partials: partials) ==
             ["headline", "site", "user.name"]

    assert variables("{{#> layout}}{{body}}{{/layout}}", partials: partials) == [
             "body",
             "heading"
           ]

    assert variables("{{> self}}", partials: partials) == ["n"]
    assert variables("{{> card user}}") == ["user"]
  end

  test "inline partials are followed" do
    assert variables(~s({{#*inline "row"}}{{cell}}{{/inline}}{{#each rows}}{{> row}}{{/each}})) ==
             ["rows[].cell"]
  end

  test "takes an AST and a ~HBS template" do
    import Braces.Handlebars, only: :sigils
    assert Braces.Handlebars.variables(Braces.Handlebars.parse!("{{a.b}}")) == ["a.b"]
    assert Braces.Handlebars.variables(~HBS"{{a.b}}") == ["a.b"]
  end
end
