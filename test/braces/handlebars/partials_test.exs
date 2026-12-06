defmodule Braces.PartialsTest do
  use ExUnit.Case, async: true

  import Braces.RenderCase

  defp render(template, data, opts) do
    Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(template), data, opts)
  end

  test "partials render with the context, a context argument, or a hash, as in Handlebars.js" do
    people = %{"title" => "T", "people" => [%{"name" => "Ada"}, %{"name" => "<B>"}]}
    person = %{"person" => "{{name}} of {{title}}|{{../title}}|{{@root.title}}|{{@index}};"}

    assert_renders_like_js([
      {"{{#each people}}{{> person}}{{/each}}", people, partials: person},
      {"{{> person people.[0]}}", people, partials: person},
      {"{{> person people.[1] title=\"x\"}}", people, partials: person},
      {"{{#each people}}{{> person title=../title}}{{/each}}", people, partials: person},
      {"{{> p x=1}}", ["a"], partials: %{"p" => "{{x}}{{this.[0]}}{{length}}"}},
      {"{{> p x=1}}", "str", partials: %{"p" => "{{x}}{{this.[0]}}"}},
      {"{{> p missing}}", %{}, partials: %{"p" => "{{a}} Empty"}},
      {"{{#each people as |p|}}{{> q}}{{/each}}", people, partials: %{"q" => "[{{p}}]"}},
      {"{{> shared/a.b}} {{> [x y]}} {{> 'z'}}", %{"n" => 1},
       partials: %{"shared/a.b" => "{{n}}", "x y" => "{{n}}{{n}}", "z" => "z"}}
    ])
  end

  test "dynamic partials name the partial with a subexpression" do
    which = {"function(o) { return this.kind; }", fn options -> options.this["kind"] end}

    assert_renders_like_js([
      {"{{#each items}}{{> (which) }}{{/each}}",
       %{"items" => [%{"kind" => "a"}, %{"kind" => "b"}]},
       partials: %{"a" => "A", "b" => "B"}, helpers: %{"which" => which}},
      {"{{> (lookup . 'kind')}}", %{"kind" => "a"}, partials: %{"a" => "A"}},
      {"{{> (lookup . 'kind')}}", %{"kind" => 0}, partials: %{"undefined" => "u"}},
      {"{{> (lookup . 'kind')}}", %{"kind" => "nope"}, partials: %{}}
    ])
  end

  test "standalone partials indent each line of what they render, as in Handlebars.js" do
    assert_renders_like_js([
      {"  {{> p}}\n", %{"a" => "<"}, partials: %{"p" => "1\n{{a}}\n\n3\n"}},
      {"  {{> p}}\n", %{"a" => "x\ny"}, partials: %{"p" => "{{a}}|{{> q}}\n", "q" => "m\nn\n"}},
      {"a\n  {{> p}}\nb", %{}, partials: %{"p" => "  {{> q}}\n", "q" => "1\n2\n"}},
      {"\t{{> p}}\r\n", %{}, partials: %{"p" => "1\r\n2"}},
      {"x {{> p}}\n", %{}, partials: %{"p" => "1\n2\n"}},
      {"{{#each l}}\n  {{> p}}\n{{/each}}", %{"l" => [1, 2]}, partials: %{"p" => "{{this}}\n"}},
      {"{{#> p}}B{{/p}}", %{}, partials: %{"p" => "  {{> @partial-block}}\nz"}},
      {"{{#> p}}B\nC{{/p}}", %{}, partials: %{"p" => "  {{> @partial-block}}\nz"}},
      {"  {{> p}}\n", %{}, partials: %{"p" => ""}}
    ])
  end

  test "partial blocks render the partial, with @partial-block, or their block when there's no partial" do
    layout = "<main>{{> @partial-block}}</main>"

    assert_renders_like_js([
      {"{{#> layout}}Hi {{name}}{{/layout}}", %{"name" => "Ada"},
       partials: %{"layout" => layout}},
      {"{{#> missing}}Hi {{name}}{{/missing}}", %{"name" => "Ada"}, partials: %{}},
      {"{{#> layout}}{{#> layout}}in{{/layout}}{{/layout}}", %{},
       partials: %{"layout" => layout}},
      {"{{#with a as |me|}}{{#> p}}{{me.v}}{{../x}}{{/p}}{{/with}}",
       %{"x" => "X", "a" => %{"v" => "V"}},
       partials: %{"p" => "{{#with b}}{{> @partial-block}}{{/with}}"}},
      {"{{#> p}}{{@index}}{{this}}{{/p}}", %{},
       partials: %{"p" => "{{#each l}}{{> @partial-block}}{{/each}}"}},
      {"{{#> outer}}{{v}}{{/outer}}", %{"v" => "V"},
       partials: %{
         "outer" =>
           "<o>{{#> inner}}<ob>{{> @partial-block}}</ob>{{/inner}}{{> @partial-block}}</o>",
         "inner" => "<i>{{> @partial-block}}</i>"
       }},
      {"{{#if @partial-block}}yes{{else}}no{{/if}} {{> p}}", %{},
       partials: %{"p" => "{{#if @partial-block}}yes{{else}}no{{/if}}"}},
      {"{{> @partial-block}}", %{}, partials: %{}}
    ])
  end

  test "inline partials are defined for the block they're in, before it renders, as in Handlebars.js" do
    assert_renders_like_js([
      {~s({{> q}}{{#*inline "q"}}late{{/inline}}), %{}, []},
      {~s({{#if t}}{{#*inline "q"}}in-if{{/inline}}{{/if}}{{> q}}), %{"t" => true}, []},
      {~s({{#with a}}{{#*inline "q"}}{{../x}}-{{x}}{{/inline}}{{/with}}{{#with a}}{{> q}}{{/with}}),
       %{"x" => "top", "a" => %{"x" => "inner"}}, []},
      {~s({{#with a}}{{#*inline "q"}}<{{../x}}-{{x}}>{{/inline}}{{> q}}{{#with b}}{{> q}}{{/with}}{{/with}}),
       %{"x" => "top", "a" => %{"x" => "inner", "b" => %{"x" => "deep"}}}, []},
      {~s({{#*inline "q"}}<{{../x}}|{{x}}>{{/inline}}{{#with a}}{{> q}}{{/with}}),
       %{"x" => "top", "a" => %{"x" => "inner"}}, []},
      {~s({{#*inline "q"}}inline{{/inline}}{{> q}} {{> p}}), %{},
       partials: %{"q" => "registered", "p" => "{{> q}}"}},
      {~s({{#> layout}}{{#*inline "body"}}B {{n}}{{/inline}}{{/layout}}), %{"n" => 1},
       partials: %{"layout" => "<{{> body}}>"}}
    ])
  end

  test "partials take strict from the template, and helpers" do
    shout =
      {"function(s) { return s.toUpperCase(); }", fn text, _options -> String.upcase(text) end}

    assert_renders_like_js([
      {"{{> p}}", %{}, strict: true, partials: %{"p" => "a {{x.y.z}}"}},
      {"{{> p}}", %{"x" => 1}, strict: true, partials: %{"p" => "a {{y}}"}},
      {"{{> p}}", %{"n" => "a"}, partials: %{"p" => "{{shout n}}"}, helpers: %{"shout" => shout}}
    ])
  end

  test "partials can be source, compiled templates or parsed IR, under string or atom names" do
    partials = %{
      source: "1{{n}}",
      template: Braces.Handlebars.compile!("2{{n}}"),
      ir: Braces.Handlebars.parse!("3{{n}}")
    }

    assert render("{{> source}}{{> template}}{{> ir}}", %{"n" => "."}, partials: partials) ==
             {:ok, "1.2.3."}
  end

  test "an error in a partial gives its line in the partial, and the partial's name" do
    assert {:error, error} =
             render("a\n  {{> p}}", %{}, partials: %{"p" => "x\n {{y z}}"})

    assert {error.description, error.line, error.column, error.partial} ==
             {~s(Missing helper: "y"), 2, 1, "p"}

    assert error.message == ~s(Missing helper: "y" - 2:1 in partial p\n\n     {{y z}}\n     ^)

    assert {:error, error} =
             render("{{#> p}}\n{{y z}}{{/p}}", %{}, partials: %{"p" => "{{> @partial-block}}"})

    assert {error.line, error.column, error.partial} == {2, 0, nil}

    assert {:error, error} =
             render(~s({{#*inline "q"}}\n{{y z}}{{/inline}}{{> p}}), %{},
               partials: %{"p" => "{{> q}}"}
             )

    assert {error.line, error.column, error.partial} == {2, 0, nil}
  end

  test "a partial that doesn't parse is an error when it's rendered" do
    assert {:ok, "x"} = render("x", %{}, partials: %{"p" => "{{#if}}"})

    assert {:error, error} = render("{{> p}}", %{}, partials: %{"p" => "{{#if}}"})
    assert error.description =~ ~r/\AThe partial p doesn't parse: Parse error on line 1/
  end

  test "missing partials are RenderErrors at their position" do
    assert {:error, error} = render("a\n {{> footer}}", %{}, [])

    assert {error.description, error.line, error.column} ==
             {"The partial footer could not be found", 2, 1}
  end
end
