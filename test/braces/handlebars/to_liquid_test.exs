defmodule Braces.ToLiquidTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  import Braces.LiquidCase

  @people [
    %{},
    %{"name" => "Ada", "last" => "Lovelace", "vip" => true, "count" => 3},
    %{"name" => "", "vip" => false, "count" => 0, "tags" => []},
    %{"name" => "<b>Tom & \"Jerry\"</b> `x` = 'y'", "count" => -1.5, "tags" => ["a", "<b>"]},
    %{"name" => "{{evil}} {% raw %}", "vip" => "yes", "count" => "0", "tags" => [1, [2, 3], nil]}
  ]

  @lists [
    %{"items" => []},
    %{"items" => nil, "name" => "outer"},
    %{
      "items" => [%{"name" => "<a>", "price" => 2}, %{"name" => "b", "price" => 0}],
      "name" => "o"
    },
    %{"items" => [%{"name" => "x", "tags" => ["new", "<sale>"]}, %{"tags" => []}, "str", 7]}
  ]

  describe "values" do
    test "are HTML-escaped as Handlebars escapes them, unless in triple braces" do
      assert_to_liquid("Hi {{name}}, {{{name}}} {{&name}}!", @people)
    end

    test "are written as JavaScript writes them" do
      assert_to_liquid(
        "[{{count}}] [{{tags}}] [{{vip}}] [{{missing}}] [{{name.length}}]",
        @people
      )
    end

    test "paths, numbers and odd names" do
      data = [
        %{
          "a" => %{"b" => %{"c" => "abc"}, "list" => ["zero", "one"], "with space" => "ws"},
          "empty" => "E",
          "it's" => "q",
          "dash-ed" => "d"
        }
      ]

      assert_to_liquid(
        "{{a.b.c}} {{a/b/c}} {{a.list.[1]}} {{a.[with space]}} {{[empty]}} {{[it's]}} {{dash-ed}} {{this.a.b.c}} {{./a.b.c}}",
        data
      )
    end

    test "text that looks like Liquid stays text" do
      assert_to_liquid("{{ x }} {% if %} {%raw%} {{!}}{ {x}} {{{x}}}{", [%{"x" => "X"}])

      assert_to_liquid(
        "a {% b %} {{x}}{ \\{{not}} {%",
        [%{"x" => "{{ y }}"}, %{"x" => "{%"}]
      )
    end
  end

  describe "blocks" do
    test "#if and #unless take Handlebars' falsy values: false, null, \"\", 0 and []" do
      values = [nil, false, true, "", "0", " ", 0, 0.0, 1, -1, [], [nil], [""], %{}, %{"a" => 1}]
      data = for value <- values, do: %{"x" => value}
      assert_to_liquid("{{#if x}}yes{{else}}no{{/if}}|{{#unless x}}U{{else}}E{{/unless}}", data)

      assert_to_liquid(
        "{{#if x}}yes{{/if}}{{#unless x}}no{{/unless}}|{{#if missing}}m{{/if}}",
        data
      )
    end

    test "else if chains" do
      data = for a <- [nil, true], b <- [0, 1], do: %{"a" => a, "b" => b}
      assert_to_liquid("{{#if a}}A{{else if b}}B{{else unless a}}U{{/if}}", data)
    end

    test "#each over lists, with else, @index, @first, @last, @key and block parameters" do
      assert_to_liquid(
        "{{#each items}}{{@index}}{{@key}}{{#if @first}}F{{/if}}{{#if @last}}L{{/if}}:{{name}}|{{else}}none{{/each}}",
        @lists
      )

      assert_to_liquid(
        "{{#each items as |item i|}}{{i}}={{item.name}}{{#each item.tags as |tag|}}[{{i}}{{tag}}{{@../index}}{{@index}}]{{/each}}{{/each}}",
        @lists
      )
    end

    test "#each changes the context, and ../ goes back" do
      assert_to_liquid(
        "{{#each items}}{{this.name}}/{{name}}/{{../name}}{{#each tags}}<{{this}}{{../name}}{{../../name}}{{@root.name}}>{{/each}}{{/each}}",
        @lists
      )
    end

    test "#with changes the context when its value isn't empty, and 0 isn't" do
      data = [
        %{"a" => %{"b" => "B"}, "name" => "N"},
        %{"a" => 0},
        %{"a" => ""},
        %{"a" => []},
        %{"a" => %{}},
        %{}
      ]

      assert_to_liquid("{{#with a}}[{{b}}{{../name}}]{{else}}none{{/with}}", data)
      assert_to_liquid("{{#with a as |x|}}{{x.b}}{{/with}}", data)
    end

    test "#with this keeps the context, so ../ goes where it would without it" do
      assert_to_liquid(
        "{{#each items}}{{#with this}}[{{../name}}{{name}}]{{/with}}{{#with this as |x|}}{{x.name}}{{/with}}{{/each}}",
        @lists
      )
    end

    test "whitespace in blocks is kept, though Shopify's Liquid removes it from blocks with no output" do
      data = [%{"a" => true, "l" => [1, 2]}, %{"a" => false, "l" => []}]

      assert_to_liquid(
        "{{#if a}} \n {{else}}\t{{/if}}|{{#each l}}  {{else}} {{/each}}|{{#if a}}{{#if a}} {{/if}}{{/if}}",
        data
      )
    end

    test "Handlebars' whitespace control is applied before converting" do
      assert_to_liquid(
        "<ul>\n  {{#each l}}\n  <li>{{this}}</li>\n  {{~/each}}\n</ul>\n{{#if a}}\nyes\n{{/if}}",
        [%{"a" => true, "l" => [1, 2]}]
      )
    end
  end

  describe "properties" do
    @texts [
      "",
      " ",
      "\n",
      "  \n",
      "x",
      "}",
      "{",
      "\\",
      "\\{{a}}",
      "{%",
      "{{!c}}",
      "a\n  ",
      "<b>&",
      "'`="
    ]
    @values [
      "{{a}}",
      "{{{raw}}}",
      "{{b}}",
      "{{m.a}}",
      "{{m.[b]}}",
      "{{~a~}}",
      "{{s.[0]}}",
      "{{s.length}}"
    ]
    @in_each ["{{this.a}}", "{{../a}}", "{{@index}}", "{{@first}}", "{{@last}}", "{{b}}"]

    property "converted Handlebars renders as Liquid as Handlebars.js renders it" do
      check all(
              templates <- list_of(template(), min_length: 1, max_length: 8),
              datasets <- list_of(data(), min_length: 1, max_length: 3),
              max_runs: 40
            ) do
        assert_to_liquid_many(Enum.map(templates, &{&1, datasets}))
      end
    end

    property "any text comes out of Liquid as it went into Handlebars" do
      check all(
              texts <- list_of(string(:utf8, max_length: 12), min_length: 1, max_length: 20),
              max_runs: 20
            ) do
        texts
        |> Enum.flat_map(fn text ->
          ir = %Braces.IR{language: :handlebars, body: [{:text, text}, output("a")]}

          try do
            [{Braces.Handlebars.Source.print(ir), [%{"a" => text}]}]
          rescue
            ArgumentError -> []
          end
        end)
        |> assert_to_liquid_many()
      end
    end

    defp output(name) do
      path = {:handlebars_path, %{parts: [name], data: false, depth: 0}}
      {:output, %{original: path, params: [], hash: nil, strip: nil}, true}
    end

    defp template do
      tree(leaf(@values), fn child ->
        one_of([
          map(list_of(child, max_length: 3), &Enum.join/1),
          block(child, "if", one_of([constant("a"), constant("b"), constant("m.a")])),
          block(child, "unless", constant("a")),
          block(child, "with", constant("m")),
          map({child, list_of(leaf(@in_each), max_length: 3)}, fn {body, extra} ->
            "{{#each l}}" <> Enum.join(extra) <> body <> "{{else}}none{{/each}}"
          end),
          map(list_of(member_of(["{{this}}", "{{@index}}", "-"]), max_length: 3), fn body ->
            "{{#each s}}" <> Enum.join(body) <> "{{/each}}"
          end)
        ])
      end)
    end

    defp block(child, helper, subject) do
      gen all(
            subject <- subject,
            body <- child,
            otherwise <- one_of([constant(nil), child]),
            open <- member_of(["{{#", "\n{{#", "{{~#"]),
            close <- member_of(["}}", "}}\n", "~}}"])
          ) do
        otherwise = if otherwise, do: "{{else}}" <> otherwise, else: ""
        open <> helper <> " " <> subject <> close <> body <> otherwise <> "{{/" <> helper <> "}}"
      end
    end

    defp leaf(values), do: one_of([member_of(@texts), member_of(values)])

    defp data do
      scalar =
        one_of([
          string(:utf8, max_length: 8),
          member_of(["A", "<b>&\"'`=", "{{x}}", "{% x %}", "", "0", " "]),
          integer(-3..3),
          member_of([1.5, -0.25]),
          boolean(),
          constant(nil)
        ])

      value = one_of([scalar, list_of(scalar, max_length: 3)])
      item = fixed_map(%{"a" => value, "b" => value})

      fixed_map(%{
        "a" => value,
        "b" => value,
        # Handlebars.js can add adjacent raw numbers. Braces and Liquid join them as text.
        "raw" => one_of([string(:utf8, max_length: 8), member_of(["<b>&", "", "0"])]),
        "m" => one_of([item, constant(%{}), constant(nil), constant(0)]),
        "l" => one_of([list_of(item, max_length: 3), constant(nil)]),
        "s" => one_of([list_of(scalar, max_length: 3), constant(nil)])
      })
    end
  end

  test "what can't be converted is an error with its line and column" do
    for {handlebars, description, line, column} <- [
          {"{{> footer this}}",
           "A partial with a context or arguments, or a dynamic name, isn't supported", 1, 0},
          {"a\n {{#> layout this}}x{{/layout}}",
           "A partial with a context or arguments, or a dynamic name, isn't supported", 2, 1},
          {"{{name key=1}}",
           "Liquid has no filter like Braces.Handlebars.ConversionHelpers' name", 1, 0},
          {"{{custom a}}",
           "Liquid has no filter like Braces.Handlebars.ConversionHelpers' custom", 1, 0},
          {"{{#upper}}x{{/upper}}",
           "Liquid can't tell a list from a map, as a Mustache section does", 1, 0},
          {"{{^x}}y{{/x}}", "Liquid can't tell a list from a map, as a Mustache section does", 1,
           0},
          {"{{{{raw}}}}{{x}}{{{{/raw}}}}", "Raw blocks aren't supported", 1, 0},
          {"{{#if a b}}x{{/if}}", "{{#if}} takes one value and no options", 1, 0},
          {"{{#if a includeZero=true}}x{{/if}}", "{{#if}} takes one value and no options", 1, 0},
          {"{{this}}", "The whole context, {{this}}, isn't supported", 1, 0},
          {"{{@index}}", "@index is only set inside {{#each}}", 1, 2},
          {"{{@partial-block}}", "@partial-block isn't supported", 1, 0},
          {"{{lookup}}", "{{lookup}} calls Handlebars' lookup helper", 1, 0},
          {"{{*decorator}}", "Decorators aren't supported", 1, 0},
          {"{{#if a}}x{{/if}}{{__joined_1}}",
           "Names like __joined_1 and __value_1 are reserved for the Liquid's own variables", 1,
           17},
          {"{{#each l}}{{../__value_1.x}}{{/each}}",
           "Names like __joined_1 and __value_1 are reserved for the Liquid's own variables", 1,
           11}
        ] do
      assert {:error, %Braces.ConversionError{} = error} =
               handlebars |> Braces.Handlebars.parse!() |> Braces.Handlebars.to_liquid()

      assert {error.description, error.line, error.column} == {description, line, column},
             handlebars
    end
  end

  test "Braces.Handlebars.ConversionHelpers helpers become Liquid's filters" do
    source =
      ~s<{{upper name}} {{add n 3}} {{join list "-"}} {{#if (eq n 2)}}two{{/if}}{{#if (gt n 1)}}big{{else}}small{{/if}}>

    liquid = source |> Braces.Handlebars.parse!() |> Braces.Handlebars.to_liquid!()

    for data <- [%{"name" => "ada", "n" => 2, "list" => ["b", "a"]}, %{"name" => "", "n" => 0}] do
      {:ok, expected} =
        Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), data,
          helpers: Braces.Handlebars.ConversionHelpers
        )

      assert Braces.LiquidCase.render_liquid(liquid, data) == {:ok, expected}
    end
  end

  test "to_liquid! raises" do
    assert_raise Braces.ConversionError,
                 "A partial with a context or arguments, or a dynamic name, isn't supported on line 1, column 0",
                 fn ->
                   "{{> p this}}" |> Braces.Handlebars.parse!() |> Braces.Handlebars.to_liquid!()
                 end
  end

  test "Liquid converted to Handlebars converts back to Liquid that renders the same" do
    liquid =
      "{% for item in items %}{% if item.price > 1 %}{{ item.name | upcase }}{% endif %}{% endfor %}"

    back =
      liquid
      |> Braces.Liquid.convert!(escape: false)
      |> Braces.Handlebars.parse!()
      |> Braces.Handlebars.to_liquid!()

    for data <- @lists, is_list(data["items"]), Enum.all?(data["items"], &is_map/1) do
      assert Braces.LiquidCase.render_liquid(back, data) ==
               Braces.LiquidCase.render_liquid(liquid, data)
    end
  end
end
