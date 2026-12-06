defmodule Braces.HelpersTest do
  use ExUnit.Case, async: true

  import Braces.RenderCase

  alias Braces.Handlebars.Helpers
  alias Braces.{EchoHelpers, EmailHelpers, MissingHelpers}

  doctest Braces.Handlebars.Helpers
  doctest Braces.Handlebars.ConversionHelpers

  defp render(template, data, opts) do
    Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(template), data, opts)
  end

  describe "custom helpers" do
    test "take the template's arguments, then the options, as Handlebars.js helpers do" do
      echo = %{"echo" => {EchoHelpers.js(), EchoHelpers}}

      assert_renders_like_js([
        {"{{{echo}}}", %{"a" => 1}, helpers: echo},
        {~s({{{echo "x" 1 true null}}}), %{}, helpers: echo},
        {~s({{{echo a b.c k=1 s="t" p=a}}}), %{"a" => "A", "b" => %{"c" => [1, 2]}},
         helpers: echo},
        {~s[{{{echo (echo a) k=(echo)}}}], %{"a" => "A"}, helpers: echo},
        {"{{#each l}}{{{echo this}}}{{/each}}", %{"l" => [1]}, helpers: echo},
        {"{{#echo}}x{{/echo}}", %{}, helpers: echo}
      ])
    end

    test "what they return is escaped in {{helper}}, unless safe, and written as it is in {{{helper}}}" do
      html = {"function() { return '<b>&</b>'; }", fn _options -> "<b>&</b>" end}

      safe =
        {"function() { return new Handlebars.SafeString('<b>&</b>'); }",
         fn _options -> Braces.Handlebars.safe("<b>&</b>") end}

      values =
        {"function(v) { return v; }", fn value, _options -> value end}

      assert_renders_like_js([
        {"{{html}} {{{html}}} {{safe}} {{&html}}", %{},
         helpers: %{"html" => html, "safe" => safe}},
        {"{{v 1.5}} {{v true}} {{v null}} {{v list}} {{v map}}",
         %{"list" => [1, nil, "a"], "map" => %{"a" => 1}}, helpers: %{"v" => values}}
      ])
    end

    test "block helpers render their block and else block with a context" do
      list =
        {"function(items, options) { if (!items.length) return options.inverse(this); return '<ul>' + items.map(function(i) { return '<li>' + options.fn(i) + '</li>'; }).join('') + '</ul>'; }",
         fn
           [], options ->
             options.inverse.(options.this)

           items, options ->
             "<ul>#{Enum.map_join(items, &"<li>#{options.fn.(&1)}</li>")}</ul>"
         end}

      noelse =
        {"function(options) { return '[' + options.inverse(this) + ']'; }",
         &"[#{&1.inverse.(&1.this)}]"}

      assert_renders_like_js([
        {"{{#list people}}{{name}} & {{../title}}{{else}}None for {{title}}{{/list}}",
         %{"title" => "<T>", "people" => [%{"name" => "Ada"}, %{"name" => "<B>"}]},
         helpers: %{"list" => list}},
        {"{{#list people}}{{name}}{{else}}None for {{title}}{{/list}}",
         %{"title" => "<T>", "people" => []}, helpers: %{"list" => list}},
        {"{{#noelse}}x{{/noelse}}", %{}, helpers: %{"noelse" => noelse}}
      ])
    end

    test "render_block/3 adds @ variables and block params" do
      times =
        {"function(n, options) { var out = ''; for (var i = 0; i < n; i++) { var data = Handlebars.createFrame(options.data); data.index = i; out += options.fn(this, { data: data, blockParams: [i * 10] }); } return out; }",
         fn count, options ->
           Enum.map_join(0..(count - 1)//1, fn index ->
             Helpers.render_block(options, options.this,
               data: %{"index" => index},
               block_params: [index * 10]
             )
           end)
         end}

      assert_renders_like_js([
        {"{{#times 3 as |t|}}{{@index}}:{{t}}:{{@root.x}}:{{x}} {{/times}}", %{"x" => "X"},
         helpers: %{"times" => times}},
        {"{{#each items}}{{#times 2}}{{@index}}{{@../index}}{{/times}}{{/each}}",
         %{"items" => [1, 2]}, helpers: %{"times" => times}}
      ])
    end

    test "take the place of built-in helpers and values of the same name, and give way to block params" do
      loud = {"function(options) { return 'LOUD'; }", fn _options -> "LOUD" end}
      shout_if = {"function(c, options) { return 'IF ' + c; }", fn c, _options -> "IF #{c}" end}

      assert_renders_like_js([
        {"{{loud}} {{this.loud}} {{#each items as |loud|}}{{loud}}{{/each}}",
         %{"loud" => "quiet", "items" => [1]}, helpers: %{"loud" => loud}},
        {"{{#if a}}x{{/if}}", %{"a" => 1}, helpers: %{"if" => shout_if}},
        {"{{loud}}", %{}, strict: true, helpers: %{"loud" => loud}}
      ])
    end

    test "helperMissing and blockHelperMissing are called as in Handlebars.js" do
      hooks = Map.new(MissingHelpers.js(), fn {name, js} -> {name, {js, MissingHelpers}} end)

      missing = %{
        "helperMissing" => {"function(o) { return 'HM(' + o.name + ')'; }", &"HM(#{&1.name})"}
      }

      template =
        "{{foo}} {{foo 1}} {{#foo}}x{{/foo}} {{#foo 1}}x{{/foo}} {{bar.baz}} {{#bar.baz}}x{{/bar.baz}}"

      assert_renders_like_js([
        {template, %{}, helpers: hooks},
        {template, %{"foo" => "F", "bar" => %{"baz" => true}}, helpers: hooks},
        {"{{#foo}}x{{else}}y{{/foo}}", %{}, helpers: missing},
        {"{{#foo}}x{{else}}y{{/foo}}", %{"foo" => []}, helpers: missing},
        {"{{foo}} {{#foo}}x{{else}}y{{/foo}}", %{}, helpers: %{}},
        {"{{foo 1}}", %{}, helpers: %{}},
        {"{{helperMissing}}", %{}, helpers: hooks}
      ])
    end

    test "a data path called with arguments looks up the helper named @name, as Handlebars.js does" do
      helpers = %{
        "foo" => {"function() { return 'FOO'; }", fn _a, _options -> "FOO" end},
        "echo" => {EchoHelpers.js(), EchoHelpers}
      }

      hooks = Map.new(MissingHelpers.js(), fn {name, js} -> {name, {js, MissingHelpers}} end)

      assert_renders_like_js(
        for helpers <- [helpers, Map.merge(helpers, hooks)],
            template <- [
              "{{@foo 1}}",
              "{{@foo a=1}}",
              "{{echo (@foo 1)}}",
              "{{#@foo 1}}x{{/@foo}}"
            ] do
          {template, %{}, helpers: helpers}
        end
      )
    end

    test "a call whose path starts with a built-in's name calls the helper that overrides it, as Handlebars.js does" do
      helpers = %{
        "if" => {"function(c, options) { return 'IF ' + c; }", fn c, _options -> "IF #{c}" end},
        "echo" => {EchoHelpers.js(), EchoHelpers}
      }

      assert_renders_like_js(
        for template <- [
              "{{@if 1}}",
              "{{#@if a}}x{{/@if}}",
              "{{echo (@if 1)}}",
              "{{this.if 1}}",
              "{{#with a}}{{../if 1}}{{/with}}"
            ] do
          {template, %{"a" => 1}, helpers: helpers}
        end
      )
    end

    test "a module that uses Braces.Handlebars.Helpers gives its public functions as helpers" do
      template =
        ~s({{shout name}} {{#link url}}{{name}}{{/link}} {{join items=list}} {{join " | " items=list}})

      data = %{"name" => "ada", "url" => ~s(/a?b="c"), "list" => ["x", "y"]}

      assert render(template, data, helpers: EmailHelpers) ==
               {:ok, ~s(ADA <a href="/a?b&#x3D;&quot;c&quot;">ada</a> x, y x | y)}

      assert EmailHelpers.__braces_helpers__() == %{
               "shout" => :shout,
               "link" => :link,
               "join" => :join
             }
    end

    test "helpers: takes a list of modules and maps, later ones winning" do
      shout = fn text, _options -> "shout #{text}" end

      assert render("{{shout a}} {{join items=b}}", %{"a" => "x", "b" => [1]},
               helpers: [EmailHelpers, %{shout: shout}]
             ) == {:ok, "shout x 1"}
    end

    test "a helper called with a number of arguments it doesn't take is a RenderError" do
      assert {:error, error} = render("a {{shout}}", %{}, helpers: EmailHelpers)
      assert {error.description, error.column} == {~s(Helper "shout" can't take 0 arguments), 2}

      assert {:error, error} =
               render("{{f 1 2}}", %{}, helpers: %{"f" => fn _a, _options -> 1 end})

      assert error.description == ~s(Helper "f" can't take 2 arguments)
    end

    test "helpers that aren't functions or modules that don't use Braces.Handlebars.Helpers are ArgumentErrors" do
      assert_raise ArgumentError, ~r/helper "f" isn't a function/, fn ->
        render("x", %{}, helpers: %{"f" => "text"})
      end

      assert_raise ArgumentError, ~r/String doesn't use Braces.Handlebars.Helpers/, fn ->
        render("x", %{}, helpers: String)
      end
    end

    test "unknown helpers are RenderErrors at their position" do
      assert {:error, error} = render("a\n{{#each l}}{{shout name}}{{/each}}", %{"l" => [1]}, [])
      assert {error.description, error.line, error.column} == {~s(Missing helper: "shout"), 2, 11}
    end
  end

  test "escape/1 escapes as {{value}} does" do
    assert Braces.Handlebars.escape(~s(<a href='x'>`=&</a>)) ==
             "&lt;a href&#x3D;&#x27;x&#x27;&gt;&#x60;&#x3D;&amp;&lt;/a&gt;"

    assert Braces.Handlebars.escape(Braces.Handlebars.safe("<b>")) == "<b>"
    assert Braces.Handlebars.escape(nil) == ""
    assert Braces.Handlebars.escape(1.0) == "1"
  end
end
