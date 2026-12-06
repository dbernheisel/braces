defmodule Braces.MultiLanguageFormatterTest do
  use ExUnit.Case, async: true

  alias Braces.Formatter

  doctest Formatter

  @cases [
    {:handlebars, :HBS, ".hbs", "{{ name }}", "{{name}}"},
    {:mustache, :MUSTACHE, ".mustache", "{{ name }}", "{{name}}"},
    {:liquid, :LIQUID, ".liquid", "{{name}}", "{{ name }}"},
    {:jinja, :JINJA, ".jinja", "{{name}}", "{{ name }}"},
    {:django, :DJANGO, ".djhtml", "{{name}}", "{{ name }}"},
    {:nunjucks, :NUNJUCKS, ".njk", "{{name}}", "{{ name }}"},
    {:twig, :TWIG, ".twig", "{{name}}", "{{ name }}"},
    {:tera, :TERA, ".tera", "{{name}}", "{{ name }}"},
    {:hubl, :HUBL, ".hubl", "{{name}}", "{{ name }}"},
    {:mailchimp, :MAILCHIMP, ".mailchimp", "*|IF: NAME |*Hi *|NAME|**|END:IF|*",
     "*|IF:NAME|*Hi *|NAME|**|END:IF|*"},
    {:mustachio, :MUSTACHIO, ".mustachio", "{{ name }}", "{{name}}"}
  ]

  test "formats every language by sigil and extension and preserves its rendered output" do
    features = Formatter.features([])

    for {language, sigil, extension, tag, formatted_tag} <- @cases do
      source = "  Hello " <> tag <> "\n"
      expected = "  Hello " <> formatted_tag <> "\n"

      assert sigil in features[:sigils]
      assert extension in features[:extensions]
      assert Formatter.format(source, sigil: sigil) == expected
      assert Formatter.format(source, extension: extension) == expected
      assert Formatter.format(expected, language: language) == expected

      data = %{"name" => "Ada & Co", "NAME" => "Ada & Co"}

      assert {:ok, rendered} = Braces.render_to_string(source, data, language: language)
      assert {:ok, ^rendered} = Braces.render_to_string(expected, data, language: language)
    end
  end

  test "supports Django's .django and .djhtml extensions" do
    assert Formatter.format("{{name}}", extension: Path.extname("welcome.html.django")) ==
             "{{ name }}"

    assert Formatter.format("{{name}}", extension: Path.extname("welcome.djhtml")) ==
             "{{ name }}"
  end

  test "formats Mustache variables after delimiter changes and preserves comments" do
    source = "{{!  {{ example }} {{= <% %> =}}<% name %><%{ name }%>"
    expected = "{{!  {{ example }} {{= <% %> =}}<%name%><%{name}%>"
    assert Formatter.format(source, language: :mustache) == expected
  end

  test "preserves quoted delimiters, comments, and whitespace control" do
    source = ~s(A {#  {{name}} #} {%-if active-%}{{ "}}" }}{%endif%} B)
    expected = ~s(A {#  {{name}} #} {%- if active -%}{{ "}}" }}{% endif %} B)
    assert Formatter.format(source, language: :jinja) == expected
  end

  test "leaves raw blocks, nested Liquid comments, and multiline Liquid tags intact" do
    source =
      "{%raw%}{{ x }}{%endraw%}" <>
        "{%comment%}{%comment%}{{ x }}{%endcomment%}{{ y }}{%endcomment%}" <>
        "{%liquid\n  assign x = 1\n%}{{x}}"

    assert Formatter.format(source, language: :liquid) ==
             String.replace_suffix(source, "{{x}}", "{{ x }}")
  end
end
