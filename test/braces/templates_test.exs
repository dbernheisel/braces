defmodule Braces.TemplatesTest do
  @moduledoc """
  Layouts, blocks and includes: rendered with `templates:` as Jinja and LiquidJS render them,
  and converted between languages.
  """
  use ExUnit.Case, async: true

  alias Braces.{JinjaPy, LiquidJS}

  @jinja_templates %{
    "base" =>
      "<h>{% block title %}Base{% endblock %}</h>{% block body %}B{% for i in xs %}{% block item scoped %}{{ i }}{% endblock %}{% endfor %}{% endblock %}{{ q }}",
    "mid" =>
      ~s|{% extends "base" %}{% block title %}Mid {% block sub %}s{% endblock %}{% endblock %}|,
    "inc" => "{% set y = 9 %}inc {{ x }}{{ q }}{{ y }}",
    "card" => "<c>{{ a }}|{{ x }}</c>",
    "deep" => ~s|[{% include "card" %}]|
  }

  @jinja [
    ~s|{% extends "base" %}{% block title %}T{% endblock %}loose{% set q = 3 %}|,
    ~s|{% set q = 3 %}{% extends "base" %}|,
    ~s|before{% extends "base" %}after|,
    ~s|{% extends "base" %}{% block body %}{{ super() }}+{% endblock %}|,
    ~s|{% extends "mid" %}{% block sub %}S{% endblock %}|,
    ~s|{% extends "mid" %}{% block title %}TT{{ super() }}{% endblock %}|,
    ~s|{% extends "mid" %}{% block body %}{{ super() }}!{% endblock %}|,
    ~s|{% extends "base" %}{% block item %}[{{ i }}]{% endblock %}|,
    ~s|{% extends "base" %}{% block title %}{% include "card" %}{% endblock %}|,
    ~s|{% include "inc" %}{{ y }}|,
    ~s|{% set q = 7 %}{% include "inc" %}|,
    ~s|{% for q in ys %}{% include "inc" %}{% endfor %}|,
    ~s|{% include "inc" without context %}|,
    ~s|A{% include "missing" ignore missing %}B|,
    ~s|{% include "inc" ignore missing with context %}|,
    ~s|{% include "inc" ignore missing without context %}|,
    ~s|{% include ["missing", "card", "inc"] ignore missing %}|,
    ~s|A{% include ["missing", "absent"] ignore missing %}B|,
    ~s|{% set a = 2 %}{% include "deep" %}|,
    ~s|{% block foo %}standalone{% endblock %}|,
    ~s|{% set i = 4 %}{% block b %}{% set i = 2 %}{{ i }}{% endblock %}{{ i }}|,
    ~s|{% extends "base" %}{% set q = 1 %}{% block title %}{% set q = 2 %}{{ q }}{% endblock %}|
  ]

  @liquid_templates %{
    "base" =>
      "<h>{% block title %}Base{% endblock %}</h>[{% block %}{% endblock %}]{% block body %}B{% endblock %}",
    "mid" =>
      ~s|{% layout "base" %}{% block title %}Mid {% block sub %}s{% endblock %}{% endblock %}{% block body %}MB{% endblock %}|,
    "card" => "<c>{{ a }}|{{ x }}</c>",
    "inc" => "{% assign y = 9 %}inc {{ x }}",
    "product" => "<p>{{ product.name }}</p>"
  }

  @liquid [
    ~s|{% layout "base" %}{% block title %}T{% endblock %}loose|,
    ~s|{% layout "base" %}{% block body %}{{ block.super }}+{% endblock %}|,
    ~s|{% layout "mid" %}{% block sub %}S{% endblock %}|,
    ~s|{% layout "mid" %}{% block title %}TT{% endblock %}{% block sub %}S{% endblock %}|,
    ~s|before{% layout "base" %}after|,
    ~s|{% assign q = 1 %}{% layout "base" %}{% block body %}{{ q }}{% endblock %}|,
    ~s|{% render "card", a: 2 %}|,
    ~s|{% include "card", a: 2 %}|,
    ~s|{% include "inc" %}{{ y }}|,
    ~s|{% render "inc" %}{{ y }}|,
    ~s|{% render "card" with 5 as a %}|,
    ~s|{% render "product" with p %}|,
    ~s|{% include "product" with p %}|,
    ~s|{% for z in xs %}{% include "card", a: z %}{% endfor %}|,
    ~s|{% block foo %}standalone{% endblock %}|
  ]

  @data %{"x" => 1, "xs" => [1, 2], "ys" => [5, 6], "p" => %{"name" => "P"}}

  setup_all do
    %{
      jinja: JinjaPy.render_many(Enum.map(@jinja, &{&1, @data, @jinja_templates})),
      liquid: LiquidJS.render_many(Enum.map(@liquid, &{&1, @data, templates: @liquid_templates}))
    }
  end

  describe "Jinja" do
    for {template, index} <- Enum.with_index(@jinja) do
      @template template
      @index index

      test "renders #{@template} as Jinja does", %{jinja: expected} do
        assert Braces.Jinja.render_to_string(@template, @data,
                 templates: @jinja_templates,
                 escape: false
               ) == Enum.at(expected, @index)
      end
    end
  end

  test "ignore missing preserves errors in existing templates" do
    source = ~s|{% include "optional" ignore missing %}|

    assert {:error, %Braces.ParseError{description: description}} =
             Braces.Jinja.compile(source, templates: %{"optional" => "{% invalid %}"})

    assert description =~ "invalid"

    assert {:error, %Braces.ParseError{description: description}} =
             Braces.Jinja.compile(source, templates: %{"optional" => ~s|{% include "needed" %}|})

    assert description =~ ~s|"needed" isn't one of the templates given|

    assert {:ok, ""} = Braces.Jinja.render_to_string(source, %{}, templates: fn _ -> :error end)
  end

  test "Jinja conversion preserves ignore missing" do
    source = ~s|{% include "optional" ignore missing without context %}|
    assert Braces.convert(source, from: :jinja, to: :jinja) == {:ok, source}

    assert {:error, %Braces.ConversionError{}} =
             Braces.convert(source, from: :jinja, to: :liquid)
  end

  test "Nunjucks imports named macros with the caller's context" do
    source = ~s|{% from "labels.njk" import title as heading with context %}{{ heading() }}|
    templates = %{"labels.njk" => "{% macro title() %}{{ title_text }}{% endmacro %}"}

    assert Braces.Nunjucks.render_to_string(source, %{"title_text" => "Tea"},
             templates: templates
           ) ==
             {:ok, "Tea"}

    assert Braces.convert(source, from: :nunjucks, to: :nunjucks) == {:ok, source}

    assert {:error, %Braces.ParseError{}} =
             Braces.Nunjucks.compile("{% for x in xs %}{% break %}{% endfor %}")
  end

  test "Twig imports macros by namespace and name" do
    templates = %{"labels" => "{% macro badge(name) %}[{{ name }}]{% endmacro %}"}

    source =
      ~s|{% import "labels" as l %}{% from "labels" import badge as b %}{{ l.badge("A") }}{{ b("B") }}|

    assert Braces.Twig.render_to_string(source, %{}, templates: templates) == {:ok, "[A][B]"}
  end

  test "Twig embed overrides blocks in an independent scope" do
    templates = %{"card" => ~s|<p>{% block body %}{{ label }}{% endblock %}</p>|}

    source =
      ~s|{% set secret = "hidden" %}{% embed "card" with {label: safe_label} only %}| <>
        ~s|{% block body %}{% set suffix = "!" %}{{ parent() }}{{ suffix }}{{ secret }}{% endblock %}| <>
        ~s|{% endembed %}{{ suffix }}{% embed "missing" ignore missing %}{% endembed %}|

    data = %{"safe_label" => "<Ada>"}

    assert Braces.Twig.render_to_string(source, data, templates: templates) ==
             {:ok, "<p>&lt;Ada&gt;!</p>"}

    assert {:ok, compiled} =
             Braces.convert(source, from: :twig, to: :twig, as: :template, templates: templates)

    assert Braces.render_to_string(compiled, data) == {:ok, "<p>&lt;Ada&gt;!</p>"}
  end

  describe "Liquid" do
    for {template, index} <- Enum.with_index(@liquid) do
      @template template
      @index index

      test "renders #{@template} as LiquidJS does", %{liquid: expected} do
        assert Braces.Liquid.render_to_string(@template, @data,
                 templates: @liquid_templates,
                 escape: false
               ) == Enum.at(expected, @index)
      end
    end
  end

  describe "templates:" do
    test "takes compiled templates of other languages and a function of names" do
      card = Braces.Django.compile!("<c>{{ a }}</c>")

      assert Braces.Jinja.render_to_string(~s|{% include "card" %}|, %{"a" => 1},
               templates: %{"card" => card}
             ) == {:ok, "<c>1</c>"}

      load = fn
        "card" -> {:ok, "<c>{{ a }}</c>"}
        _name -> :error
      end

      assert Braces.Jinja.render_to_string(~s|{% include "card" %}|, %{"a" => 2}, templates: load) ==
               {:ok, "<c>2</c>"}
    end

    test "escapes included templates as the template escapes" do
      assert Braces.Jinja.render_to_string(~s|{% include "card" %}|, %{"a" => "<b>"},
               templates: %{"card" => "{{ a }}"}
             ) == {:ok, "&lt;b&gt;"}
    end

    test "takes only templates whose values are true and false as its own are" do
      assert {:error, error} =
               Braces.Jinja.compile(~s|{% include "card" %}|,
                 templates: %{"card" => Braces.Liquid.compile!("{{ a }}")}
               )

      assert error.description =~ "true and false differently"
    end

    test "errors where a template is extended or included" do
      for {template, templates, message} <- [
            {~s|a\n{% include "x" %}|, %{}, ~s|"x" isn't one of the templates given on line 2|},
            {"{% include name %}", %{}, "a template named by a value"},
            {~s|{% include "a" %}|, %{"a" => ~s|{% include "a" %}|},
             ~s|"a" includes or extends itself|},
            {"{{ super() }}", %{}, "super() is outside a block"},
            {~s|{% include "a" %}|, %{"a" => "{% if %}"}, ~s|"a", line 1, column 0:|},
            {"{% for i in xs %}{% block b %}{% endblock %}{% endfor %}", %{}, "only when scoped"}
          ] do
        assert {:error, error} = Braces.Jinja.compile(template, templates: templates)
        assert Exception.message(error) =~ message
      end
    end

    test "a sigil has no templates to extend or include" do
      assert_raise CompileError, ~r/"x" isn't one of the templates given/, fn ->
        Code.eval_string(~S'''
        import Braces.Jinja, only: :sigils
        ~JINJA'{% include "x" %}'
        ''')
      end
    end
  end

  describe "Braces.convert/2" do
    test "writes layouts, blocks and includes in each language" do
      jinja = ~s|{% extends "base.html" %}{% block title %}T {{ super() }}{% endblock %}|

      assert Braces.convert(jinja, from: :jinja, to: :liquid) ==
               {:ok,
                ~s|{% layout "base.html" %}{% block title %}T {{ block.super }}{% endblock %}|}

      assert Braces.convert(jinja, from: :jinja, to: :twig) ==
               {:ok, ~s|{% extends "base.html" %}{% block title %}T {{ parent() }}{% endblock %}|}

      assert Braces.convert(jinja, from: :jinja, to: :django) ==
               {:ok,
                ~s|{% extends "base.html" %}{% block title %}T {{ block.super }}{% endblock %}|}

      assert Braces.convert(~s|{% render "card", a: x %}{% include "card" %}|,
               from: :liquid,
               to: :twig
             ) == {:ok, ~s|{% include "card" with {a: x} only %}{% include "card" %}|}
    end

    test "writes Handlebars' layouts as partial blocks with inline partials" do
      liquid = ~s|<h>{% block title %}B{% endblock %}</h>[{% block %}{% endblock %}]|

      assert Braces.convert(liquid, from: :liquid, to: :handlebars) ==
               {:ok, "<h>{{#> title}}B{{/title}}</h>[{{> @partial-block}}]"}

      page = ~s|{% layout "base.html" %}{% block title %}T{% endblock %}rest|
      handlebars = ~s|{{#> [base.html]}}{{#*inline "title"}}T{{/inline}}rest{{/[base.html]}}|
      assert Braces.convert(page, from: :liquid, to: :handlebars) == {:ok, handlebars}
      assert Braces.convert(handlebars, from: :handlebars, to: :liquid) == {:ok, page}

      assert Braces.convert(~s|{% render "card", a: x %}|, from: :liquid, to: :handlebars) ==
               {:ok, "{{> card null a=x}}"}

      assert {:error, error} =
               Braces.convert(~s|{% extends "b" %}{% block t %}{{ super() }}{% endblock %}|,
                 from: :jinja,
                 to: :handlebars
               )

      assert error.description =~ "Handlebars has no way"
    end

    test "the Handlebars a Liquid layout converts to renders as LiquidJS renders it" do
      to_handlebars = fn liquid ->
        {:ok, handlebars} = Braces.convert(liquid, from: :liquid, to: :handlebars)
        Braces.Handlebars.compile!(handlebars)
      end

      partials =
        Map.new(Map.take(@liquid_templates, ["base", "card"]), fn {k, v} ->
          {k, to_handlebars.(v)}
        end)

      for liquid <- [
            ~s|{% layout "base" %}{% block title %}T{% endblock %}loose|,
            ~s|{% render "card", a: 2 %}|
          ] do
        assert Braces.Handlebars.render_to_string(to_handlebars.(liquid), @data,
                 partials: partials
               ) ==
                 LiquidJS.render(liquid, @data, templates: @liquid_templates)
      end
    end
  end
end
