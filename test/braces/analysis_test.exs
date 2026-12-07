defmodule Braces.AnalysisTest do
  use ExUnit.Case, async: true

  defp variables(module, source), do: source |> module.compile!() |> Braces.variables()

  defp unescaped(module, source) do
    for found <- source |> module.compile!() |> Braces.unescaped_outputs(),
        do: {found.name, found.line, found.column}
  end

  describe "variables/2" do
    test "follows loops, assigns and Liquid's list properties" do
      assert variables(
               Braces.Liquid,
               "{% for x in xs.first.ys %}{{ x.z }}{{ forloop.index }}{% endfor %}" <>
                 "{% assign a = b.c %}{{ a.d }}{{ e.size }}{% capture f %}{{ g }}{% endcapture %}{{ f }}" <>
                 "{{ h | where: 'k', i }}"
             ) == ["b.c.d", "e", "g", "h", "i", "xs[].ys[].z"]
    end

    test "follows the Jinja family's loops, set and with, but not macro parameters" do
      assert variables(
               Braces.Jinja,
               "{% for k, v in m.items() %}{{ v.n }}{{ loop.index }}{% endfor %}" <>
                 "{% set y = q.r %}{{ y.s }}{% macro f(p) %}{{ p.x }}{% endmacro %}{{ f(t) }}" <>
                 "{% with z = w %}{{ z.u }}{% endwith %}{{ items|map(attribute='a')|join }}"
             ) == ["items", "m[].n", "q.r.s", "t", "w.u"]

      assert variables(
               Braces.Django,
               "{% for i in items %}{{ forloop.counter }}{{ i.name }}{% endfor %}"
             ) ==
               ["items[].name"]

      assert variables(Braces.Twig, "{{ a ?? b.c }}{% for i in d %}{{ i }}{% endfor %}") ==
               ["a", "b.c", "d[]"]
    end

    test "includes the templates a template renders" do
      template =
        Braces.Jinja.compile!(~s({% extends "base" %}{% block b %}{{ x }}{% endblock %}),
          templates: %{"base" => "{{ title }}{% block b %}{% endblock %}"}
        )

      assert Braces.variables(template) == ["title", "x"]
    end

    test "Mustache, Mailchimp, Mustachio and Handlebars" do
      assert variables(Braces.Mustache, "{{a}} {{{b.c}}} {{#items}}{{name}}{{/items}}") ==
               ["a", "b.c", "items.name"]

      assert variables(Braces.Mailchimp, "*|FNAME|* *|IF:ORDERS > 1|*x*|END:IF|*") ==
               ["FNAME", "ORDERS"]

      assert variables(Braces.Mustachio, "{{#each items}}{{title}}{{/each}}") ==
               ["items[].title"]

      assert variables(Braces.Handlebars, "{{#each items}}{{title}}{{/each}}") ==
               ["items[].title"]
    end
  end

  describe "unescaped_outputs/2" do
    test "values written as they are, in each language" do
      assert unescaped(
               Braces.Liquid,
               "{{ a | escape }}{{ b | raw }}{% capture c %}x{% endcapture %}{{ c }}"
             ) ==
               [{"b", 1, 16}]

      assert unescaped(
               Braces.Jinja,
               "{{ a|safe }}{{ b|e }}{% autoescape false %}{{ c.d }}{% endautoescape %}\n" <>
                 "{% with z = w %}{{ z.u|safe }}{% endwith %}{% macro m() %}{{ x }}{% endmacro %}{{ m() }}"
             ) == [{"a", 1, 0}, {"c.d", 1, 43}, {"w.u", 2, 16}]

      assert unescaped(Braces.Django, "{{ a }}{{ b|safe }}") == [{"b", 1, 7}]
      assert unescaped(Braces.Twig, "{{ a|raw }}") == [{"a", 1, 0}]

      assert unescaped(Braces.Mustache, "{{a}}\n {{{b.c}}} {{&d}}") == [
               {"b.c", 2, 1},
               {"d", 2, 11}
             ]

      assert unescaped(Braces.Mailchimp, "*|FNAME|* *|HTML:BIO|*") == [{"BIO", nil, nil}]
      assert unescaped(Braces.Handlebars, "{{a}} {{{b}}}") == [{"b", 1, 6}]
    end

    test "nothing, when every value is escaped" do
      assert unescaped(Braces.Liquid, "{{ a | escape }}{{ 'x' | raw }}") == []
      assert unescaped(Braces.Liquid, "{{ a }}") == [{"a", 1, 0}]
      assert unescaped(Braces.Jinja, "{{ a }}{{ '<b>'|safe }}") == []
    end
  end
end
