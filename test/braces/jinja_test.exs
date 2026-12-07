defmodule Braces.JinjaTest do
  use ExUnit.Case, async: true

  alias Braces.{Django, HubL, Jinja}

  doctest Jinja
  doctest HubL
  doctest Braces.HubL.Helpers
  doctest Braces.Nunjucks

  @data %{
    "contact" => %{"firstname" => "ada <x>"},
    "items" => [%{"name" => "A", "price" => 2}, %{"name" => "B", "price" => 30}],
    "map" => %{"a" => 1},
    "n" => 5,
    "title" => "T",
    "colors" => ["red"],
    "person" => %{"Favorite Color" => "blue"},
    "date" => "2016-02-11T16:46:08-05:00",
    "total" => 3.14159
  }

  defp render(module, source, opts \\ []) do
    converted = module.convert!(source, opts)

    {:ok, rendered} =
      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(converted), @data,
        helpers: Braces.Handlebars.ConversionHelpers
      )

    rendered
  end

  defp error(module, source), do: source |> module.convert() |> elem(1) |> Exception.message()

  describe "Jinja" do
    test "outputs, filters, brackets and Jinja's default" do
      assert render(
               Jinja,
               "{{ contact['firstname']|title }} {{ items[1].name }} {{ nope|d('x') }}"
             ) ==
               "Ada &lt;X&gt; B x"

      assert render(Jinja, "{{ ''|default('x') }}|{{ ''|default('x', true) }}") == "|x"
    end

    test "conditions, loops and loop variables" do
      source =
        "{% for item in items %}{{ loop.index }}:{{ item.name }} of {{ title }}" <>
          "{% if not loop.last %}, {% endif %}{% else %}none{% endfor %} " <>
          "{% if n is divisibleby 5 and 'red' in colors %}yes{% elif n > 1 %}big{% endif %}"

      assert render(Jinja, source) == "1:A of T, 2:B of T yes"
    end

    test "escaping: by default, or as Jinja with escape: false" do
      assert render(Jinja, "{{ contact.firstname }} {{ contact.firstname|safe }}") ==
               "ada &lt;x&gt; ada <x>"

      assert render(Jinja, "{{ contact.firstname }} {{ contact.firstname|e }}", escape: false) ==
               "ada <x> ada &lt;x&gt;"
    end

    test "HubL's additions aren't Jinja" do
      assert error(Jinja, "{% unless a %}{% endunless %}") ==
               "The tag {% unless %} isn't supported on line 1, column 0"

      assert Jinja.convert("{{ personalization_token('a', 'b') }}") ==
               {:ok, ~s|{{personalization_token "a" "b"}}|}
    end

    test "errors" do
      assert error(Jinja, "{% trans %}{% endtrans %}") ==
               "The tag {% trans %} isn't supported on line 1, column 0"

      assert error(Jinja, "{% for x in y if x %}{% endfor %}") =~
               "Handlebars has no loop filters"

      assert error(Jinja, "{% for x in y %}{{ loop.cycle }}{% endfor %}") =~
               "loop.cycle isn't supported"
    end
  end

  describe "HubL" do
    test "filters, and HubL's default" do
      assert render(HubL, "{{ contact.firstname|title }} {{ nope|default('there') }}") ==
               "Ada <X> there"

      assert render(HubL, "{{ ''|default('x') }}|{{ ''|default('x', true) }}") == "|x"

      assert render(HubL, "{{ 'some long text'|truncate(9) }} {{ items|length }}") ==
               "some l... 2"
    end

    test "conditions, operators and tests" do
      source =
        "{% if n > 1 and not nope %}big{% elif n == 1 %}one{% else %}small{% endif %} " <>
          "{% unless n is even %}odd{% endunless %} {{ n * 2 + 1 }} {{ 'a' ~ title }} {{ -n }} " <>
          "{% if nope is not defined %}undefined{% endif %} {% if n is divisibleby 5 %}five{% endif %}"

      assert render(HubL, source) == "big odd 11 aT -5 undefined five"
    end

    test "loops, with loop variables, else, and the data from @root" do
      source =
        "{% for item in items %}{{ loop.index }}{{ loop.index0 }}. {{ item.name|upper }} {{ title }}" <>
          "{% if loop.last %}!{% else %}, {% endif %}{% else %}none{% endfor %}"

      assert render(HubL, source) == "10. A T, 21. B T!"
      assert render(HubL, "{% for x in nope %}{% else %}none{% endfor %}") == "none"
      assert render(HubL, "{% for k, v in map.items() %}{{ k }}={{ v }}{% endfor %}") == "a=1"
    end

    test "whitespace control, comments and raw" do
      assert render(
               HubL,
               "<p>\n  {%- if n -%}\n  yes\n  {%- endif -%}\n</p>{# c #}{% raw %}{{ x }}{% endraw %}"
             ) ==
               "<p>yes</p>{{ x }}"

      assert render(
               HubL,
               "<ul>\n{% for i in items %}\n<li>{{ i.name }}</li>\n{% endfor %}\n</ul>"
             ) ==
               "<ul>\n\n<li>A</li>\n\n<li>B</li>\n\n</ul>"
    end

    test "escaping is opt-in for HubL" do
      assert render(HubL, "{{ contact.firstname }} {{ contact.firstname|safe }}", escape: true) ==
               "ada &lt;x&gt; ada <x>"

      assert render(HubL, "{{ contact.firstname }} {{ contact.firstname|escape }}") ==
               "ada <x> ada &lt;x&gt;"
    end

    test "personalization_token and literals" do
      assert render(
               HubL,
               "{{ personalization_token('contact.firstname', 'there') }} {{ personalization_token('contact.lastname', 'there') }} {{ 'a<b' }} {{ 3 }} {{ true }}"
             ) ==
               "ada <x> there a<b 3 True"
    end

    test "conversions preserve HubL's default and explicit escaping" do
      data = %{"value" => "<b>"}
      source = "{{ value }}|{{ value|escape }}"

      assert HubL.render_to_string(source, data) == {:ok, "<b>|&lt;b&gt;"}

      assert HubL.render_to_string(source, data, escape: true) ==
               {:ok, "&lt;b&gt;|&lt;b&gt;"}

      target = Braces.convert!("{{ value }}", from: :jinja, to: :hubl, as: :template)
      assert Braces.render_to_string(target, data) == {:ok, "&lt;b&gt;"}

      target = Braces.convert!("{{ value }}", from: :hubl, to: :jinja, as: :template)
      assert Braces.render_to_string(target, data) == {:ok, "<b>"}
    end

    test "formats HubSpot millisecond dates in the requested timezone" do
      source = ~s<{{ stamp|format_date("short", "America/New_York") }}>
      assert HubL.render_to_string(source, %{"stamp" => 1_709_078_400_000}) == {:ok, "2/27/24"}
    end

    test "errors" do
      assert error(HubL, "{% trans %}{% endtrans %}") ==
               "The tag {% trans %} isn't supported on line 1, column 0"

      assert error(HubL, "a\n {% if a %}") == "{% if %} has no {% endif %} on line 2, column 1"

      assert error(HubL, "{% endif %}") ==
               "{% endif %} has no block to belong to on line 1, column 0"

      assert error(HubL, "{{ a + }}") == ~s(an expression is missing in "a +" on line 1, column 0)
      assert error(HubL, "{{ a b }}") == ~s(unexpected b in "a b" on line 1, column 0)
      assert error(HubL, "{{ a ") == "{{ has no }} on line 1, column 0"
      assert error(HubL, "{# a ") == "{# has no #} on line 1, column 0"

      assert error(HubL, "{% for i in x %}{{ loop.cycle }}{% endfor %}") =~
               "loop.cycle isn't supported"
    end
  end

  describe "Django, as Klaviyo writes it" do
    test "filters, lookup and dates" do
      assert render(
               Django,
               "Hi {{ first_name|default:'friend'|capfirst }}! {{ person|lookup:'Favorite Color'|upper }}"
             ) ==
               "Hi Friend! BLUE"

      assert render(
               Django,
               "{{ date|format_date_string|date:'F j, Y' }} {{ total|floatformat:2 }} {{ items.0.name }}"
             ) ==
               "February 11, 2016 3.14 A"
    end

    test "conditions and loops" do
      assert render(
               Django,
               "{% if 'red' in colors %}red{% endif %}{% if 'x' not in colors %} no x{% endif %}"
             ) ==
               "red no x"

      source =
        "{% for item in items %}{{ forloop.counter }}:{{ item.name }}{% if not forloop.last %}, {% endif %}" <>
          "{% empty %}none{% endfor %} {% for item in items reversed %}{{ item.name }}{% endfor %}"

      assert render(Django, source) == "1:A, 2:B BA"
    end

    test "Django's comment and verbatim tags" do
      assert render(
               Django,
               "{% comment %}x{% endcomment %}{% verbatim %}{{ y }}{% endverbatim %}"
             ) == "{{ y }}"
    end

    test "escaping" do
      assert render(Django, "{{ contact.firstname }} {{ contact.firstname|safe }}") ==
               "ada &lt;x&gt; ada <x>"

      assert render(Django, "{{ contact.firstname }}", escape: false) == "ada <x>"
    end

    test "errors" do
      assert error(Django, "{% unsubscribe %}") ==
               "The tag {% unsubscribe %} isn't supported on line 1, column 0"

      assert error(Django, "{% for i in x %}{{ forloop.parentloop }}{% endfor %}") =~
               "forloop.parentloop"

      assert error(Django, "{% verbatim %}x") ==
               "{% verbatim %} has no {% endverbatim %} on line 1, column 0"
    end
  end
end
