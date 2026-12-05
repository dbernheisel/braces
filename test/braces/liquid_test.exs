defmodule Braces.LiquidTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  import Braces.LiquidCase

  alias Braces.Liquid

  doctest Braces.Liquid
  doctest Braces.Liquid.Conversion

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
      conversion = assert_same("<p>{{ first_name }}</p>", @people)
      assert conversion.handlebars == "<p>{{{first_name}}}</p>"
    end

    test "escape filters stay Liquid's" do
      assert_same("{{ first_name | escape }} {{ last_name | url_encode }}", @people)
    end

    test "a brace right after an output stays text" do
      conversion =
        assert_same("<style>.a{color:{{ brand }}}</style>{{ brand }}}}", [%{"brand" => "red"}])

      assert conversion.handlebars ==
               "<style>.a{color:{{{brand}}}{{!}}}</style>{{{brand}}}{{!}}}}"
    end

    test "outputs named like Handlebars' helpers are renamed" do
      liquid = "{{ if }}{{ unless }}{{ each }}{{ with }}{{ lookup }}{{ log }}{{ this }}"
      conversion = assert_same(liquid, [%{"with" => "w", "lookup" => "l", "log" => "g"}])

      assert conversion.handlebars ==
               "{{{if_value}}}{{{unless_value}}}{{{each_value}}}{{{with_value}}}{{{lookup_value}}}{{{log_value}}}{{{this_value}}}"
    end

    test "a when with several values that match renders once for each" do
      liquid =
        "{% case count %}{% when 3, 12 %}a{% when 3 or 3 %}<{{ first_name }}>{% else %}none{% else %}none again{% when 0 %}zero{% endcase %}"

      assert_same(liquid, @people)
    end

    test "what follows a second else or elsif is skipped, as Solid skips it" do
      assert_same(
        "{% if vip %}vip{% else %}other{% elsif count > 1 %}{{ count }}{% endif %}",
        @people
      )

      assert_same("{% unless vip %}u{% else %}e{% else %}f{% endunless %}", @people)
    end

    test "an empty elsif right before else or endif is dropped, as Solid drops it" do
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

    test "a Liquid error rendering a tag is the error of render_variables" do
      conversion = Braces.Handlebars.from_liquid!("Hi\n\n{% if first_name > 1 %}x{% endif %}")

      assert Liquid.render_variables(conversion, %{"first_name" => "Ada"}) ==
               {:error, "Liquid error (line 3): comparison of String with 1 failed"}
    end

    test "the same output twice uses one variable, until something is assigned" do
      conversion = assert_same("{{ a }}{{ a }}{% assign a = 'z' %}{{ a }}", [%{"a" => "1"}])
      assert conversion.handlebars == "{{{a}}}{{{a}}}{{{a_2}}}"
    end
  end

  describe "default" do
    test "becomes an if, keeping the fallback in the template" do
      liquid = ~s(Hi {{ first_name | default: "there" }},)
      conversion = assert_same(liquid, @people)
      assert conversion.handlebars == "Hi {{#if first_name}}{{{first_name}}}{{else}}there{{/if}},"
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

      conversion = assert_same(liquid, @lists)
      assert conversion.handlebars =~ "{{#each for_item_in_items}}"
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

    test "loops with break or continue become one variable" do
      liquid =
        "{% for item in items %}{% if item.price > 4 %}{% break %}{% endif %}{% if item.name == 'y' %}{% continue %}{% endif %}{{ item.name }}{% endfor %}!"

      conversion = assert_same(liquid, @lists)
      assert conversion.handlebars == "{{{for_item_in_items}}}!"
    end

    test "a break or continue outside a loop, which ends the template, makes it one variable" do
      for liquid <- [
            "Hi {{ first_name }}{% if vip %}!{% break %}{% endif %} and {{ last_name }}",
            "a{% liquid\nif vip\ncontinue\nendif\n%}b",
            "{% capture x %}a{% break %}b{% endcapture %}c{{ x }}"
          ] do
        conversion = assert_same(liquid, @people)
        assert conversion.handlebars == "{{{template}}}"
      end
    end
  end

  describe "tags that produce their output as a variable" do
    test "cycle, increment and decrement" do
      assert_same(
        "{% for item in items %}{% cycle 'odd', 'even' %}{% increment n %}{% endfor %}{% decrement n %}",
        @lists
      )
    end

    test "tablerow, ifchanged and liquid" do
      assert_same("{% tablerow item in items cols: 2 %}{{ item.name }}{% endtablerow %}", @lists)

      assert_same(
        "{% for item in items %}{% ifchanged %}{{ item.price }}{% endifchanged %}{% endfor %}",
        @lists
      )

      assert_same("{% liquid\n  assign x = first_name | upcase\n  echo x\n%}-{{ x }}", @people)
      assert_same("a{% if vip %} {% liquid assign y = 1 %} {% endif %}b", @people)

      conversion =
        assert_same(
          "{% for item in items %}{% liquid\nif item.price > 4\nbreak\nendif\n%}{{ item.name }}{% endfor %}",
          @lists
        )

      assert conversion.handlebars == "{{{for_item_in_items}}}"
    end
  end

  describe "text and whitespace" do
    test "whitespace control trims like Solid" do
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

    test "blocks on their own lines keep their lines, unlike Handlebars' standalone tags" do
      liquid = "Hi\n{% if vip %}\n  VIP\n{% else %}\n  Guest\n{% endif %}\nBye\n"
      conversion = assert_same(liquid, @people)
      assert conversion.handlebars =~ "{{!}}"
    end

    test "Handlebars syntax in text is escaped" do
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
        "a{% comment %}{{ x }}{% if %}{% endcomment %}b{% # note %}c{% doc %}d{% enddoc %}e{%- raw -%} {{f}} {%- endraw -%} g",
        [%{}]
      )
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

    property "converted Liquid renders in Handlebars.js as Solid renders the Liquid" do
      check all(
              templates <- list_of(template(), min_length: 1, max_length: 8),
              datasets <- list_of(data(), min_length: 1, max_length: 3),
              max_runs: 40
            ) do
        assert_same_many(Enum.map(templates, &{&1, datasets}))
      end
    end

    property "any text comes out of Handlebars as it went into Liquid" do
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
    test "convert without errors and render as Solid does" do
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
      "url" => "/a?b=1&c=2",
      "c" => "<script>data</script>"
    }

    defp converted(liquid, opts \\ [], data \\ @data) do
      conversion = Braces.Handlebars.from_liquid!(liquid, opts)
      {:ok, variables} = Liquid.render_variables(conversion, data)

      {:ok, html} =
        Braces.Handlebars.render_to_string(
          Braces.Handlebars.compile!(conversion.handlebars),
          variables
        )

      {conversion.handlebars, html}
    end

    test "outputs are escaped by default" do
      assert converted("Hi {{ name }}") ==
               {"Hi {{name}}", "Hi &lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;"}

      assert converted(~s({{ name | default: "<there>" }})) ==
               {"{{#if name}}{{name}}{{else}}<there>{{/if}}",
                "&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;"}

      assert converted(~s({{ missing | default: "<there>" }})) |> elem(1) == "<there>"

      assert converted("{% for x in xs %}<li>{{ x }}</li>{% endfor %}") ==
               {"{{#each for_x_in_xs}}<li>{{x}}</li>{{/each}}", "<li>&lt;i&gt;</li><li>ok</li>"}

      assert converted("{% assign a = name | upcase %}{{ a }}") ==
               {"{{a}}", "&lt;B&gt;&quot;A&amp;B&quot;&lt;/B&gt;"}
    end

    test "escape: false writes outputs as Solid does" do
      assert converted("Hi {{ name }}", escape: false) == {"Hi {{{name}}}", ~s(Hi <b>"A&B"</b>)}
    end

    test "outputs the Liquid escapes aren't escaped again" do
      assert converted("{{ name | escape }}|{{ name | escape_once | newline_to_br }}") ==
               {"{{{name_escape}}}|{{{name_escape_once_newline_to_br}}}",
                "&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;|&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;"}

      {handlebars, _html} = converted("{{ name | escape | upcase }}")
      assert handlebars == "{{name_escape_upcase}}"
    end

    test "what becomes one variable keeps its markup, with the outputs inside it escaped" do
      liquid = "<table>{% tablerow x in xs %}{{ x }}{% endtablerow %}</table>"
      {handlebars, html} = converted(liquid)
      assert handlebars == "<table>{{{tablerow_x_in_xs}}}</table>"
      assert html =~ ~s(<td class="col1">&lt;i&gt;</td><td class="col2">ok</td>)

      {_handlebars, html} =
        converted(
          "{% for x in xs %}{% if x == \"ok\" %}{% break %}{% endif %}<b>{{ x }}</b>{% endfor %}"
        )

      assert html == "<b>&lt;i&gt;</b>"
    end

    test "a cycle through variables is escaped, and one through text isn't" do
      assert converted(~s({% cycle name, "x" %}{% cycle "<a>", "<b>" %})) ==
               {"{{cycle_name_x}}{{{cycle_a_b}}}", "&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;<a>"}
    end

    test "a captured variable keeps its markup, with the outputs inside the capture escaped" do
      liquid = ~s({% capture c %}<a href="{{ url }}">{{ name }}</a>{% endcapture %}{{ c }})

      assert converted(liquid) ==
               {"{{{c}}}",
                ~s(<a href="/a?b=1&amp;c=2">&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;</a>)}

      assert converted(
               "{% for x in xs %}{% capture c %}<b>{{ x }}</b>{% endcapture %}{{ c }}{% endfor %}"
             )
             |> elem(1) == "<b>&lt;i&gt;</b><b>ok</b>"
    end

    test "before its capture, a captured variable is empty, not the data's value" do
      liquid = "[{{ c }}]{% if c %}yes{% endif %}{% capture c %}<p>{% endcapture %}{{ c }}"
      assert converted(liquid) |> elem(1) == "[]<p>"
    end

    test "a captured variable that's also assigned or looped over is escaped where it's output" do
      assert converted(
               "{% capture c %}<p>{{ name }}</p>{% endcapture %}{% assign c = name %}{{ c }}"
             ) == {"{{c}}", "&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;"}

      assert converted("{% capture c %}<p>{% endcapture %}{% for c in xs %}{{ c }}{% endfor %}")
             |> elem(1) == "&lt;i&gt;ok"
    end

    test "a captured variable with other filters is escaped, markup included" do
      assert converted("{% capture c %}<p>{% endcapture %}{{ c | append: name }}") |> elem(1) ==
               "&lt;p&gt;&lt;b&gt;&quot;A&amp;B&quot;&lt;/b&gt;"
    end
  end

  describe "errors" do
    test "give Solid's description, line and column, and the line with a caret" do
      for {liquid, description, line, column} <- [
            {"a\n  {{ x | shout }}", "Unknown filter 'shout'", 2, 10},
            {"{% render 'footer' %}", "The 'render' tag isn't supported", 1, 1},
            {"{% include 'footer' %}", "Unexpected tag 'include'", 1, 1},
            {"ok\n{% frobnicate %}", "Unexpected tag 'frobnicate'", 2, 1},
            {"{% if vip %}x", "Expected 'endif'", 1, 14},
            {"x{% endif %}", "Unexpected tag 'endif'", 1, 2},
            {"{% if %}{% endif %}", "Argument expected", 1, 7},
            {"é {{ x ", "Tag or Object not properly terminated", 1, 4},
            {"{% comment %}x", "Comment tag not terminated", 1, 15},
            {"{{ x | }}", "Filter expected", 1, 6},
            {"{% if a %}{% else %}{% else %}{% elsif b %}{% endif %}",
             "Expected 'endif'. Got: Unexpected tag 'elsif'", 1, 31},
            {"{% tablerow i in l %}{{ i | nope }}{% endtablerow %}", "Unknown filter 'nope'", 1,
             29},
            {"{% assign a = b | nope: c | upcase %}", "Unknown filter 'nope'", 1, 19},
            {"{{ a | default: b | nope }}", "Unknown filter 'nope'", 1, 21}
          ] do
        assert {:error, %Liquid.Error{} = error} = Braces.Handlebars.from_liquid(liquid)
        assert {error.description, error.line, error.column} == {description, line, column}
        assert error.message =~ "#{description} on line #{line}, column #{column}\n\n    "
      end
    end

    test "the caret is under the error's column, counting bytes as Solid does" do
      assert {:error, error} = Braces.Handlebars.from_liquid("Grüße\n\t{{ name | shout }}")

      assert error.message ==
               "Unknown filter 'shout' on line 2, column 12\n\n    \t{{ name | shout }}\n    \t          ^"

      assert {:error, error} = Braces.Handlebars.from_liquid("é {{ x ")

      assert error.message ==
               "Tag or Object not properly terminated on line 1, column 4\n\n    é {{ x \n      ^"
    end

    test "the caret counts wide characters as two columns" do
      assert {:error, error} = Braces.Handlebars.from_liquid("🎉🎉{{ x | nope }}")

      assert error.message ==
               "Unknown filter 'nope' on line 1, column 16\n\n    🎉🎉{{ x | nope }}\n               ^"
    end

    test "a column inside a character, as Solid gives after a line break in a string, puts the caret under it" do
      liquid =
        ~s({% if a %}{{ a | default: "d\n" }}{% else %}{% if a %}{{{% else %}{%- unless b -%}ᒕ) <>
          ~s({% else %}{% endunless %}{% endif %}{% endif %})

      assert {:error, error} = Braces.Handlebars.from_liquid(liquid)
      assert {error.line, error.column} == {2, 55}
      assert String.ends_with?(error.message, "\n    " <> String.duplicate(" ", 52) <> "^")
    end

    test "control characters show as symbols, so a bare \\r doesn't move the caret" do
      assert {:error, error} = Braces.Handlebars.from_liquid("Hi\r{{ name | shout }}\e")

      assert error.message ==
               "Unknown filter 'shout' on line 1, column 14\n\n    Hi␍{{ name | shout }}␛\n                 ^"
    end

    test "in liquid tags, at the line and column in the template" do
      for {liquid, description, line, column} <- [
            {"{% liquid render 'footer' %}", "The 'render' tag isn't supported", 1, 10},
            {"{% liquid frobnicate %}", "Unexpected tag 'frobnicate'", 1, 10},
            {"a\n{% liquid\n  assign x = 1\n  if x\n    echo x | shout\n  endif\n%}",
             "Unknown filter 'shout'", 5, 14},
            {"{% liquid if a %}", "Expected 'endif'", 1, 18}
          ] do
        assert {:error, error} = Braces.Handlebars.from_liquid(liquid)
        assert {error.description, error.line, error.column} == {description, line, column}
      end
    end

    @tag solid: "1.5"
    test "in nested liquid tags" do
      assert {:error, error} =
               Braces.Handlebars.from_liquid("{% liquid\n  liquid echo x | nope\n%}")

      assert {error.description, error.line, error.column} == {"Unknown filter 'nope'", 2, 19}
    end

    test "custom filters can be allowed" do
      assert {:ok, _conversion} =
               Braces.Handlebars.from_liquid("{{ x | shout }}", filters: [:shout])
    end

    test "from_liquid! raises" do
      assert_raise Liquid.Error,
                   "Unexpected tag 'x' on line 1, column 1\n\n    {% x %}\n    ^",
                   fn ->
                     Braces.Handlebars.from_liquid!("{% x %}")
                   end
    end

    test "Solid's strict options give the errors Solid collects" do
      conversion = Braces.Handlebars.from_liquid!("{% if vip %}{{ missing }}{% endif %}")

      assert {:error, [%Solid.UndefinedVariableError{}]} =
               Liquid.render_variables(conversion, %{"vip" => true}, strict_variables: true)
    end
  end
end
