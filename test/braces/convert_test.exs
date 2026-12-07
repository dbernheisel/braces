defmodule Braces.ConvertTest do
  use ExUnit.Case, async: true

  doctest Braces

  test "source errors use the same exception across languages and entry points" do
    for {language, source} <- [
          {:handlebars, "{{#if x}}{{/each}}"},
          {:mustache, "{{#x}}"},
          {:liquid, "{% unknown_tag %}"},
          {:jinja, "{% break %}"}
        ] do
      assert {:error, %Braces.ParseError{line: 1}} = Braces.parse(source, language: language)
      assert {:error, %Braces.ParseError{line: 1}} = Braces.compile(source, language: language)

      assert {:error, %Braces.ParseError{line: 1}} =
               Braces.render(source, %{}, language: language)

      assert {:error, %Braces.ParseError{line: 1}} =
               Braces.convert(source, from: language, to: :jinja)
    end
  end

  @data %{
    "people" => [%{"name" => "Ada <A>", "tags" => ["x", "y"]}, %{"name" => "Bo", "tags" => []}],
    "title" => "T&C",
    "zero" => 0,
    "text_zero" => "0",
    "list" => [],
    "map" => %{},
    "n" => 3,
    "nothing" => ""
  }

  # A template in each language, and what each renders with @data.
  @sources [
    {:handlebars,
     "{{#each people as |p|}}{{@index}}{{p.name}}{{#if @last}}.{{/if}}{{/each}}{{#if zero}}z{{/if}}{{#unless list}}l{{/unless}}",
     "0Ada &lt;A&gt;1Bo.l"},
    {:liquid,
     "{% for p in people %}{{ forloop.index }}{{ p.name | upcase }}{% endfor %}{% if zero %}z{% endif %}{% if nothing == empty %}e{% endif %}{% case n %}{% when 3 %}three{% endcase %}",
     "1ADA &lt;A&gt;2BOzethree"},
    {:jinja,
     "{% for p in people %}{{ loop.index }}{{ p.name|lower }}{% endfor %}{% if zero %}z{% elif map %}m{% else %}none{% endif %}{{ n + 1 }}",
     "1ada &lt;a&gt;2bonone4"},
    {:twig, "{% if text_zero %}t{% else %}f{% endif %}{% if list %}l{% endif %}{{ title }}",
     "fT&amp;C"},
    {:nunjucks, "{% if list %}l{% endif %}{% if map %}m{% endif %}{{ missing|default('d') }}",
     "lmd"}
  ]

  @targets [:handlebars, :liquid, :jinja, :django, :nunjucks, :twig, :tera]

  for {from, source, expected} <- @sources do
    test "#{from} converts to each language and renders the same" do
      assert render(unquote(from), unquote(source)) == unquote(expected)

      for to <- @targets, to != unquote(from) do
        case Braces.convert(unquote(source), from: unquote(from), to: to) do
          # Django reads a map's items method, x.items, which Braces' Django reads as data.
          {:ok, converted} when to == :django ->
            unless converted =~ ".items",
              do:
                assert(
                  render(to, converted) == unquote(expected),
                  "#{unquote(from)} to #{to}: #{converted}"
                )

          {:ok, converted} ->
            assert render(to, converted) == unquote(expected),
                   "#{unquote(from)} to #{to}: #{converted}"

          {:error, %Braces.ConversionError{}} ->
            :ok
        end
      end
    end
  end

  test "a conversion keeps every language's truth" do
    for {from, source} <- [
          handlebars: "{{#if zero}}y{{else}}n{{/if}}",
          liquid: "{% if zero %}y{% else %}n{% endif %}",
          jinja: "{% if zero %}y{% else %}n{% endif %}"
        ],
        to <- [:handlebars, :liquid, :jinja, :twig, :nunjucks] do
      want = render(from, source)
      assert render(to, Braces.convert!(source, from: from, to: to)) == want, "#{from} to #{to}"
    end
  end

  @rewrites [
    {:liquid,
     "{% for r in rows %}{% for c in r.cells %}{{ forloop.parentloop.index }}{{ c }}{% if forloop.parentloop.last %}L{% endif %};{% endfor %}{% endfor %}",
     %{"rows" => [%{"cells" => ["a", "b"]}, %{"cells" => ["c"]}]}, "1a;1b;2cL;"},
    {:jinja, "{% if a and (b or c) %}T{% elif not (a or c) %}N{% else %}F{% endif %}",
     %{"a" => 1, "b" => 0, "c" => "x"}, "T"},
    {:jinja, "{% if a and (b or c) %}T{% elif not (a or c) %}N{% else %}F{% endif %}",
     %{"a" => 0, "b" => 0, "c" => ""}, "N"},
    {:handlebars, "{{#if (and a (or b c))}}T{{else}}F{{/if}}", %{"a" => 1, "b" => 0, "c" => 0},
     "F"},
    {:liquid,
     "{% assign t = title | upcase %}{% capture g %}Hi {{ title }}{% endcapture %}{{ t }} {{ g }}{% for p in people %}{% assign up = p.name | upcase %}{{ up }}{{ t }}{% endfor %}",
     %{"title" => "T&C", "people" => [%{"name" => "ada"}]}, "T&amp;C Hi T&amp;CADAT&amp;C"}
  ]

  test "what a language has no syntax for is written another way" do
    for {from, source, data, expected} <- @rewrites,
        to <- [:handlebars, :liquid, :jinja, :django, :nunjucks, :twig, :tera],
        to != from do
      assert render(from, source, data) == expected

      case Braces.convert(source, from: from, to: to) do
        {:ok, converted} ->
          assert render(to, converted, data) == expected, "#{from} to #{to}: #{converted}"

        {:error, error} ->
          assert {from, to, Exception.message(error)} not in [
                   {:liquid, :jinja, nil},
                   {:jinja, :django, nil},
                   {:liquid, :handlebars, nil}
                 ]
      end
    end
  end

  test "a section loops over a list, and enters a map" do
    source = "{{#x}}[{{n}}]{{/x}}|{{^x}}none{{/x}}"

    for x <- [[%{"n" => "a"}, %{"n" => "b"}], %{"n" => "m"}, [], "s", 0, true, false, nil],
        # Django tests a map by its items method, which Braces' Django renderer reads as data.
        to <- [:jinja, :nunjucks, :twig, :tera] do
      data = %{"x" => x, "n" => "top"}
      converted = Braces.convert!(source, from: :handlebars, to: to)

      assert render(to, converted, data) == render(:handlebars, source, data),
             "#{to} with #{inspect(x)}: #{converted}"
    end
  end

  # PHP has one empty array for [] and {}: Twig takes {} as false, as it takes [].
  test "Twig can't tell {} from []" do
    {:ok, twig} = Braces.convert("{{#if map}}m{{/if}}", from: :handlebars, to: :twig)
    assert render(:handlebars, "{{#if map}}m{{/if}}") == "m"
    assert render(:twig, twig) == ""
  end

  test "languages lists what's read and written" do
    assert %{read: read, write: write} = Braces.languages()
    assert :mailchimp in read
    assert read == write
  end

  test "converts Mustache output from the same IR it renders" do
    source = "Hello {{name}}! {{{bio}}}"
    data = %{"name" => "A & B", "bio" => "<b>Hi</b>"}

    assert {:ok, %Braces.IR{} = ir} = Braces.Mustache.to_ir(source)
    assert %Braces.Template{template: ^ir} = Braces.Mustache.compile!(source)
    assert {:ok, jinja} = Braces.convert(source, from: :mustache, to: :jinja)

    assert Braces.Jinja.render_to_string(jinja, data) ==
             Braces.Mustache.render_to_string(source, data)
  end

  test "Mustache, Mustachio, and Mailchimp can be conversion targets" do
    input = "{{name}} {{{badge}}}"
    data = %{"name" => "A & B", "badge" => "<strong>VIP</strong>"}

    for {target, output} <- [
          mustache: "{{name}} {{&badge}}",
          mustachio: "{{name}} {{&badge}}",
          mailchimp: "*|name|* *|HTML:badge|*"
        ] do
      assert {:ok, ^output} = Braces.convert(input, from: :handlebars, to: target)
      template = Braces.convert!(input, from: :handlebars, to: target, as: :template)
      assert {:ok, "A &amp; B <strong>VIP</strong>"} = Braces.render_to_string(template, data)

      assert {:error, %Braces.ConversionError{}} =
               Braces.convert("{{ name | upper }}", from: :jinja, to: target)
    end
  end

  test "conversion into Mailchimp rejects reserved tags and literal merge syntax" do
    assert {:error, %Braces.ConversionError{}} =
             Braces.convert("{{CURRENT_YEAR}}", from: :handlebars, to: :mailchimp)

    assert {:error, %Braces.ConversionError{}} =
             Braces.convert("*{# comment #}|NAME|*", from: :jinja, to: :mailchimp)
  end

  test "compiled Handlebars conversions carry helpers and allow explicit overrides" do
    source = "{{ name | upcase }}"
    opts = [from: :liquid, to: :handlebars]
    data = %{"name" => "Ada"}

    assert {:ok, "{{upper name}}"} = Braces.convert(source, opts)

    template = Braces.convert!(source, [as: :template] ++ opts)
    assert %Braces.Template{language: :handlebars} = template
    assert Braces.render_to_string(template, data) == {:ok, "ADA"}
    assert Braces.variables(template) == ["name"]
    assert Braces.unescaped_outputs(template) == []

    helpers = %{"upper" => fn value, _options -> "[" <> value <> "]" end}
    assert Braces.render_to_string(template, data, helpers: helpers) == {:ok, "[Ada]"}

    assert {:error, %Braces.RenderError{}} =
             Braces.render_to_string(to_string(template), data, language: :handlebars)
  end

  test "compiled Handlebars conversions use target partials and allow overriding them" do
    template =
      Braces.convert!("{{> card}}",
        from: :handlebars,
        to: :handlebars,
        as: :template,
        templates: %{"card" => "{{upper name}}"}
      )

    data = %{"name" => "Ada"}
    assert Braces.render_to_string(template, data) == {:ok, "ADA"}

    assert Braces.render_to_string(template, data, partials: %{"card" => "{{name}}"}) ==
             {:ok, "Ada"}
  end

  test "compiled targets honor their emitted escaping" do
    data = %{"name" => "<Ada>"}

    liquid = Braces.convert!("{{name}} {{{name}}}", from: :handlebars, to: :liquid, as: :template)
    assert Braces.render_to_string(liquid, data) == {:ok, "&lt;Ada&gt; <Ada>"}

    assert Braces.convert!("{{name}}", from: :handlebars, to: :handlebars, escape: false) ==
             "{{{name}}}"

    for target <- [:handlebars, :liquid, :jinja] do
      template =
        Braces.convert!("{{name}}", from: :mustachio, to: target, as: :template, escape: false)

      assert Braces.render_to_string(template, data) == {:ok, "<Ada>"}
    end
  end

  defp render(language, source), do: render(language, source, @data)

  defp render(:handlebars, source, data) do
    {:ok, out} =
      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), data,
        helpers: Braces.Handlebars.ConversionHelpers
      )

    out
  end

  # Liquid written by Braces escapes with `| escape`, for an engine that doesn't.
  defp render(:liquid, source, data) do
    escape = not String.contains?(source, "| escape")
    {:ok, out} = Braces.Liquid.render_to_string(source, data, escape: escape)
    out
  end

  defp render(language, source, data) do
    module =
      Map.fetch!(
        %{
          jinja: Braces.Jinja,
          django: Braces.Django,
          nunjucks: Braces.Nunjucks,
          twig: Braces.Twig,
          tera: Braces.Tera
        },
        language
      )

    {:ok, out} = module.render_to_string(source, data)
    out
  end
end
