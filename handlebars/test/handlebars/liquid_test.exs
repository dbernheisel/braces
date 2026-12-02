defmodule Handlebars.LiquidTest do
  use ExUnit.Case, async: true

  alias Handlebars.Liquid
  alias Handlebars.TestRenderer

  doctest Handlebars.Liquid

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

  defp assert_same(liquid, datasets) do
    conversion = Liquid.convert!(liquid)

    for data <- datasets do
      expected = liquid |> Solid.parse!() |> Solid.render!(data) |> IO.iodata_to_binary()
      {:ok, variables} = Liquid.render_variables(conversion, data)
      actual = TestRenderer.render(conversion.handlebars, variables)

      assert actual == expected, """
      Liquid:     #{inspect(liquid)}
      data:       #{inspect(data)}
      Handlebars: #{inspect(conversion.handlebars)}
      variables:  #{inspect(variables)}
      """
    end

    conversion
  end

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

  describe "random combinations" do
    @texts ["", " ", "\n", "  \n", "x", "}", "{", "\\", "{{", "\\{{", "a\n  ", "\r\n", "<b>&"]
    @outputs [
      "{{ a }}",
      "{{- a -}}",
      "{{ a | upcase }}",
      ~s({{ a | default: "d\n" }}),
      "{{ i }}",
      "{% echo b %}",
      "{% assign a = b %}",
      "{%- comment -%} c {% endcomment %}",
      "{% raw %}{{r}}\\{% endraw %}"
    ]
    @blocks [
      {"{% if a %}", ["{% else %}", "{% elsif b %}"], "{% endif %}"},
      {"{%- unless b -%}", ["{% else %}"], "{% endunless %}"},
      {"{% for i in l %}", ["{% else %}"], "{% endfor %}"},
      {"{% case a %}", ["{% when 'A' %}", "{% when 'A', 'B' %}", "{% else %}"], "{% endcase %}"}
    ]

    test "of text, outputs and blocks render as Solid does, or fail to convert when Solid can't parse them" do
      :rand.seed(:exsss, {1, 2, 3})

      data = [
        %{},
        %{"a" => "A", "b" => "", "l" => [1, 2]},
        %{"a" => "B", "b" => "<x>", "l" => []}
      ]

      for _ <- 1..300, liquid = random_template(3) do
        case Solid.parse(liquid) do
          {:ok, _template} -> assert_same(liquid, data)
          {:error, _error} -> assert {:error, %Liquid.Error{}} = Liquid.convert(liquid)
        end
      end
    end

    defp random_template(0), do: Enum.random(@texts) <> Enum.random(@outputs)

    defp random_template(depth) do
      Enum.map_join(1..Enum.random(1..3), fn _ ->
        case Enum.random([:output, :text, :block]) do
          :output ->
            Enum.random(@texts) <> Enum.random(@outputs)

          :text ->
            Enum.random(@texts)

          :block ->
            {open, middles, close} = Enum.random(@blocks)
            middle = Enum.random(["" | middles])
            middle = if middle == "", do: "", else: middle <> random_template(depth - 1)
            open <> random_template(depth - 1) <> middle <> close
        end
      end)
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

  describe "errors" do
    test "give the line and column of what can't be converted" do
      for {liquid, description, line, column} <- [
            {"a\n  {{ x | shout }}", "Unknown filter 'shout'", 2, 10},
            {"{% render 'footer' %}", "The 'render' tag isn't supported", 1, 1},
            {"{% include 'footer' %}", "The 'include' tag isn't supported", 1, 1},
            {"ok\n{% frobnicate %}", "Unknown tag 'frobnicate'", 2, 1},
            {"{% if vip %}x", "'if' tag was never closed with 'endif'", 1, 1},
            {"x{% endif %}", "Unexpected 'endif' tag", 1, 2},
            {"{% if %}{% endif %}", "Syntax error in 'if' tag", 1, 1},
            {"{% break %}", "'break' is only allowed inside a 'for' or 'tablerow' loop", 1, 1},
            {"é {{ x ", "Output not closed with '}}'", 1, 3},
            {"{% comment %}x", "'comment' tag was never closed with 'endcomment'", 1, 1},
            {"{{ x | }}", "Syntax error in output", 1, 1},
            {"{% if a %}{% else %}{% elsif b %}{% endif %}", "Unexpected 'elsif' tag", 1, 21}
          ] do
        assert {:error, %Liquid.Error{} = error} = Liquid.convert(liquid)
        assert {error.description, error.line, error.column} == {description, line, column}
        assert error.message == "#{description} on line #{line}, column #{column}"
      end
    end

    test "custom filters can be allowed" do
      assert {:ok, _conversion} = Liquid.convert("{{ x | shout }}", filters: [:shout])
    end

    test "convert! raises" do
      assert_raise Liquid.Error, "Unknown tag 'x' on line 1, column 1", fn ->
        Liquid.convert!("{% x %}")
      end
    end

    test "variables/1 rejects what the values template doesn't produce" do
      assert {:error, _} = Liquid.variables("Vname=not base64;")
      assert {:error, _} = Liquid.variables("[list;(")
      assert {:error, _} = Liquid.variables("hello")
    end
  end
end
