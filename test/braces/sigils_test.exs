defmodule Braces.SigilsTest do
  use ExUnit.Case, async: true

  doctest Braces.Template

  defmodule Templates do
    import Braces.Handlebars, only: :sigils
    import Braces.Mustache, only: :sigils
    import Braces.Liquid, only: :sigils
    import Braces.Jinja, only: :sigils
    import Braces.Django, only: :sigils
    import Braces.Nunjucks, only: :sigils
    import Braces.Twig, only: :sigils
    import Braces.Tera, only: :sigils
    import Braces.HubL, only: :sigils
    import Braces.Mailchimp, only: :sigils
    import Braces.Mustachio, only: :sigils

    @jinja ~JINJA"{{ name|upper }}"
    # Rendered while the module compiles, before its templates' functions exist.
    @preview Braces.render_to_string(@jinja, %{"name" => "ada"})

    def preview, do: @preview

    def all do
      [
        handlebars: ~HBS"{{name}}",
        mustache: ~MUSTACHE"{{name}}",
        liquid: ~LIQUID"{{ name | upcase }}",
        jinja: @jinja,
        django: ~DJANGO"{{ name|upper }}",
        nunjucks: ~NUNJUCKS"{{ name | upper }}",
        twig: ~TWIG"{{ name|upper }}",
        tera: ~TERA"{{ name | upper }}",
        hubl: ~HUBL"{{ name|upper }}",
        mailchimp: ~MAILCHIMP"*|UPPER:name|*",
        mustachio: ~MUSTACHIO"{{ name }}"
      ]
    end
  end

  test "each language's sigil compiles a template that Braces.render/3 renders" do
    for {language, template} <- Templates.all() do
      assert %Braces.Template{language: ^language, template: %Braces.IR{}} = template

      expected =
        case language do
          language when language in [:liquid, :hubl] -> "<A>"
          language when language in [:handlebars, :mustache, :mustachio] -> "&lt;a&gt;"
          _ -> "&lt;A&gt;"
        end

      assert Braces.render_to_string(template, %{"name" => "<a>"}) == {:ok, expected},
             inspect(language)
    end
  end

  test "a converted template keeps its language and source" do
    template = Templates.all()[:twig]
    assert %Braces.Template{language: :twig} = template
    assert to_string(template) == "{{ name|upper }}"
    assert Braces.Twig.render_to_string(template, %{"name" => "b"}) == {:ok, "B"}
  end

  test "a template renders while its module compiles" do
    assert Templates.preview() == {:ok, "ADA"}
  end

  test "a sigil's template takes other helpers" do
    assert {:ok, "B"} =
             Braces.render_to_string(Templates.all()[:jinja], %{"name" => "b"},
               helpers: Braces.EchoHelpers
             )
  end

  test "compile/2 gives a template read as it renders, which takes helpers" do
    template = Braces.Jinja.compile!("{{ x|upper }} {{ x|echo }}")

    assert {:ok, "A [&#34;echo&#34;" <> _} =
             Braces.render_to_string(template, %{"x" => "a"}, helpers: Braces.EchoHelpers)

    assert {:error, %Braces.ParseError{}} =
             Braces.HubL.compile("{% trans %}{% endtrans %}")

    assert {:ok, "1"} =
             "{{ a }}" |> Braces.Liquid.compile!() |> Braces.render_to_string(%{"a" => 1})
  end

  test "a template that doesn't convert is a CompileError at its line" do
    for {module, sigil, source, message} <- [
          {Braces.Jinja, "~JINJA", ~S|{% trans %}{% endtrans %}|,
           "Jinja template error: The tag"},
          {Braces.Liquid, "~LIQUID", "{% if %}", "Liquid template error:"},
          {Braces.Mustache, "~MUSTACHE", "{{#x}}", "Mustache template error:"},
          {Braces.Mailchimp, "~MAILCHIMP", "*|END:IF|*", "Mailchimp template error:"}
        ] do
      code = """
      defmodule Braces.SigilsTest.Broken#{System.unique_integer([:positive])} do
        import #{inspect(module)}, only: :sigils
        def t, do: #{sigil}\"\"\"
        ok
        #{source}
        \"\"\"
      end
      """

      error = assert_raise CompileError, fn -> Code.compile_string(code, "broken.ex") end
      assert Exception.message(error) =~ message
      assert Exception.message(error) =~ "broken.ex:5"
    end
  end
end
