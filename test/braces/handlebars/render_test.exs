defmodule Braces.RenderTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  import ExUnit.CaptureLog
  import Braces.RenderCase
  import Braces.Handlebars, only: :sigils

  @data %{
    "a" => 1,
    "html" => ~s(<b class="x">'Tom' & `Jerry` =</b>),
    "none" => nil,
    "zero" => 0,
    "empty" => "",
    "yes" => true,
    "no" => false,
    "list" => [1, [2, nil], %{"q" => 1}, true, 1.5],
    "map" => %{"k" => "v", "10" => "ten", "9" => "nine", "b" => 2},
    "items" => [%{"name" => "A", "x" => 1}, %{"name" => "B"}],
    "nested" => %{"items" => [[1, 2], [3]]},
    "text" => "héllo😀",
    "whole" => 1.0,
    "huge" => 1.0e21,
    "tiny" => 1.0e-7,
    "negative" => -0.5
  }

  describe "renders as Handlebars.js" do
    test "values" do
      assert_renders_like_js(
        for template <- [
              "{{a}} {{html}} {{none}} {{zero}} {{empty}} {{yes}} {{no}}",
              "{{list}} {{map}} {{whole}} {{huge}} {{tiny}} {{negative}}",
              "{{{html}}} {{&html}} {{{list}}} {{{map}}}",
              "{{missing}} {{missing.deeper}} {{none.deeper}} {{a.deeper}}"
            ],
            do: {template, @data}
      )
    end

    test "paths" do
      assert_renders_like_js(
        for template <- [
              "{{text.length}} {{list.length}} {{list.[1]}} {{text.[0]}} {{map.[10]}}",
              "{{items.[0].name}} {{list.[1].[0]}} {{map.k}} {{map.[k]}}",
              "{{this.a}} {{./a}} {{[a]}} {{@root.a}}",
              "{{\"a\"}} {{'a'}} {{1}} {{true}} {{null}} {{undefined}}",
              "{{#with map}}{{k}} {{../a}} {{@root.a}} {{this.b}}{{/with}}",
              "{{#with html}}{{this}} {{.}} {{length}}{{/with}}",
              "{{this}} {{.}}"
            ],
            do: {template, @data}
      )
    end

    test "if, unless and with" do
      assert_renders_like_js(
        for template <- [
              "{{#if zero}}y{{else}}n{{/if}}{{#if zero includeZero=true}}y{{else}}n{{/if}}",
              "{{#if empty}}e{{else if none}}n{{else if list}}l{{else}}x{{/if}}",
              "{{#if map}}m{{/if}}{{#if items.[5]}}i{{/if}}{{#if no}}{{else}}f{{/if}}",
              "{{#unless none}}u{{/unless}}{{#unless a}}{{else}}A{{/unless}}",
              "{{#unless zero}}u{{/unless}}{{#unless zero includeZero=true}}u{{else}}U{{/unless}}",
              "{{#with zero}}w{{this}}{{else}}W{{/with}}{{#with empty}}w{{else}}W{{/with}}",
              "{{#with map as |m|}}{{m.k}}{{k}}{{/with}}{{#with none}}x{{else}}none{{/with}}",
              "{{#with a as |x y|}}{{x}}[{{y}}]{{/with}}",
              "{{#if a as |y|}}{{y}}{{/if}}"
            ],
            do: {template, @data}
      )
    end

    test "each" do
      assert_renders_like_js(
        for template <- [
              "{{#each items}}{{name}}:{{@index}}{{@first}}{{@last}}:{{../a}} {{/each}}",
              "{{#each map}}{{@key}}={{this}}({{@index}}{{@first}}{{@last}}) {{/each}}",
              "{{#each items as |item i|}}{{item.name}}{{i}}{{/each}}",
              "{{#each map as |value key|}}{{key}}:{{value}} {{/each}}",
              "{{#each items}}{{#each ../list}}[{{@../index}}/{{@index}}]{{/each}}{{/each}}",
              "{{#each nested.items}}{{#each this}}{{this}}{{../length}}{{/each}}{{/each}}",
              "{{#each items}}{{#with this}}{{../a}}{{/with}}{{#if x}}{{this.name}}{{/if}}{{/each}}",
              "{{#each list}}{{#if this}}[{{this}}]{{/if}}{{/each}}",
              "{{#each 'abc'}}x{{else}}s{{/each}}{{#each a}}x{{else}}n{{/each}}{{#each none}}x{{else}}0{{/each}}",
              "{{#each items as |if|}}{{if}}{{/each}}",
              "{{#each items}}{{@root.a}}{{@../root}}{{/each}}"
            ],
            do: {template, @data}
      )
    end

    test "objects decoded with decode_json/1 keep their order" do
      {:ok, data} =
        Braces.decode_json(~s"""
        {"o": {"b": 1, "10": "ten", "a": {"k": "v"}, "b": 2, "9": "nine", "01": [1]},
         "e": {}, "length": 3, "items": [{"z": 1, "y": 2}, {"y": 3}]}
        """)

      assert_renders_like_js(
        for template <- [
              "{{#each o}}{{@key}}={{this}}({{@index}}{{@first}}{{@last}}) {{/each}}",
              "{{#each o as |value key|}}{{key}}:{{value}} {{/each}}{{#each e}}x{{else}}none{{/each}}",
              "{{o}} {{{o}}} {{e}} {{o.b}} {{o.[10]}} {{o.a.k}} {{o.length}} {{length}}",
              "{{#if e}}E{{/if}}{{#with e}}W{{else}}w{{/with}}{{#e}}S{{/e}}{{^e}}s{{/e}}{{#o}}{{b}}{{a.k}}{{/o}}",
              "{{#with o.a}}{{k}}{{../length}}{{/with}}{{lookup o 'b'}}{{lookup o.a 'k'}}",
              "{{#each items}}{{#each this}}{{@key}}{{this}}{{../../length}}{{/each}};{{/each}}",
              "{{#> header o extra=1}}{{#each this}}{{@key}}{{/each}}{{/header}}",
              "{{#with o}}{{#with ../o}}{{../b}}{{/with}}{{/with}}"
            ],
            opts <- [[], [strict: true]],
            do: {template, data, opts}
      )

      assert_renders_like_js([{"{{o.missing}}", data, [strict: true]}])
    end

    test "sections, inverted sections and raw blocks" do
      assert_renders_like_js(
        for template <- [
              "{{#yes}}T{{/yes}}{{#no}}T{{else}}F{{/no}}{{#list}}[{{this}}]{{/list}}",
              "{{#map}}{{k}}{{/map}}{{#zero}}Z{{this}}{{/zero}}{{#empty}}E{{/empty}}",
              "{{^none}}N{{/none}}{{^zero}}Z{{/zero}}{{^list}}L{{/list}}{{^items.[9]}}9{{/items.[9]}}",
              "{{{{raw}}}}{{x}}{{{{/raw}}}}{{#with map}}{{{{yes}}}}{{b}}{{{{/yes}}}}{{/with}}"
            ],
            do: {template, Map.put(@data, "raw", true)}
      )
    end

    test "lookup" do
      assert_renders_like_js(
        for template <- [
              "{{lookup map 'k'}} {{lookup list 1}} {{lookup items 0}} {{lookup zero 'x'}}",
              "{{#each items}}{{lookup ../list @index}}{{/each}}",
              "{{#with (lookup items 1)}}{{name}}{{/with}}{{lookup map map.b}}",
              "{{lookup none}}"
            ],
            do: {template, @data}
      )
    end

    test "partial blocks with no partial render their block" do
      assert_renders_like_js(
        for template <- [
              "{{#> header}}Hi {{a}}{{/header}}",
              "{{#> header html}}{{length}}{{/header}}",
              "{{#> header map extra=1}}{{k}}{{extra}}{{/header}}",
              "{{#each items}}{{#> row}}{{@../index}}{{@index}}{{name}}{{/row}}{{/each}}"
            ],
            do: {template, @data}
      )
    end

    test "whitespace control and standalone tags" do
      assert_renders_like_js(
        for template <- [
              "a  {{~a~}}  b\n{{#if a}}\n  x\n{{/if}}\n",
              "{{#each items}}\n  {{name}}\n{{else}}\n  none\n{{/each}}\n{{! c }}\n",
              "  {{#with map~}}  {{k}}  {{~/with}}  "
            ],
            do: {template, @data}
      )
    end

    test "options" do
      assert_renders_like_js([
        {"{{html}}", @data, [no_escape: true]},
        {"{{@extra}} {{@root.a}} {{@_parent.extra}}", @data, [data: %{"extra" => "X"}]},
        {"{{@root}}", @data, [data: %{"root" => "R"}]}
      ])
    end

    test "errors" do
      assert_renders_like_js(
        for template <- [
              "{{if}}",
              "{{#if}}x{{/if}}",
              "{{#if a a}}x{{/if}}",
              "{{each}}",
              "{{#each}}x{{/each}}",
              "{{each list}}",
              "{{with a}}",
              "{{unless a}}",
              "{{lookup}}",
              "{{lookup map}}",
              "{{lookup map 'k' 'x'}}",
              "{{helperMissing}}",
              "{{#blockHelperMissing map}}{{k}}{{/blockHelperMissing}}",
              "{{missing a}}",
              "{{#missing a}}x{{/missing}}",
              "{{html a}}",
              "{{map.k a}}",
              "{{> footer}}",
              "{{> (lookup . 'name')}}",
              "{{* decorate}}",
              "{{#each items as |a|}}{{#if x as |b|}}{{b}}{{/if}}{{/each}}"
            ],
            do: {template, @data}
      )
    end

    test "strict" do
      assert_renders_like_js(
        for template <- [
              "{{missing}}",
              "{{a.b}}",
              "{{none.b}}",
              "{{missing.b}}",
              "{{html.length}}",
              "{{zero.b}}",
              "{{#if missing}}y{{/if}}",
              "{{#if missing.b}}y{{/if}}",
              "{{@missing}}",
              "{{@../missing}}",
              "{{#missing}}y{{/missing}}",
              "{{missing a}}",
              "{{#each items}}{{name}}{{/each}}",
              "{{#each items as |i|}}{{i.x}}{{/each}}",
              "{{map.k}} {{list.length}} {{list.[9]}}",
              "{{this}} {{../missing}}",
              "{{#with map}}{{../a}}{{../missing}}{{/with}}"
            ],
            do: {template, @data, [strict: true]}
      )
    end
  end

  describe "Elixir data" do
    test "keys are strings or atoms that exist" do
      template =
        Braces.Handlebars.compile!("{{name}} {{user.name}} {{#each items}}{{id}}{{/each}}")

      data = %{name: "Ana", user: %{"name" => "Bo"}, items: [%{id: 1}, %{"id" => 2}]}
      assert Braces.Handlebars.render_to_string(template, data) == {:ok, "Ana Bo 12"}
    end

    test "a string key wins over the same atom key" do
      template = Braces.Handlebars.compile!("{{name}}")

      assert Braces.Handlebars.render_to_string(template, %{:name => "atom", "name" => "string"}) ==
               {:ok, "string"}
    end

    test "rendering creates no atoms" do
      name = "handlebars_render_test_#{System.unique_integer([:positive])}"
      template = Braces.Handlebars.compile!("{{#{name}}}{{#each m}}{{@key}}{{/each}}")
      assert Braces.Handlebars.render_to_string(template, %{"m" => %{name => 1}}) == {:ok, name}
      assert_raise ArgumentError, fn -> String.to_existing_atom(name) end
    end

    test "structs: fields are looked up, and String.Chars writes them" do
      template =
        Braces.Handlebars.compile!("{{date}} {{date.year}} {{uri.host}} {{#each uri}}{{/each}}")

      data = %{"date" => ~D[2026-12-03], "uri" => URI.parse("https://example.com")}

      assert Braces.Handlebars.render_to_string(template, data) ==
               {:ok, "2026-12-03 2026 example.com "}
    end

    test "keys that are array indexes come first in #each over a map, in order, then the others sorted" do
      template = Braces.Handlebars.compile!("{{#each m}}{{@key}}{{#if @first}}!{{/if}} {{/each}}")
      data = %{"m" => %{"b" => 1, "10" => 1, "a" => 1, "9" => 1, "01" => 1, :c => 1}}
      assert Braces.Handlebars.render_to_string(template, data) == {:ok, "9! 10 01 a b c "}

      big = Map.new(1..40, &{"k#{&1}", &1})
      {:ok, rendered} = Braces.Handlebars.render_to_string(template, %{"m" => big})

      assert rendered ==
               big
               |> Map.keys()
               |> Enum.sort()
               |> Enum.map_join(" ", & &1)
               |> Kernel.<>(" ")
               |> String.replace_prefix("k1 ", "k1! ")
    end

    test "safe text isn't escaped" do
      template = Braces.Handlebars.compile!("{{a}} {{b}} {{c}}")
      data = %{"a" => Braces.Handlebars.safe(["<b>", "x"]), "b" => {:safe, "<i>"}, "c" => "<u>"}
      assert Braces.Handlebars.render_to_string(template, data) == {:ok, "<b>x <i> &lt;u&gt;"}
    end

    test "log writes to Logger at Handlebars.js's levels, leaving out debug as Handlebars.js does" do
      template =
        Braces.Handlebars.compile!(
          ~s({{log "hello" a}}{{log "quiet" level="debug"}}{{log "loud" level="error"}})
        )

      log =
        capture_log([level: :debug], fn ->
          assert Braces.Handlebars.render_to_string(template, %{"a" => 1}) == {:ok, ""}
        end)

      assert log =~ "[info] hello 1"
      refute log =~ "quiet"
      assert log =~ "[error] loud"
    end

    test "a string that isn't valid UTF-8 is a RenderError where its length or a character is read" do
      data = %{"v" => <<255, ?a>>}

      for {source, key, column} <- [{"x {{v.[0]}}", "0", 4}, {"x {{v.length}}", "length", 4}] do
        for template <- [
              Braces.Handlebars.compile!(source),
              Code.eval_string("import Braces.Handlebars, only: :sigils; ~HBS#{inspect(source)}")
              |> elem(0)
            ] do
          assert {:error, error} = Braces.Handlebars.render(template, data)

          assert {error.description, error.line, error.column} ==
                   {~s("#{key}" can't be read from a string that isn't valid UTF-8), 1, column}
        end
      end

      assert {:error, error} =
               Braces.Handlebars.render(Braces.Handlebars.compile!("{{lookup v 0}}"), data)

      assert error.description == ~s("0" can't be read from a string that isn't valid UTF-8)

      partials = %{"p" => Braces.Handlebars.compile!("{{x}}")}

      assert {:error, error} =
               Braces.Handlebars.render(Braces.Handlebars.compile!("{{> p v x=1}}"), data,
                 partials: partials
               )

      assert error.description == "A string that isn't valid UTF-8 can't take a partial's hash"

      log =
        capture_log(fn ->
          assert Braces.Handlebars.render_to_string(
                   Braces.Handlebars.compile!("{{v.x}}{{log v}}"),
                   data
                 ) ==
                   {:ok, ""}
        end)

      assert log =~ "\uFFFDa"
    end
  end

  describe "API" do
    test "render/3 takes a compiled template, a ~HBS template or parsed IR" do
      data = %{"name" => "Ana"}
      assert {:ok, iodata} = Braces.Handlebars.render(~HBS"Hi {{name}}", data)
      assert IO.iodata_to_binary(iodata) == "Hi Ana"

      assert Braces.Handlebars.render_to_string(Braces.Handlebars.parse!("Hi {{name}}"), data) ==
               {:ok, "Hi Ana"}

      assert IO.iodata_to_binary(
               Braces.Handlebars.render!(Braces.Handlebars.compile!("{{name}}"), data)
             ) ==
               "Ana"
    end

    test "errors give the position and the template's line with a caret" do
      template = Braces.Handlebars.compile!("Hi\n  {{#each items}}{{name.first}}{{/each}}")

      assert {:error, error} =
               Braces.Handlebars.render(template, %{"items" => [%{}]}, strict: true)

      assert {error.line, error.column} == {2, 19}
      assert error.description == ~s("first" not defined in undefined)

      assert error.message ==
               ~s("first" not defined in undefined - 2:19\n\n      {{#each items}}{{name.first}}{{/each}}\n                       ^)

      error =
        assert_raise Braces.RenderError, fn ->
          Braces.Handlebars.render!(template, %{"items" => [%{}]}, strict: true)
        end

      assert error.message =~ ~s("first" not defined)
    end

    test "parsed IR keeps source for render errors" do
      assert {:error, error} =
               Braces.Handlebars.render(Braces.Handlebars.parse!("{{x}}"), %{}, strict: true)

      assert error.message == ~s("x" not defined in data - 1:2\n\n    {{x}}\n      ^)
    end

    test "missing partials and unsupported decorators are errors at their position" do
      for {source, description, column} <- [
            {"a {{> footer}}", "The partial footer could not be found", 2},
            {"a {{* decorate}}", ~s(Missing decorator: "decorate"), 2},
            {"a {{> p a b}}", "Unsupported number of partial arguments: 2", 2}
          ] do
        assert {:error, error} = Braces.Handlebars.render(Braces.Handlebars.compile!(source), %{})
        assert {error.description, error.line, error.column} == {description, 1, column}
      end
    end

    test "unknown options are an ArgumentError" do
      assert_raise ArgumentError, fn ->
        Braces.Handlebars.render(Braces.Handlebars.compile!("x"), %{}, strct: true)
      end
    end
  end

  describe "properties" do
    @texts ["", " ", "\n", "a", "<b>&", "'`=", "  \n  "]
    @paths [
      "a",
      "b",
      "m.a",
      "m.[b]",
      "l.length",
      "l.[0]",
      "s.length",
      "missing",
      "this.a",
      "@root.a",
      "\"a\"",
      "1"
    ]
    @in_each [
      "this",
      "this.a",
      "../a",
      "@index",
      "@key",
      "@first",
      "@last",
      "@../index",
      "item",
      "key"
    ]

    property "templates render as in Handlebars.js" do
      check all(
              templates <- list_of(template(), min_length: 1, max_length: 8),
              datasets <- list_of(data(), min_length: 1, max_length: 3),
              opts <- member_of([[], [strict: true], [no_escape: true]]),
              max_runs: 40
            ) do
        assert_renders_like_js(
          for template <- templates, data <- datasets, do: {template, data, opts}
        )
      end
    end

    defp template do
      tree(leaf(@paths), fn child ->
        one_of([
          map(list_of(child, max_length: 3), &Enum.join/1),
          block(child, member_of(["if", "unless", "with"]), member_of(@paths)),
          block(child, constant("if"), map(member_of(@paths), &(&1 <> " includeZero=true"))),
          block(child, constant("each"), member_of(["l", "m", "s", "a", "missing"])),
          each_with_params(child),
          block(child, constant(""), member_of(["a", "l", "m", "missing"])),
          map({member_of(["a", "l", "m"]), child}, fn {path, body} ->
            "{{^#{path}}}" <> body <> "{{/#{path}}}"
          end),
          map({child, child, member_of(@paths)}, fn {body, otherwise, path} ->
            "{{#if #{path}}}" <> body <> "{{else if b}}" <> otherwise <> "{{/if}}"
          end),
          map(child, &("{{#with (lookup m \"a\")}}" <> &1 <> "{{/with}}"))
        ])
      end)
    end

    defp each_with_params(child) do
      gen all(
            body <- child,
            extra <- list_of(leaf(@in_each), max_length: 3),
            list <- member_of(["l", "m", "s"])
          ) do
        "{{#each #{list} as |item key|}}" <> Enum.join(extra) <> body <> "{{else}}none{{/each}}"
      end
    end

    defp block(child, helper, subject) do
      gen all(
            helper <- helper,
            subject <- subject,
            body <- child,
            otherwise <- one_of([constant(nil), child]),
            open <- member_of(["{{#", "\n{{#", "{{~#"]),
            close <- member_of(["}}", "}}\n", "~}}"])
          ) do
        {open_tag, close_tag} =
          if helper == "",
            do: {open <> subject <> close, "{{/" <> subject <> "}}"},
            else: {open <> helper <> " " <> subject <> close, "{{/" <> helper <> "}}"}

        otherwise = if otherwise, do: "{{else}}" <> otherwise, else: ""
        open_tag <> body <> otherwise <> close_tag
      end
    end

    defp leaf(paths) do
      one_of([
        member_of(@texts),
        map(member_of(paths), &("{{" <> &1 <> "}}")),
        map(member_of(paths), &("{{{" <> &1 <> "}}}")),
        map(member_of(paths), &("{{~" <> &1 <> "~}}")),
        constant("{{! comment }}"),
        constant("{{lookup l 0}}")
      ])
    end

    defp data do
      scalar =
        one_of([
          string(:printable, max_length: 6),
          member_of(["A", "<b>&\"'`=", "{{x}}", "", "0", " "]),
          integer(-3..3),
          member_of([1.5, -0.25, 1.0, 0.0]),
          boolean(),
          constant(nil)
        ])

      value = one_of([scalar, list_of(scalar, max_length: 3)])
      item = one_of([fixed_map(%{"a" => value, "b" => value}), ordered_object(value)])

      fixed_map(%{
        "a" => value,
        "b" => value,
        "m" => one_of([item, constant(%{}), constant(nil), constant(0)]),
        "l" => one_of([list_of(one_of([item, scalar]), max_length: 3), constant(nil)]),
        "s" => one_of([string(:printable, max_length: 4), list_of(scalar, max_length: 3)])
      })
      |> bind(fn data -> member_of([data, data |> Enum.to_list() |> Enum.reverse()]) end)
    end

    defp ordered_object(value) do
      gen all(
            keys <- list_of(member_of(["b", "a", "10", "2", "01", "c"]), min_length: 1),
            keys = Enum.uniq(keys),
            values <- list_of(value, length: length(keys))
          ) do
        Enum.zip(keys, values)
      end
    end
  end
end
