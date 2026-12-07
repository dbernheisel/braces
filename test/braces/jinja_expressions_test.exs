defmodule Braces.JinjaExpressionsTest do
  # Macros, {% call %}, inline if, list and map literals, range, and break and continue,
  # rendered as Jinja renders them, and in Jinja's relatives.
  use ExUnit.Case, async: true

  @data %{"x" => "X", "y" => false, "xs" => [1, 2, 3], "n" => 4, "html" => "<b>"}

  defp assert_jinja(templates) do
    expected = Braces.JinjaPy.render_many(Enum.map(templates, &{&1, @data}))

    for {template, expected} <- Enum.zip(templates, expected) do
      {:ok, expected} = expected

      assert Braces.Jinja.render_to_string(template, @data, escape: false) == {:ok, expected},
             template
    end
  end

  describe "Jinja" do
    test "imports a namespace or selected macros with the requested context" do
      source =
        "{% set suffix = '!' %}{% import 'labels' as labels %}" <>
          "{% from 'labels' import badge as show with context %}" <>
          "{{ labels.badge('tea') }}|{{ show('cake') }}"

      templates = %{
        "labels" =>
          "imported template text{% set start = '[' %}" <>
            "{% macro _label(name) %}{{ start }}{{ name }}{{ suffix|default('?') }}]{% endmacro %}" <>
            "{% macro badge(name) %}{{ _label(name) }}{% endmacro %}"
      }

      assert Braces.JinjaPy.render(source, %{}, templates) == {:ok, "[tea?]|[cake!]"}

      assert Braces.Jinja.render_to_string(source, %{}, templates: templates, escape: false) ==
               {:ok, "[tea?]|[cake!]"}

      assert {:ok, compiled} =
               Braces.convert(source,
                 from: :jinja,
                 to: :jinja,
                 as: :template,
                 templates: templates
               )

      assert {:ok, "[tea?]|[cake!]"} = Braces.render_to_string(compiled, %{})
    end

    test "a conditional parent receives the template's block overrides" do
      source =
        "before{% if use_parent %}{% extends 'parent' %}{% endif %}" <>
          "[{% block body %}{{ name }}{% endblock %}]after"

      template =
        Braces.Jinja.compile!(source,
          templates: %{"parent" => "<main>{% block body %}{% endblock %}</main>"}
        )

      assert {:ok, "before<main>Ada</main>"} =
               Braces.Jinja.render_to_string(template, %{"use_parent" => true, "name" => "Ada"})

      assert {:ok, "before[Ada]after"} =
               Braces.Jinja.render_to_string(template, %{"use_parent" => false, "name" => "Ada"})
    end

    test "list pop updates aliases for one render and accepts an index" do
      source =
        "{% set alias = values %}{{ alias.pop(0) }}|{{ values|join(',') }}|{{ [7,8].pop() }}"

      template = Braces.Jinja.compile!(source)
      data = %{"values" => [1, 2, 3]}

      assert {:ok, "1|2,3|8"} = Braces.Jinja.render_to_string(template, data)
      assert {:ok, "1|2,3|8"} = Braces.Jinja.render_to_string(template, data)

      assert {:error, %Braces.RenderError{description: "List pop index is out of range"}} =
               Braces.Jinja.render_to_string(template, %{"values" => []})
    end

    test "dynamic autoescape is scoped and explicit escape filters still run" do
      template =
        "{% autoescape flag %}{{ x }}|{{ x|escape }}|" <>
          "{% autoescape false %}{{ x }}{% endautoescape %}|{{ x }}{% endautoescape %}|{{ x }}"

      assert {:ok, "&lt;b&gt;|&lt;b&gt;|<b>|&lt;b&gt;|<b>"} =
               Braces.Jinja.render_to_string(template, %{"flag" => true, "x" => "<b>"},
                 escape: false
               )

      assert {:ok, "<b>|&lt;b&gt;|<b>|<b>|<b>"} =
               Braces.Jinja.render_to_string(template, %{"flag" => false, "x" => "<b>"},
                 escape: false
               )

      source = "{% autoescape flag %}{{ x }}{% endautoescape %}"
      assert [%{name: "x"}] = Braces.unescaped_outputs(Braces.Jinja.compile!(source))

      assert {:ok, compiled} = Braces.convert(source, from: :jinja, to: :jinja, as: :template)

      assert {:ok, "&lt;b&gt;"} =
               Braces.render_to_string(compiled, %{"flag" => true, "x" => "<b>"})

      assert {:error, %Braces.ConversionError{}} =
               Braces.convert(source, from: :jinja, to: :handlebars)
    end

    test "xmlattr keeps literal key order and uses the last value for duplicate keys" do
      template = ~s({{ {'z': 'old', 'a': '<&', 'z': 'new'} | xmlattr }})

      assert Braces.Jinja.render_to_string(template, %{}) ==
               {:ok, ~s( z="new" a="&lt;&amp;")}
    end

    test "a loop over explicit none errors while a missing value is empty" do
      assert {:error, %Braces.RenderError{description: "None is not iterable"}} =
               Braces.Jinja.render_to_string("{% for item in none %}x{% endfor %}", %{})

      assert {:ok, "empty"} =
               Braces.Jinja.render_to_string(
                 "{% for item in missing %}x{% else %}empty{% endfor %}",
                 %{}
               )
    end

    test "undefined values interpolate as empty but error on lookup or arithmetic" do
      assert {:ok, "|fallback|"} =
               Braces.Jinja.render_to_string(
                 "{{ missing }}|{{ missing | default('fallback') }}|{{ 1 if false }}",
                 %{}
               )

      for source <- ["{{ missing.attribute }}", "{{ (1 if false).bar }}", "{{ missing - 1 }}"] do
        assert {:error, %Braces.RenderError{}} = Braces.Jinja.render_to_string(source, %{})
      end
    end

    test "macros: arguments, defaults, keywords, the template's variables, and their own" do
      assert_jinja([
        "{% set g = 1 %}{% macro m(a, b=2) %}{{ a }}{{ b }}{{ g }}{{ x }}{% endmacro %}{{ m(1) }}{{ m(1, b=3) }}{{ m(a=5) }}",
        "{% macro m(a) %}{% set x = a %}{{ x }}{% endmacro %}{{ m(2) }}{{ x }}",
        "{% for i in xs %}{% macro m() %}{{ i }}{% endmacro %}{{ m() }}{% endfor %}",
        ~s|{% macro li(item, cls='a') -%}<li class="{{ cls }}">{{ item }}</li>{%- endmacro %}| <>
          "{% for i in xs %}{{ li(i, cls='b' if loop.first else 'c') }}{% endfor %}"
      ])
    end

    test "call blocks, with the caller's arguments" do
      assert_jinja([
        "{% macro m() %}[{{ caller() }}]{% endmacro %}{% call m() %}in{{ x }}{% endcall %}",
        "{% macro m(a) %}[{{ caller(3) }}{{ a }}]{% endmacro %}{% call(n) m(1) %}in{{ n }}{% endcall %}",
        "{% macro list(items) %}{% for i in items %}<li>{{ caller(i) }}</li>{% endfor %}{% endmacro %}" <>
          "{% call(item) list(xs) %}{{ item * 2 }}{% endcall %}"
      ])
    end

    test "a macro's output isn't escaped again, and its values are" do
      template = "{% macro m(a) %}<p>{{ a }}</p>{% endmacro %}{{ m(html) }}"
      assert Braces.Jinja.render_to_string(template, @data) == {:ok, "<p>&lt;b&gt;</p>"}
    end

    test "inline if" do
      assert_jinja([
        "{{ 'a' if x else 'b' }}|{{ 'a' if y }}|{{ 'a' if not x else 'b' if y else 'c' }}",
        "{% set v = n if n > 3 else 0 %}{{ v }}"
      ])
    end

    test "lists, tuples and maps" do
      assert_jinja([
        "{{ [1, 'a', x]|join(',') }}|{{ (1, 2)|length }}|{{ [3, 1, 2]|first }}|{{ []|length }}",
        "{% set d = {'k': [1, 2], 'x': x} %}{% for v in d.k %}{{ v }}{% endfor %}{{ d.x }}",
        "{% for k, v in {'a': 1, 'b': 2}.items() %}{{ k }}={{ v }} {% endfor %}",
        "{% for i in [1, 2,] %}{{ i }}{% endfor %}"
      ])
    end

    test "tag closers inside quoted strings and nested maps" do
      assert_jinja([
        "{{ {'outer': {'inner': '}}'}}.outer.inner }}",
        "{% set value = 'café %}' %}{{ value }}"
      ])
    end

    test "range" do
      assert_jinja([
        "{% for i in range(3) %}{{ i }}{% endfor %}|{% for i in range(1, 7, 2) %}{{ i }}{% endfor %}",
        "{% for i in range(3, 0, -1) %}{{ i }}{% endfor %}|{% for i in range(n) %}{{ i }}{% endfor %}",
        "{{ range(2, 5)|join(',') }}|{% for i in range(0) %}{{ i }}{% else %}none{% endfor %}"
      ])
    end

    test "loop filters, counted by loop and else as Jinja counts them" do
      assert_jinja([
        "{% for x in xs if x is odd %}{{ loop.index }}:{{ x }}/{{ loop.length }}{{ '!' if loop.last }} {% endfor %}",
        "{% for x in xs if x > 9 %}{{ x }}{% else %}none{% endfor %}",
        "{% for k, v in {'a': 1, 'b': 0}.items() if v %}{{ k }}{% endfor %}",
        "{% for x in xs|reverse if x > 1 %}{{ x }}{% endfor %}",
        "{% for x in xs if x > 1 if x < 3 %}{{ x }}{% endfor %}"
      ])
    end

    test "break and continue, as Jinja's loopcontrols extension has them" do
      assert_jinja([
        "{% for i in range(5) %}{% if i == 3 %}{% break %}{% endif %}{% if i == 1 %}{% continue %}{% endif %}{{ i }}{% endfor %}",
        "{% for i in xs %}{% for j in xs %}{% if j > i %}{% break %}{% endif %}{{ j }}{% endfor %};{% endfor %}"
      ])

      assert {:error, %Braces.ParseError{description: "{% break %} is only allowed in a loop"}} =
               Braces.Jinja.compile("{% break %}")
    end

    test "values written as Python writes them, and / dividing to a float" do
      assert_jinja([
        "{{ 2.5 }} {{ 3.0 }} {{ 1e20 }} {{ 0.00001 }} {{ y }} {{ 1 == 1 }}",
        "{{ ['a', \"it's\", 1, true] }} {{ {'k': [1.0]} }} {{ [1, 2] ~ 'x' }}",
        "{{ 3 / 2 }} {{ 4 / 2 }} {{ [1, true]|join('-') }}",
        "{{ html }} {{ '\"q\"'|e }} {{ 1_000 }} {{ 0x1F }} {{ 0o17 }} {{ 0b101 }} {{ 2.5e-3 }}"
      ])
    end

    test "keys read off literals and computed values, and computed keys" do
      assert_jinja([
        "{{ [1, 2, 3].0 }}|{{ [[1]].0.0 }}|{{ {'a': 5}.a }}|{{ {'a': 5}['a'] }}",
        "{{ xs[n - 3] }}|{{ ('ab' ~ 'c')[1] }}|{% set m = {'k': {'y': x}} %}{{ m.k['y'] }}",
        "{{ -1|abs }}|{{ -n|abs }}|{{ -xs.0 }}|{{ 'a\\tb\\n' }}"
      ])
    end

    test "sort: reverse, case_sensitive, attribute, and a map's keys" do
      assert_jinja([
        "{{ ['b', 'A', 'c', 'a']|sort|join }}|{{ ['b', 'A']|sort(case_sensitive=true)|join }}|{{ xs|sort(true)|join }}",
        "{% for p in [{'n': 'bo'}, {'n': 'Al'}]|sort(attribute='n') %}{{ p.n }}{% endfor %}|{{ {'z': 1, 'y': 2}|sort|join }}"
      ])
    end

    test "comparison and type tests" do
      assert_jinja([
        "{{ 2 is le 2 }}{{ 2 is lt n }}{{ 2 is ge 3 }}{{ 2 is ne 2 }}{{ x is eq 'X' }}{{ n is greaterthan 1 }}",
        "{{ 'o' is in 'foo' }}{{ 1 is in xs }}{{ 3 is not in [1, 2] }}{{ n is divisibleby 2 }}",
        "{{ y is boolean }}{{ n is integer }}{{ 2.5 is float }}{{ x is upper }}{{ 'upper' is filter }}"
      ])
    end

    test "list filters" do
      assert_jinja([
        "{{ xs|list }}|{{ 'ab'|list }}|{{ ['b', 'A', 'a']|unique|list }}|{{ xs|sum }}|{{ xs|sum(start=10) }}",
        "{{ ['b', 'A']|min }}|{{ ['b', 'A']|max(case_sensitive=true) }}|{{ xs|batch(2, 0)|list }}|{{ [1, 2, 3, 4, 5]|slice(3, 'X')|list }}",
        "{{ ['a', 'b']|map('upper')|join }}|{{ [{'n': 1}, {}]|map(attribute='n', default=0)|list }}",
        "{{ xs|select('odd')|list }}|{{ xs|reject('gt', 1)|list }}|{{ [0, 1, '']|select|list }}",
        "{% for p in [{'n': 'a', 'g': 1}, {'n': 'b', 'g': 0}]|selectattr('g') %}{{ p.n }}{% endfor %}",
        "{% for g, items in [{'n': 'a', 'g': 'y'}, {'n': 'b', 'g': 'x'}, {'n': 'c', 'g': 'y'}]|groupby('g') %}{{ g }}:{{ items|map(attribute='n')|join }} {% endfor %}",
        "{{ {'b': 2, 'A': 1}|dictsort }}|{{ {'b': 2, 'A': 1}|dictsort(false, 'value', true) }}|{{ {'a': 1}|items|list }}"
      ])
    end

    test "text filters" do
      assert_jinja([
        "{{ 'foo bar baz'|wordcount }}|{{ 'foo'|center(9) }}|{{ \"foo's bar\"|title }}|{{ '%s=%d'|format('a', 2) }}",
        "{{ 'a\\nb\\n\\nc'|indent(2) }}|{{ 'a\\nb'|indent(width='> ', first=true) }}",
        "{{ 'Hello!\\nThis is Jinja saying something.'|wordwrap(20) }}",
        "{{ 3000|filesizeformat }}|{{ 3000|filesizeformat(true) }}|{{ 1|filesizeformat }}",
        "{{ 'foo http://x.com/ bar www.y.org a@b.com'|urlize }}|{{ 'go example.org'|urlize(target='_blank') }}",
        "{{ 'foobar baz barfoobar'|truncate(10) }}|{{ 'foobar baz barfoobar'|truncate(10, true) }}|{{ 'short'|truncate(3) }}",
        "{{ '  ..stays..'|trim('. ') }}|{{ '0x1F'|int(base=16) }}|{{ 'abc'|int(7) }}|{{ 'abc'|float(default=1.5) }}",
        "{{ '<p>a  <b>b</b></p> <!-- c -->'|striptags }}|{{ {'class': 'x', 'id': none}|xmlattr }}"
      ])
    end

    test "chained comparisons, //, ** and unary +" do
      assert_jinja([
        "{{ 1 < n < 5 }}|{{ 4 > 2 > 3 }}|{{ 1 < 2 <= 2 < 3 }}|{{ n == 4 != 5 }}",
        "{{ 7 // 2 }}|{{ -7 // 2 }}|{{ 7.5 // 2 }}|{{ 2 ** 3 ** 2 }}|{{ -2 ** 2 }}|{{ 2 * 3 ** 2 }}|{{ +3 }}|{{ 2 ** -1 }}"
      ])
    end

    test "slices and negative indexes" do
      assert_jinja([
        "{{ xs[1:3] }}|{{ xs[:2] }}|{{ xs[1:] }}|{{ xs[::-1] }}|{{ xs[::2] }}|{{ xs[-2:] }}|{{ xs[:] }}",
        "{{ 'hello'[1:3] }}|{{ 'hello'[::-1] }}|{{ xs[-1] }}|{{ 'hello'[-1] }}|{{ xs[2:0:-1] }}"
      ])
    end

    test "round, as Python rounds" do
      assert_jinja([
        "{{ 2.7|round }}|{{ 2.5|round }}|{{ 3.5|round }}|{{ 0.125|round(2) }}|{{ 2.675|round(2) }}",
        "{{ 21.3|round(-1) }}|{{ 21.3|round(-1, 'ceil') }}|{{ 2.1234|round(3, 'floor') }}|{{ 42|round }}"
      ])
    end

    test "loop variables: the names before the loop after it, loop as a value, changed, previtem" do
      assert_jinja([
        "{% set x = 42 %}{% for x in xs %}{{ x }}{% endfor %}{{ x }}",
        "{% for r in [[1, 2], [3]] %}{% set outer = loop %}{% for c in r %}[{{ outer.index }}|{{ loop.index }}]{% endfor %}{% endfor %}",
        "{% for i in [1, 1, 2, 2, 1] %}{{ loop.changed(i) }},{% endfor %}",
        "{% for i in xs %}{{ loop.previtem|default('-') }}{{ i }}{{ loop.nextitem|default('-') }} {% endfor %}"
      ])
    end

    test "with, filter and autoescape blocks" do
      assert_jinja([
        "{% with a = 1, n = 2, b = n %}{{ a }}{{ n }}{{ b }}{% set z = 1 %}{% endwith %}{{ n }}{{ z }}",
        "{% filter upper|replace('FOO', 'foo') %}foobar {{ x }}{% endfilter %}",
        "{% autoescape true %}{{ html }}{{ '<t>' }}{% autoescape false %}{{ html }}{% endautoescape %}{% endautoescape %}{{ html }}"
      ])
    end

    test "recursive loops, with loop.depth" do
      assert_jinja([
        "{% for i in [{'a': 1, 'b': [{'a': 2}, {'a': 3, 'b': [{'a': 4}]}]}] recursive %}[{{ loop.depth }}:{{ i.a }}{% if i.b %}{{ loop(i.b) }}{% endif %}]{% endfor %}",
        "{% for i in [] recursive %}x{% else %}none{% endfor %}"
      ])
    end

    test "strings: looped over, joined with +, and next to each other" do
      assert_jinja([
        "{% for c in 'ab' %}{{ loop.index }}{{ c }}{% endfor %}",
        "{{ 'foo'|upper + 'bar'|upper }}|{{ [1] + [2] }}|{{ 'baz' is eq ('ba' + 'z') }}",
        ~S({{ "foo" 'bar' "baz" }}|{{ '\x41\u00e9'|length }}|{{ '\x00'|length }}|{{ 1_2.3_4e5_6 }})
      ])
    end

    test "tuples" do
      assert_jinja([
        "{{ () }}|{{ (1,) }}|{{ (1, 2) }}|{{ (1, 2,) }}|{{ [1, 2,] }}",
        "{{ (3, 1)|sort }}|{{ (1, 2)|join('-') }}|{{ 1 in (1, 2) }}|{{ 1 is in ((1, 2)) }}",
        "{% for g, items in [('a', 1), ('a', 2), ('b', 1)]|groupby(0) %}{{ g }}{{ items|length }}{% endfor %}"
      ])
    end

    test "unpacking, keys of the item before, and join's attribute" do
      assert_jinja([
        "{% for a, b, c in [[1, 2, 3], 'xyz'] %}{{ a }}{{ b }}{{ c }};{% endfor %}",
        "{% for i in [{'a': 1}, {'a': 2}] %}{{ loop.previtem.a if loop.previtem is defined else 'x' }}{% endfor %}",
        "{{ [none, 1]|join('|') }}|{{ [{'v': 1}, {'v': 2}]|join(', ', attribute='v') }}",
        "{{ 'foo' is in {'foo': 1}}}|{{ none is defined }}"
      ])
    end

    test "whitespace markers, raw, caller as a parameter, and scopes" do
      assert_jinja([
        "1  {%- raw -%}   2   {%- endraw -%}   3",
        "    {%+ if True %}\n    {%+ endif %}|    {% if True +%}\n    {% endif %}",
        "{% macro x(caller=none) %}[{% if caller %}{{ caller() }}{% endif %}]{% endmacro %}{{ x() }}{% call x() %}aha!{% endcall %}",
        "{% autoescape true %}{% set n = 9 %}{{ n }}{% endautoescape %}{{ n }}",
        "{% with %}{% set n = 2 %}{{ n }}{% endwith %}{{ n }}"
      ])
    end

    test "a test Jinja doesn't know is an error when it's run in an if" do
      assert Braces.Jinja.render_to_string("{% if nope %}{{ 1 is shiny }}{% endif %}", %{}) ==
               {:ok, ""}

      assert {:error, _error} =
               Braces.Jinja.render_to_string("{% if 1 %}{{ 1 is shiny }}{% endif %}", %{})

      assert {:error, _error} = Braces.Jinja.compile("{{ 1 is shiny }}")
    end

    test "a macro called before it's defined is an error" do
      assert {:error, %Braces.RenderError{}} =
               Braces.Jinja.render("{{ m() }}{% macro m() %}x{% endmacro %}", %{})
    end
  end

  describe "Jinja's relatives" do
    test "Twig: macros from _self or imported, ternaries, ranges and hashes" do
      for {template, expected} <- [
            {"{% macro m(a, b = 2) %}<{{ a }}{{ b }}>{% endmacro %}{{ _self.m(1) }}" <>
               "{% import _self as f %}{{ f.m(1, 5) }}", "<12><15>"},
            {~s|{{ y ? "a" : "b" }}{{ x ?: "z" }}{{ y ? "q" }}|, "bX"},
            {"{% for i in 1..n %}{{ i }}{% endfor %}|{% for i in range(2, 4) %}{{ i }}{% endfor %}",
             "1234|234"},
            {"{% set h = {a: x, 'b': [1, 2]} %}{{ h.a }}{{ h.b|join }}", "X12"}
          ] do
        assert Braces.Twig.render_to_string(template, @data, escape: false) == {:ok, expected},
               template
      end
    end

    test "Nunjucks: macros, call blocks and inline if" do
      template =
        "{% macro m(a) %}[{{ caller() }}{{ a }}]{% endmacro %}{% call m(1) %}c{% endcall %}{{ 'y' if x }}"

      assert Braces.Nunjucks.render_to_string(template, @data) == {:ok, "[c1]y"}
    end

    test "each writes values and escapes as its engine does" do
      for {module, expected} <- [
            {Braces.Jinja, "True 2.0 [1, 2] &lt;b&gt;&#34;&#39;"},
            {Braces.Nunjucks, "true 2 1,2 &lt;b&gt;&quot;&#39;"},
            {Braces.Twig, "1 2 Array &lt;b&gt;&quot;&#039;"}
          ] do
        template = ~s|{{ 1 == 1 }} {{ 4 / 2 }} {{ [1, 2] }} {{ html ~ '"' ~ "'" }}|
        assert module.render_to_string(template, @data) == {:ok, expected}, inspect(module)
      end
    end

    test "sort in each language" do
      data = %{"xs" => ["b", "A", "a"], "ps" => [%{"n" => "b"}, %{"n" => "a"}]}

      for {module, template, expected} <- [
            {Braces.Nunjucks, "{{ xs|sort|join }}{{ xs|sort(true, true)|join }}", "AabbaA"},
            {Braces.Twig, "{{ xs|sort|join }}", "Aab"},
            {Braces.Tera, ~s|{% for p in ps \| sort(attribute="n") %}{{ p.n }}{% endfor %}|,
             "ab"},
            {Braces.Django, ~s|{% for p in ps\|dictsortreversed:"n" %}{{ p.n }}{% endfor %}|,
             "ba"},
            {Braces.Liquid, ~s|{{ xs \| sort \| join: "" }}{{ xs \| sort_natural \| join: "" }}|,
             "AabAab"},
            {Braces.Handlebars, ~s|{{join (sort xs reverse=true case_sensitive=true)}}|, "baA"}
          ] do
        rendered =
          if module == Braces.Handlebars,
            do:
              Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(template), data,
                helpers: Braces.Handlebars.ConversionHelpers
              ),
            else: module.render_to_string(template, data)

        assert rendered == {:ok, expected}, inspect(module)
      end
    end

    test "Tera: range by name, and break" do
      template =
        "{% for i in range(end=3) %}{{ i }}{% if i == 1 %}{% break %}{% endif %}{% endfor %}"

      assert Braces.Tera.render_to_string(template, @data) == {:ok, "01"}
    end

    test "what a dialect doesn't have is an error" do
      for {module, template, description} <- [
            {Braces.Django, "{% macro m() %}{% endmacro %}",
             "The tag {% macro %} isn't supported"},
            {Braces.Tera, "{{ 'a' if x else 'b' }}", ~s(unexpected if in "'a' if x else 'b'")},
            {Braces.Twig, "{% for i in xs %}{% break %}{% endfor %}",
             "The tag {% break %} isn't supported"},
            {Braces.Twig, "{% macro m() %}{% endmacro %}{% call m() %}{% endcall %}",
             "The tag {% call %} isn't supported"}
          ] do
        assert {:error, %Braces.ParseError{description: ^description}} =
                 module.compile(template)
      end
    end
  end

  describe "converting" do
    @templates [
      "{{ xs|sort(reverse=true, case_sensitive=true)|join(',') }}",
      "{% for x in xs if x > 1 %}{{ loop.index }}{{ x }}{% else %}none{% endfor %}",
      "{{ 'a' if x else 'b' }}{{ 'c' if y else 'd' }}",
      "{{ [1, x]|join(',') }}{% set d = {'a': x} %}{{ d.a }}",
      "{% for i in range(1, n) %}{{ i }}{% endfor %}{% for i in range(n) %}{{ i }}{% endfor %}",
      "{% for i in xs %}{% if i > 1 %}{% break %}{% endif %}{{ i }}{% endfor %}",
      "{% macro m(a, b=2) %}<{{ a }}{{ b }}>{% endmacro %}{{ m(1) }}{{ m(1, b=x) }}",
      "{% macro m() %}[{{ caller(1) }}]{% endmacro %}{% call(n) m() %}in{{ n }}{% endcall %}"
    ]

    test "to the relatives that have them renders the same" do
      for template <- @templates, to <- [:twig, :nunjucks, :tera, :hubl] do
        {:ok, expected} = Braces.Jinja.render_to_string(template, @data)

        case Braces.convert(template, from: :jinja, to: to) do
          {:ok, converted} ->
            assert Braces.__module__(to).render_to_string(converted, @data) == {:ok, expected},
                   "#{template} as #{to}: #{converted}"

          {:error, %Braces.ConversionError{}} ->
            :ok
        end
      end
    end

    test "Twig's macros, ranges and ternaries" do
      assert Braces.convert(
               "{% macro m(a, b=2) %}{{ a }}{% endmacro %}{{ m(1, b=x) }}{{ 'a' if x else 'b' }}" <>
                 "{% for i in range(1, n) %}{{ i }}{% endfor %}",
               from: :jinja,
               to: :twig
             ) ==
               {:ok,
                "{% macro m(a, b = 2) %}{{ a }}{% endmacro %}{{ _self.m(1, b=x) }}" <>
                  ~s|{{ ((x or x is same as("0")) ? "a" : "b") }}| <>
                  "{% for i in range(1, n - 1) %}{{ i }}{% endfor %}"}
    end

    test "to languages without them is an error" do
      for {template, to, description} <- [
            {"{{ 'a' if x else 'b' }}", :handlebars,
             "Handlebars has no inline if: write {{#if}} around the output"},
            {"{{ 'a' if x else 'b' }}", :liquid,
             "Liquid has no inline if: write {% if %} around the output"},
            {"{{ [1]|join }}", :handlebars, "Handlebars has no list or map literals"},
            {"{{ [1]|join }}", :django, "Django has no list literals"},
            {"{% macro m() %}{% endmacro %}", :handlebars,
             "Handlebars has no macros: m can't be converted"},
            {"{% macro m() %}{% endmacro %}", :liquid,
             "Liquid has no macros: m can't be converted"},
            {"{% macro m() %}{% endmacro %}", :tera, "Tera has no macros: m can't be converted"},
            {"{% for i in range(3) %}{% endfor %}", :handlebars, "Handlebars has no range"},
            {"{% for i in xs %}{% break %}{% endfor %}", :nunjucks, "Nunjucks loops can't break"},
            {"{% for i in xs if i %}{% endfor %}", :twig, "Twig has no loop filters, for … if …"},
            {"{{ (x ~ 'a').b }}", :liquid,
             "Liquid can't read a key of a value it computes: assign the value first"},
            {"{{ (x ~ 'a').b }}", :django, "Django can't read a key of a value it computes"},
            {"{{ xs|sort }}", :twig, "Twig's sort can't ignore case"},
            {"{% for i in xs if i %}{% endfor %}", :liquid,
             "Liquid has no loop filters: write {% if %} inside the loop"}
          ] do
        assert {:error, %Braces.ConversionError{description: ^description}} =
                 Braces.convert(template, from: :jinja, to: to),
               "#{template} to #{to}"
      end
    end
  end
end
