defmodule Braces.LiquidTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  import Braces.LiquidCase

  alias Braces.Liquid

  doctest Braces.Liquid

  @people [
    %{},
    %{"first_name" => "Ada", "last_name" => "Lovelace", "vip" => true, "count" => 3},
    %{"first_name" => "", "vip" => false, "count" => 0},
    %{"first_name" => "<b>Tom & \"Jerry\"</b>", "last_name" => "O'Neil = `x`", "count" => 12},
    %{"first_name" => "{{evil}}", "last_name" => "\\{{x}}", "vip" => "yes"}
  ]

  @lists [
    %{"items" => []},
    %{"items" => [%{"name" => "<a>", "price" => 2}, %{"name" => "b", "price" => 10}]},
    %{
      "items" => [
        %{"name" => "x", "price" => 1, "tags" => ["new", "<sale>"]},
        %{"name" => "y", "price" => 1, "tags" => []},
        %{"name" => "z", "price" => 5, "tags" => ["new"]}
      ]
    }
  ]

  describe "outputs" do
    test "variables, paths and filters" do
      assert_same("Hi {{ first_name }} {{last_name}}!", @people)
      assert_same("{{ first_name | upcase }} {{ last_name | downcase | capitalize }}", @people)

      assert_same("{{ user.name }} {{ user['name'] }} {{ list[0] }} {{ list.size }}", [
        %{},
        %{"user" => %{"name" => "<i>Ann</i>"}, "list" => ["a", "b"]}
      ])

      assert_same(~s({{ "a,b" | split: "," | join: " & " }} {{ 3 | plus: count }}), @people)
      assert_same(~s({{ first_name | truncate: 3, "" }} {{ count | at_least: 5 }}), @people)
      assert_same("{{ 'literal' }} {{ \"<b>\" }} {{ 1.5 }} {{ (1..3) | join }}", [%{}])
      assert_same("{% echo first_name | append: '!' %}", @people)
    end

    test "values are inserted as Liquid prints them, without HTML escaping" do
      assert_same("<p>{{ first_name }}</p>", @people)
    end

    test "escape filters stay Liquid's" do
      assert_same("{{ first_name | escape }} {{ last_name | url_encode }}", @people)
    end

    test "a brace right after an output stays text" do
      assert_same("<style>.a{color:{{ brand }}}</style>{{ brand }}}}", [%{"brand" => "red"}])
    end

    test "outputs named like Braces' helpers render their values" do
      liquid = "{{ if }}{{ unless }}{{ each }}{{ with }}{{ lookup }}{{ log }}{{ this }}"
      assert_same(liquid, [%{"with" => "w", "lookup" => "l", "log" => "g"}])
    end

    test "a when with several values that match renders once for each" do
      liquid =
        "{% case count %}{% when 3, 12 %}a{% when 3 or 3 %}<{{ first_name }}>{% else %}none{% else %}none again{% when 0 %}zero{% endcase %}"

      assert_same(liquid, @people)
    end

    test "what follows a second else or elsif is skipped, as LiquidJS skips it" do
      assert_same(
        "{% if vip %}vip{% else %}other{% elsif count > 1 %}{{ count }}{% endif %}",
        @people
      )

      assert_same("{% unless vip %}u{% else %}e{% else %}f{% endunless %}", @people)
    end

    test "an empty elsif right before else or endif is dropped, as LiquidJS drops it" do
      for liquid <- [
            "{% if vip %}{% elsif count > 1 %}{% else %}E{% endif %}",
            "{% if vip %}{% elsif count > 1 %}{%- else %}E{% endif %}",
            "{% if vip %}{% elsif count > 1 %} {% else %}E{% endif %}",
            "{% if vip %}{% elsif count > 1 %}{% elsif count > 1 %}x{% else %}E{% endif %}",
            "{% liquid\nif vip\nelsif count > 1\nelse\necho 'E'\nendif %}"
          ] do
        assert_same(liquid, @people)
      end
    end

    test "comment tags may have arguments" do
      assert_same("{% comment a b %}{{ x }}{% endcomment a b %}{{ first_name }}", @people)
    end

    test "the same output twice, and after it's assigned" do
      assert_same("{{ a }}{{ a }}{% assign a = 'z' %}{{ a }}", [%{"a" => "1"}])
    end
  end

  describe "default" do
    test "becomes an if, keeping the fallback in the template" do
      liquid = ~s(Hi {{ first_name | default: "there" }},)
      assert_same(liquid, @people)
    end

    test "after other filters, with single quotes, or with an empty fallback" do
      assert_same(~s({{ first_name | upcase | default: 'THERE' }}), @people)
      assert_same(~s({{ first_name | default: "" }}.), @people)
      assert_same(~s({{ vip | default: "<none>" }}), @people)
    end

    test "with a fallback that isn't a string, or other arguments, is a variable" do
      assert_same(
        ~s({{ count | default: 7 }} {{ vip | default: "no", allow_false: true }}),
        @people
      )

      assert_same(~s({{ first_name | default: last_name }}), @people)
    end

    test "a fallback with Handlebars syntax stays text" do
      assert_same(~s({{ first_name | default: "{{x}} \\\\" }}), @people)
    end
  end

  describe "conditions" do
    test "if, elsif, else and unless" do
      assert_same("{% if vip %}VIP{% endif %}", @people)

      assert_same(
        "{% if count > 2 %}many{% elsif count == 0 %}none{% else %}few{% endif %}",
        @people
      )

      assert_same("{% unless vip %}regular{% else %}vip{% endunless %}", @people)
      assert_same("{% unless vip %}a{% elsif count > 1 %}b{% endunless %}", @people)
    end

    test "comparisons, contains, and/or" do
      assert_same(
        ~s({% if first_name == "Ada" and count >= 3 or vip %}y{% endif %}{% if first_name contains "<" %}tag{% endif %}),
        @people
      )

      assert_same(
        "{% if first_name != blank %}named{% endif %}{% if items == empty %}e{% endif %}",
        @people
      )
    end

    test "Liquid's truthiness: empty strings and zero are true" do
      assert_same("{% if first_name %}set{% endif %}{% if count %}counted{% endif %}", @people)
    end

    test "case renders every matching when, and else when none matched before it" do
      liquid =
        "{% case count %}ignored{% when 0 %}zero{% when 3, 12 %}some{% when 3 %}three{% else %}other{% endcase %}"

      assert_same(liquid, @people)

      assert_same(
        "{% case first_name %}{% when 'Ada' or '' %}a{% else %}b{% when 'Ada' %}c{% endcase %}",
        @people
      )
    end

    test "nested blocks" do
      assert_same(
        "{% if vip %}{% if count > 1 %}{{ first_name }}{% else %}one{% endif %}{% elsif first_name %}{{ count }}{% endif %}",
        @people
      )
    end
  end

  describe "loops" do
    test "for with else, forloop and filters" do
      liquid = """
      <ul>
      {% for item in items %}
        <li>{{ forloop.index }}. {{ item.name | upcase }}{% if forloop.last %} (last){% endif %}</li>
      {% else %}
        <li>Nothing</li>
      {% endfor %}
      </ul>
      """

      assert_same(liquid, @lists)
    end

    test "limit, offset, reversed and ranges" do
      assert_same("{% for item in items limit: 1 offset: 1 %}{{ item.name }}{% endfor %}", @lists)
      assert_same("{% for item in items reversed %}{{ item.name }},{% endfor %}", @lists)
      assert_same("{% for i in (1..count) %}{{ i }}{% else %}-{% endfor %}", @people)
    end

    test "nested loops, parentloop and outer values" do
      liquid =
        "{% for item in items %}{{ greeting }}{% for tag in item.tags %}{{ forloop.parentloop.index }}{{ tag }}{% endfor %};{% endfor %}"

      assert_same(liquid, Enum.map(@lists, &Map.put(&1, "greeting", "<hi>")))
    end

    test "assign and capture inside loops" do
      liquid =
        "{% assign total = 0 %}{% for item in items %}{% assign total = total | plus: item.price %}{% capture line %}{{ item.name }}={{ total }}{% endcapture %}{{ line }} {% endfor %}{{ total }}"

      assert_same(liquid, @lists)
    end

    test "loops with break or continue" do
      liquid =
        "{% for item in items %}{% if item.price > 4 %}{% break %}{% endif %}{% if item.name == 'y' %}{% continue %}{% endif %}{{ item.name }}{% endfor %}!"

      assert_same(liquid, @lists)
    end

    test "a break or continue outside a loop ends the template" do
      for liquid <- [
            "Hi {{ first_name }}{% if vip %}!{% break %}{% endif %} and {{ last_name }}",
            "a{% liquid\nif vip\ncontinue\nendif\n%}b",
            "{% capture x %}a{% break %}b{% endcapture %}c{{ x }}"
          ] do
        assert_same(liquid, @people)
      end
    end
  end

  describe "stateful tags" do
    test "cycle, increment, decrement and tablerow" do
      for liquid <- [
            "{% for item in items %}{% cycle 'odd', 'even' %}{% cycle 'odd', 'even' %}{% cycle g: 'a', 'b' %} {% endfor %}",
            "{% increment n %}{% increment n %}{{ n }}{% decrement m %}{% decrement m %}{{ m }}",
            "{% tablerow item in items cols: 2 %}{{ item.name }}{{ tablerowloop.col }}{% endtablerow %}",
            "{% tablerow item in items limit: 1 offset: 1 %}{{ item.name }}{% endtablerow %}"
          ] do
        assert_same(liquid, @lists)
      end
    end
  end

  describe "LiquidJS's details" do
    @shop [
      %{
        "s" => "abc",
        "n" => nil,
        "arr" => [1, 2, 3, 4, 5],
        "target" => "kitchen",
        "products" => [
          %{"title" => "Vacuum", "type" => "living room", "meta" => %{"c" => %{"d" => 1}}},
          %{"title" => "Spatula", "type" => "kitchen", "meta" => %{"c" => %{"d" => 2}}},
          %{"title" => "Mug", "name" => %{"first" => "Bo"}}
        ]
      }
    ]

    test "key paths, where's targets, and string lengths and indexes" do
      for liquid <- [
            "{{ products | map: 'meta.c.d' | join: ',' }}|{{ products | where: 'meta[\"c\"].d', 2 | map: 'title' }}",
            "{{ products | sort: 'meta.c.d' | map: 'title' | join: ',' }}",
            "{{ products | where: 'type', nil | size }}|{{ products | where: 'type', missing | size }}|{{ products | where | size }}",
            "{{ s.length }}{{ s[1] }}{{ arr.length }}|{% if nil == blank %}a{% endif %}{% if blank == nil %}b{% endif %}"
          ] do
        assert_same(liquid, @shop)
      end
    end

    test "Jekyll's filters of an expression" do
      for liquid <- [
            "{{ products | where_exp: 'p', 'p.type == target' | map: 'title' | join }}",
            "{{ products | reject_exp: 'p', 'p.type' | map: 'title' | join }}",
            "{{ products | find_exp: 'p', 'p.type contains \"room\"' | json }}|{{ products | find_index_exp: 'p', 'p.title == \"Mug\"' }}",
            "{{ products | has_exp: 'p', 'p.meta.c.d > 1' }}|{{ arr | group_by_exp: 'i', 'i | modulo: 2' | json }}"
          ] do
        assert_same(liquid, @shop)
      end
    end

    test "other filters: round, truncatewords, json, group_by, slugify, number_of_words" do
      for liquid <- [
            "{{ 1.005 | round: 2 }}|{{ -9.075 | round: 2 }}|{{ 'one two three ' | truncatewords: 3 }}",
            "{{ products | group_by: 'type' | json: 2 }}",
            "{{ 'The _cönfig.yml file' | slugify }}|{{ 'The cönfig.yml' | slugify: 'latin' }}|{{ 'A b.c' | slugify: 'pretty', true }}",
            "{{ '你好hello世界world' | number_of_words: 'cjk' }}|{{ 'a b' | number_of_words: 'auto' }}",
            "{{ '2008-11-07T13:07:54Z' | date_to_string: 'ordinal', 'US' }}|{{ '2008-11-07T13:07:54Z' | date_to_long_string }}"
          ] do
        assert_same(liquid, @shop)
      end
    end

    test "cycle's groups, offset: continue, and a negative offset's limit" do
      for liquid <- [
            "{% cycle a: '1', '2' %}{% cycle a: '1', '2', '3' %}{% cycle a: '1' %}{% cycle a: '1' %}",
            "{% for i in arr limit: 2 %}{{ i }}{% endfor %}-{% for i in arr offset: continue limit: 2 %}{{ i }}{% endfor %}-{% for i in arr offset: continue %}{{ i }}{% endfor %}",
            "{% for i in arr offset: -1 limit: 2 %}{{ i }}{% endfor %}",
            "{% for i in arr %}{% if seen %}{{ i }}{% else %}{% assign seen = true %}{% endif %}{% endfor %}",
            "{% liquid\ncomment\ncomment\necho 'x'\nendcomment\nendcomment\necho 'y' %}{% echo %}"
          ] do
        assert_same(liquid, @shop)
      end
    end
  end

  test "ifchanged compares rendered output across tags in the same context" do
    source =
      "{% for item in items %}{% ifchanged %}{{ item }}{% endifchanged %}{% endfor %}" <>
        "{% ifchanged %}B{% endifchanged %}{% ifchanged %}A{% endifchanged %}"

    template = Liquid.compile!(source)

    for _ <- 1..2 do
      assert Liquid.render_to_string(template, %{"items" => ["A", "a", "B", "B"]}) ==
               {:ok, "AaBA"}
    end
  end

  test "render for binds each item and loop metadata in an isolated snippet" do
    source = "{% render 'card' for people as person, label: title %}"

    templates = %{
      "card" =>
        "{% assign count = count | default: 0 | plus: 1 %}" <>
          "{{ count }}. {{ forloop.index }}/{{ forloop.length }} {{ label }}:{{ person }}{{ secret }};"
    }

    data = %{"people" => ["Ada", "Bo"], "title" => "Name", "secret" => "hidden"}
    opts = [templates: templates]

    assert {:ok, expected} = Braces.LiquidJS.render(source, data, opts)
    assert expected == "1. 1/2 Name:Ada;2. 2/2 Name:Bo;"
    assert Liquid.render_to_string(source, data, opts) == {:ok, expected}
    assert Liquid.render_to_string(source, %{"people" => []}, opts) == {:ok, ""}
  end

  describe "the liquid tag" do
    test "a tag per line" do
      assert_same("{% liquid\n  assign x = first_name | upcase\n  echo x\n%}-{{ x }}", @people)
      assert_same("a{% if vip %} {% liquid assign y = 1 %} {% endif %}b", @people)

      assert_same(
        "{% for item in items %}{% liquid\nif item.price > 4\nbreak\nendif\n%}{{ item.name }}{% endfor %}",
        @lists
      )
    end
  end

  describe "text and whitespace" do
    test "whitespace control" do
      assert_same("a  {%- if vip -%}  b  {%- endif -%}  c {{- first_name -}} d", @people)

      assert_same(
        "a\n  {{- first_name }}\n{%- for i in items -%}\n {{ i.name }} \n{%- endfor %}",
        @lists
      )
    end

    test "blocks with only whitespace and tags that print nothing lose their whitespace" do
      assert_same("a{% if vip %}\n  {% assign x = 1 %}\n{% endif %}b", @people)

      assert_same(
        "a{% for i in items %}\n  {% comment %}x{% endcomment %}\n{% endfor %}b",
        @lists
      )

      assert_same("a{% if vip %}\n  {% else %}x{% endif %}b", @people)
      assert_same("a{% case count %}  {% when 3 %} \n {% endcase %}b", @people)
    end

    test "blocks on their own lines keep their lines" do
      liquid = "Hi\n{% if vip %}\n  VIP\n{% else %}\n  Guest\n{% endif %}\nBye\n"
      assert_same(liquid, @people)
    end

    test "text that looks like other languages' tags stays text" do
      assert_same(
        "{% raw %}{{ name }} {{{x}}} {{{{raw}}}} \\{{a}} \\\\{{b}} {{!c}}{% endraw %}",
        [%{}]
      )

      assert_same("a\\{{ first_name }}b{\\{{ last_name }}{ {{ count }}", @people)
      assert_same("{% if vip %}}x{% endif %}}{{ first_name }}}", @people)
      assert_same("end with a backslash \\", @people)
    end

    test "comments, docs and raw" do
      assert_same(
        "a{% comment %}{{ x }}{% if %}{% endcomment %}b{% # note %}ce{%- raw -%} {{f}} {%- endraw -%} g",
        [%{}]
      )

      # LiquidJS has no doc tag; Shopify's Liquid writes nothing for it.
      assert Liquid.render_to_string("c{% doc %}d{% enddoc %}e", %{}) == {:ok, "ce"}
    end

    test "unicode" do
      assert_same("Grüße, {{ first_name | upcase }} — 🎉\n", @people)
    end
  end

  describe "properties" do
    @texts ["", " ", "\n", "  \n", "x", "}", "{", "\\", "{{", "\\{{", "a\n  ", "\r\n", "<b>&"]
    @outputs [
      "{{ a }}",
      "{{- a -}}",
      "{{ a | upcase }}",
      ~s({{ a | default: "d\n" }}),
      "{{ i }}",
      "{{ l | join: '}' }}",
      "{% echo b %}",
      "{% assign a = b %}",
      "{%- comment -%} c {% endcomment %}",
      "{% raw %}{{r}}\\{% endraw %}",
      "{% liquid assign a = b | append: '}' %}",
      "{% cycle 'x', '}' %}"
    ]
    @blocks [
      {"{% if a %}",
       ["{% else %}", "{% elsif b %}", "{% elsif a %}{% else %}", "{% else %}{% elsif b %}"],
       "{% endif %}"},
      {"{%- unless b -%}", ["{% else %}"], "{% endunless %}"},
      {"{% for i in l %}", ["{% else %}"], "{% endfor %}"},
      {"{% case a %}",
       ["{% when 'A' %}", "{% when 'A', 'B' %}", "{% when 'A' or 'B' or 'A' %}", "{% else %}"],
       "{% endcase %}"},
      {"{% for i in l limit: 1 %}{% if i == b %}{% break %}{% endif %}", [], "{% endfor %}"}
    ]

    property "random templates render as LiquidJS renders them" do
      check all(
              templates <- list_of(template(), min_length: 1, max_length: 8),
              datasets <- list_of(data(), min_length: 1, max_length: 3),
              max_runs: 40
            ) do
        assert_same_many(Enum.map(templates, &{&1, datasets}))
      end
    end

    property "any text comes out as it went in" do
      check all(
              texts <- list_of(string(:utf8, max_length: 12), min_length: 1, max_length: 20),
              max_runs: 20
            ) do
        texts
        |> Enum.reject(&String.contains?(&1, "endraw"))
        |> Enum.map(&{"{% raw %}" <> &1 <> "{% endraw %}{{ a }}" <> &1, [%{"a" => &1}]})
        |> assert_same_many()
      end
    end

    defp template do
      tree(leaf(), fn child ->
        one_of([
          map(list_of(child, max_length: 3), &Enum.join/1),
          bind(member_of(@blocks), fn {open, middles, close} ->
            gen all(body <- child, middle <- member_of(["" | middles]), rest <- child) do
              middle = if middle == "", do: "", else: middle <> rest
              open <> body <> middle <> close
            end
          end)
        ])
      end)
    end

    defp leaf do
      one_of([member_of(@texts), member_of(@outputs), string(:printable, max_length: 6)])
    end

    defp data do
      value =
        one_of([
          string(:utf8, max_length: 8),
          member_of(["A", "B", "<b>&\"'", "}", "{{x}}", "\\"]),
          integer(),
          boolean(),
          constant(nil)
        ])

      fixed_map(%{"a" => value, "b" => value, "l" => list_of(value, max_length: 3)})
    end
  end

  describe "Voxus merge fields" do
    test "render as LiquidJS does" do
      for liquid <- [
            ~s(Hi {{ first_name | default: "there" }},),
            "{{ first_name | capitalize }} {{ full_name | upcase }} {{ email | downcase }}",
            ~s({{ membership_level | default: 'member "plus"' }} since {{ member_since }}),
            ~s(<a href="{{ sign_in_link }}">Sign in to {{ organization_name }}</a>)
          ] do
        assert_same(liquid, [
          %{},
          %{
            "first_name" => "ada",
            "full_name" => "Ada <Lovelace>",
            "email" => "ADA@EXAMPLE.COM",
            "membership_level" => "",
            "member_since" => "1 May 2024",
            "sign_in_link" => "https://example.org/sign-in?a=1&b=2",
            "organization_name" => "Tom & Jerry's"
          }
        ])
      end
    end
  end

  describe "escaping" do
    @data %{
      "name" => ~s(<b>"A&B"</b>),
      "xs" => ["<i>", "ok"],
      "url" => "/a?b=1&c=2"
    }

    defp html(liquid, opts \\ []) do
      {:ok, html} = Liquid.render_to_string(liquid, @data, Keyword.put_new(opts, :escape, true))
      html
    end

    test "escape: true escapes ordinary output" do
      assert html("Hi {{ name }}") == "Hi &lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;"
      assert html(~s({{ name | default: "<there>" }})) == "&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;"
      assert html(~s({{ missing | default: "<there>" }})) == "&lt;there&gt;"

      assert html("{% for x in xs %}<li>{{ x }}</li>{% endfor %}") ==
               "<li>&lt;i&gt;</li><li>ok</li>"

      assert html("{% assign a = name | upcase %}{{ a }}") ==
               "&lt;B&gt;&#34;A&amp;B&#34;&lt;/B&gt;"
    end

    test "standalone Liquid writes outputs as-is by default" do
      assert Liquid.render_to_string("Hi {{ name }}", @data) == {:ok, ~s(Hi <b>"A&B"</b>)}
    end

    test "outputs the Liquid escapes aren't escaped again" do
      assert html("{{ name | escape }}|{{ name | escape_once }}") ==
               "&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;|&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;"
    end

    test "a captured variable keeps its markup, with the outputs inside the capture escaped" do
      liquid = ~s({% capture c %}<a href="{{ url }}">{{ name }}</a>{% endcapture %}{{ c }})

      assert html(liquid) ==
               ~s(<a href="/a?b=1&amp;c=2">&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;</a>)

      assert html(
               "{% for x in xs %}{% capture c %}<b>{{ x }}</b>{% endcapture %}{{ c }}{% endfor %}"
             ) ==
               "<b>&lt;i&gt;</b><b>ok</b>"
    end

    test "before its capture, a captured variable is empty, not the data's value" do
      assert html("[{{ c }}]{% if c %}yes{% endif %}{% capture c %}<p>{% endcapture %}{{ c }}") ==
               "[]<p>"
    end

    test "a captured variable that's also assigned or looped over is escaped where it's output" do
      assert html("{% capture c %}<p>{{ name }}</p>{% endcapture %}{% assign c = name %}{{ c }}") ==
               "&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;"

      assert html("{% capture c %}<p>{% endcapture %}{% for c in xs %}{{ c }}{% endfor %}") ==
               "&lt;i&gt;ok"
    end

    test "a captured variable with other filters is escaped, markup included" do
      assert html("{% capture c %}<p>{% endcapture %}{{ c | append: name }}") ==
               "&lt;p&gt;&lt;b&gt;&#34;A&amp;B&#34;&lt;/b&gt;"
    end
  end

  describe "errors" do
    test "give the line and column of what can't be read" do
      for {liquid, description, line, column} <- [
            {"ok\n{% frobnicate %}", "Unknown tag 'frobnicate'", 2, 0},
            {"{% if vip %}x", "'if' tag was never closed", 1, 0},
            {"x{% endif %}", "Unexpected 'endif'", 1, 1},
            {"{% if %}{% endif %}", "Expected a condition", 1, 0},
            {"é {{ x ", "Variable '{{' was not properly terminated", 1, 2},
            {"{% comment %}x", "'comment' tag was never closed", 1, 0},
            {"{{ x | }}", "Expected a filter's name", 1, 0},
            {"a\n{% liquid\n  assign x = 1\n  frobnicate\n%}", "Unknown tag 'frobnicate'", 2, 0}
          ] do
        assert {:error, %Braces.ParseError{} = error} = Liquid.convert(liquid)
        assert {error.description, error.line, error.column} == {description, line, column}
      end
    end

    test "a filter Braces doesn't have gives its input, as in LiquidJS, unless given as a helper" do
      assert_same("{{ x | shout }}", [%{"x" => "hi"}])

      assert {:ok, ~s(x ["shout"] [] "undefined" true)} !=
               Liquid.render_to_string("{{ x | echo }}", %{"x" => "x"},
                 helpers: Braces.EchoHelpers
               )
    end

    test "custom filters receive named arguments separately from positional ones" do
      source = ~s({{ x | echo: "positional", first: label, second: 2 }})

      assert {:ok, result} =
               Liquid.render_to_string(source, %{"x" => "input", "label" => "resolved"},
                 helpers: Braces.EchoHelpers,
                 escape: false
               )

      assert ["echo", ["input", "positional"], [["first", "resolved"], ["second", 2]], _, _] =
               JSON.decode!(result)
    end

    test "convert! raises" do
      assert_raise Braces.ParseError, "Unknown tag 'x' on line 1, column 0", fn ->
        Liquid.convert!("{% x %}")
      end
    end

    test "a template that doesn't convert is a CompileError in a sigil" do
      code = """
      defmodule Braces.LiquidTest.Broken do
        import Braces.Liquid, only: :sigils
        def t, do: ~LIQUID"{% if %}{% endif %}"
      end
      """

      assert_raise CompileError, ~r/Liquid template error: Expected a condition/, fn ->
        Code.compile_string(code, "broken.ex")
      end
    end
  end
end
