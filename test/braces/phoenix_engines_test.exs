defmodule Braces.PhoenixEnginesTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  defmodule Templates do
    use Phoenix.Component

    embed_templates "*", root: "../fixtures/phoenix_languages"
  end

  @items [%{name: "<Tea>"}, %{name: "Cake"}]

  describe "Braces.Mustache.Phoenix.Engine" do
    test "renders .html.mustache with its assigns, escaped once" do
      assigns = %{first_name: "<Ada>", items: @items}

      assert rendered_to_string(
               ~H"<Templates.mustache_welcome first_name={@first_name} items={@items} />"
             ) ==
               "<p>Hi &lt;Ada&gt;</p><li>&lt;Tea&gt;</li><li>Cake</li>
"

      assert Phoenix.Template.render_to_string(Templates, "mustache_welcome", "html",
               first_name: "A",
               items: []
             ) ==
               "<p>Hi A</p>none\n"
    end

    test "writes text formats as they are" do
      assert IO.iodata_to_binary(Templates.mustache_plain(%{first_name: "<Ada>"})) ==
               "Hi <Ada> & welcome\n"
    end
  end

  describe "Braces.Jinja.Phoenix.Engine" do
    test "renders .html.jinja with Braces.Filters, escaped except |safe" do
      assigns = %{first_name: "<ada>", items: @items, site: "S", bio: "<b>bio</b>"}

      assert Phoenix.Template.render_to_string(Templates, "jinja_welcome", "html", assigns) ==
               "<p>Hi &lt;Ada&gt;</p><li>1. &lt;Tea&gt; S</li><li>2. Cake S</li><b>bio</b>\n"

      assert Phoenix.Template.render_to_string(Templates, "jinja_welcome", "html",
               first_name: "a",
               items: []
             ) ==
               "<p>Hi A</p>none\n"
    end

    test "writes text formats as they are" do
      assert IO.iodata_to_binary(Templates.jinja_plain(%{first_name: "<Ada>"})) ==
               "Hi <Ada> & welcome\n"
    end
  end

  describe "Braces.Liquid.Phoenix.Engine" do
    test "renders .html.liquid, with Solid computing its values, escaped" do
      assigns = %{first_name: "<ada>", items: @items}

      assert Phoenix.Template.render_to_string(Templates, "liquid_welcome", "html", assigns) ==
               "<p>Hi &lt;ada&gt;</p><li>1. &lt;Tea&gt;</li><li>2. Cake</li>\n"

      assert Phoenix.Template.render_to_string(Templates, "liquid_welcome", "html",
               first_name: "a",
               items: []
             ) ==
               "<p>Hi A</p>none\n"
    end

    test "writes text formats as they are" do
      assert IO.iodata_to_binary(Templates.liquid_plain(%{first_name: "<Ada>"})) ==
               "Hi <Ada> & welcome\n"
    end
  end

  test "Django, Nunjucks, Twig and Tera engines" do
    people = [%{name: "<a>"}, %{}]

    render =
      &Phoenix.Template.render_to_string(Templates, &1, "html", people: people, html: "<b>")

    assert render.("twig_list") == "1&lt;a&gt;2?<b>&lt;b&gt;\n"
    assert render.("django_list") == "1&lt;a&gt;2\n"
    assert render.("njk_list") == "2&lt;a&gt;2\n"
    assert render.("tera_list") == "&lt;A&gt;\n"
  end

  test "HubL, Mailchimp and Mustachio engines" do
    render = &Phoenix.Template.render_to_string(Templates, &1, "html", &2)

    assert render.("hubl_hi", contact: %{firstname: "<a>"}, html: "<b>") == "Hi &lt;A&gt;<b>\n"
    assert render.("mailchimp_hi", FNAME: "<Ada>", VIP: true) == "Hi &lt;Ada&gt;!\n"
    assert render.("mustachio_hi", person: %{name: "<Bo>"}) == "Hi &lt;Bo&gt;\n"
  end

  @tag :tmp_dir
  test "templates that don't parse or convert fail compilation at their line", %{tmp_dir: dir} do
    for {file, source, message} <- [
          {"bad.html.mustache", "a\n{{#x}}", "Mustache template error: Section x isn't closed"},
          {"bad.html.jinja", "a\n{% include \"x\" %}",
           "Jinja template error: The tag {% include %} isn't supported"},
          {"bad.html.liquid", "a\n{% if %}", "Liquid template error:"},
          {"bad.html.mailchimp", "a\n*|END:IF|*", "Mailchimp template error:"},
          {"bad.html.hubl", "a\n{% macro x() %}{% endmacro %}", "HubL template error:"}
        ] do
      File.write!(Path.join(dir, file), source)

      error =
        assert_raise CompileError, fn ->
          defmodule Module.concat(__MODULE__, "Broken#{System.unique_integer([:positive])}") do
            use Phoenix.Component
            embed_templates "*", root: dir
          end
        end

      assert Exception.message(error) =~ message
      assert Exception.message(error) =~ "#{file}:2"
      File.rm!(Path.join(dir, file))
    end
  end
end
