defmodule Braces.JinjaDialectsTest do
  use ExUnit.Case, async: true

  doctest Braces.Django
  doctest Braces.Nunjucks
  doctest Braces.Twig
  doctest Braces.Tera

  @people [%{"name" => "ada", "tags" => ["a", "b"]}, %{"name" => "<bo>", "tags" => []}]
  @data %{
    "people" => @people,
    "zero" => 0,
    "empty" => "",
    "list" => [],
    "n" => 7,
    "html" => "<b>"
  }

  defp render(module, source, data \\ @data) do
    {:ok, output} = module.render_to_string(source, data)
    output
  end

  defp error(module, source) do
    {:error, error} = module.convert(source)
    Exception.message(error)
  end

  test "loop variables count from the start and from the end" do
    source =
      "{% for p in people %}{{ loop.index }}{{ loop.index0 }}{{ loop.revindex }}" <>
        "{{ loop.revindex0 }}{{ loop.length }}{{ loop.first }}{{ loop.last }} {% endfor %}"

    assert render(Braces.Nunjucks, source) == "10212truefalse 21102falsetrue "
    assert render(Braces.Twig, source) == "102121 211021 "
    assert render(Braces.Jinja, source) == "10212TrueFalse 21102FalseTrue "

    assert render(
             Braces.Django,
             "{% for p in people %}{{ forloop.counter }}{{ forloop.revcounter }}{{ forloop.revcounter0 }} {% endfor %}"
           ) == "121 210 "
  end

  test "nested loops count their own lists" do
    source =
      "{% for p in people %}{% for t in p.tags %}{{ t }}{{ loop.revindex }}{% endfor %}{% endfor %}"

    assert render(Braces.Nunjucks, source) == "a2b1"
  end

  test "elseif" do
    source = "{% if zero %}a{% elseif n > 5 %}b{% endif %}"
    assert render(Braces.Twig, source) == "b"
    assert render(Braces.Nunjucks, source) == "b"
    assert error(Braces.Jinja, source) =~ "{% elseif %} isn't supported"
  end

  test "key and value loops" do
    data = %{"map" => %{"x" => 1, "y" => 2}}

    assert render(Braces.Twig, "{% for k, v in map %}{{ k }}={{ v }};{% endfor %}", data) ==
             "x=1;y=2;"

    assert render(Braces.Tera, "{% for k, v in map %}{{ k }}={{ v }};{% endfor %}", data) ==
             "x=1;y=2;"

    assert render(Braces.Django, "{% for k, v in map.items %}{{ k }}={{ v }};{% endfor %}", data) ==
             "x=1;y=2;"
  end

  describe "Twig" do
    test "JavaScript escaping handles quotes, markup, and supplementary Unicode" do
      template = "{{ value | escape('js') }}|{{ value | e('js') }}"
      data = %{"value" => ~s(</script>"😀)}
      escaped = "\\u003C\\/script\\u003E\\u0022\\uD83D\\uDE00"

      assert Braces.Twig.render_to_string(template, data) == {:ok, escaped <> "|" <> escaped}

      assert {:ok, compiled} = Braces.convert(template, from: :twig, to: :twig, as: :template)
      assert Braces.render_to_string(compiled, data) == {:ok, escaped <> "|" <> escaped}
    end

    test "contextual escaping preserves only each strategy's permitted characters" do
      source =
        "{{ value|e('html_attr')|raw }}|{{ value|e('html_attr_relaxed')|raw }}|" <>
          "{{ value|e('css') }}|{{ value|e('url') }}"

      assert Braces.Twig.render_to_string(source, %{"value" => "@x:[é] &"}) ==
               {:ok,
                "&#x40;x&#x3A;&#x5B;&#x00E9;&#x5D;&#x20;&amp;|@x:[&#x00E9;]&#x20;&amp;|" <>
                  "\\40 x\\3A \\5B \\E9 \\5D \\20 \\26 |%40x%3A%5B%C3%A9%5D%20%26"}
    end

    test "explicit charsets accept single-byte input and reject invalid bytes" do
      source = "{{ value|e('js', 'ISO-8859-1') }}"
      assert Braces.Twig.render_to_string(source, %{"value" => <<233>>}) == {:ok, "\\u00E9"}

      source = "{{ value|e('html', 'ISO-8859-1') }}"

      assert Braces.Twig.render_to_string(source, %{"value" => <<233, ?&>>}) ==
               {:ok, <<233, "&amp;">>}

      assert {:error, %Braces.RenderError{}} =
               Braces.Twig.render_to_string("{{ value|e('js', 'US-ASCII') }}", %{"value" => "é"})
    end

    test "string operators match delimiters and modifiers" do
      source =
        ~s|{% if value starts with 'Sku' and value ends with '/42' and value matches pattern %}yes{% endif %}|

      data = %{"value" => "Sku/42", "pattern" => "~^sku/[0-9]+$~i"}
      assert Braces.Twig.render_to_string(source, data) == {:ok, "yes"}

      assert {:error, %Braces.RenderError{}} =
               Braces.Twig.render_to_string(source, %{data | "pattern" => "~[~"})
    end

    test "?? and default" do
      assert render(Braces.Twig, "{{ missing ?? 'f' }} {{ zero ?? 'f' }} {{ a.b ?? n ?? 1 }}") ==
               "f 0 7"

      assert render(
               Braces.Twig,
               "{{ zero|default('d') }} {{ empty|default('d') }} {{ list|default('d') }}"
             ) ==
               "0 d d"
    end

    test "raw, escape and url_encode" do
      assert render(Braces.Twig, "{{ html }}{{ html|raw }}{{ html|e }}{{ 'a b'|url_encode }}") ==
               "&lt;b&gt;<b>&lt;b&gt;a+b"
    end

    test "tests" do
      assert render(
               Braces.Twig,
               "{% if n is divisible by(7) %}d{% endif %}{% if missing is null %}n{% endif %}" <>
                 "{% if list is empty %}e{% endif %}{% if people is iterable %}i{% endif %}"
             ) == "dnei"
    end

    test "~ strips spaces and tabs, and not newlines" do
      assert render(Braces.Twig, "a \t{%~ if n ~%}\t b\n  {%~ endif %}c") == "ab\nc"
    end

    test "string interpolation isn't supported" do
      assert error(Braces.Twig, ~S({{ "Hi #{name}" }})) =~ "String interpolation"
      assert render(Braces.Jinja, ~S({{ "Hi #{name}" }})) == "Hi \#{name}"
    end
  end

  describe "Tera" do
    test "keyword arguments" do
      data = %{"s" => "Hello World", "l" => ["a", "b"]}

      assert render(
               Braces.Tera,
               ~s|{{ s \| truncate(length=5) }} {{ s \| replace(from="World", to="There") }} {{ l \| join(sep="-") }} {{ x \| default(value=1) }}|,
               data
             ) == "Hello… Hello There a-b 1"
    end

    test "dates format with strftime" do
      data = %{"d" => ~D[2026-12-04]}

      assert render(Braces.Tera, ~s|{{ d \| date }} {{ d \| date(format="%b %-d") }}|, data) ==
               "2026-12-04 Dec 4"
    end

    test "tests" do
      assert render(
               Braces.Tera,
               ~s|{% if "abc" is starting_with("a") %}s{% endif %}{% if "abc" is ending_with("c") %}e{% endif %}| <>
                 ~s|{% if people is containing(1) %}no{% endif %}{% if people is iterable %}i{% endif %}|
             ) == "sei"
    end
  end

  test "an unknown test is a conversion error, not false" do
    assert error(Braces.Jinja, "{% if x is shiny %}{% endif %}") =~
             ~s(The test "shiny" isn't supported)
  end
end
