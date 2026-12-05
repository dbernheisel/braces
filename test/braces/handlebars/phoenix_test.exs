defmodule Braces.PhoenixTest do
  use ExUnit.Case, async: true

  import Braces.Handlebars.Sigil
  import Phoenix.Component
  import Phoenix.LiveViewTest

  defmodule Emails do
    use Phoenix.Component

    embed_templates "*", root: "../../fixtures/phoenix"
  end

  describe "Braces.Handlebars.Phoenix.Engine" do
    test "an .html.hbs template renders with its assigns as data, escaped once" do
      assigns = %{first_name: "<Ada>", items: ["a&b", Phoenix.HTML.raw("<i>c</i>")]}

      assert rendered_to_string(
               ~H"<div><Emails.welcome first_name={@first_name} items={@items} /></div>"
             ) ==
               "<div><p>Hi &lt;Ada&gt;</p>\n<li>a&amp;b</li><li><i>c</i></li>\n</div>"

      assert Phoenix.Template.render_to_string(Emails, "welcome", "html", assigns) ==
               "<p>Hi &lt;Ada&gt;</p>\n<li>a&amp;b</li><li><i>c</i></li>\n"
    end

    test "a template in another format writes values as they are" do
      assert IO.iodata_to_binary(Emails.plain(%{first_name: "<Ada>"})) == "Hi <Ada> & welcome\n"
    end

    test "renders in strict mode, so a missing value raises a RenderError" do
      assert_raise Braces.Handlebars.RenderError, ~r/"first_name" not defined/, fn ->
        Emails.welcome(%{items: []})
      end
    end

    @tag :tmp_dir
    test "a template that doesn't parse fails compilation at its line with a caret", %{
      tmp_dir: dir
    } do
      error = compile_error(dir, "<p>Hi</p>\n{{#if member}}\n  Welcome back\n{{/unless}}\n")

      assert error.file == Path.join(dir, "broken.html.hbs")
      assert error.line == 2

      assert Exception.message(error) =~
               "Handlebars template error: if doesn't match unless - 2:3\n\n    {{#if member}}\n       ^"
    end

    @tag :tmp_dir
    test "a partial, or a helper that isn't built in, fails compilation, as the engine has neither",
         %{tmp_dir: dir} do
      for {source, message} <- [
            {"Hi {{> footer}}",
             "The partial footer could not be found - 1:3\n\n    Hi {{> footer}}\n       ^"},
            {"Hi\n{{shout name}}", ~s(Missing helper: "shout" - 2:0\n\n    {{shout name}}\n    ^)}
          ] do
        error = compile_error(dir, source)
        assert error.file == Path.join(dir, "broken.html.hbs")
        assert Exception.message(error) =~ "Handlebars template error: " <> message
      end
    end

    @tag :tmp_dir
    test "a template without a format fails compilation, so it's never written unescaped", %{
      tmp_dir: dir
    } do
      error = compile_error(dir, "<p>Hi {{first_name}}</p>\n", "welcome.hbs")

      assert error.file == Path.join(dir, "welcome.hbs")

      assert Exception.message(error) =~
               "template paths in Phoenix require the format extension, such as welcome.html.hbs"
    end

    @tag :tmp_dir
    test "a template that can't render whatever its data fails compilation", %{tmp_dir: dir} do
      error = compile_error(dir, "<p>Hi</p>\n{{#if}}x{{/if}}\n")

      assert error.line == 2

      assert Exception.message(error) =~
               "Handlebars template error: #if requires exactly one argument - 2:0\n\n    {{#if}}x{{/if}}\n    ^"
    end

    defp compile_error(dir, source, name \\ "broken.html.hbs") do
      File.write!(Path.join(dir, name), source)

      assert_raise CompileError, fn ->
        Code.compile_quoted(
          quote do
            defmodule Braces.PhoenixTest.Broken do
              use Phoenix.Component
              embed_templates "*", root: unquote(dir)
            end
          end
        )
      end
    end
  end

  describe "Braces.Handlebars.HTML.render/1" do
    test "renders a template with data, escaped once" do
      data = %{"name" => "<Ada>", "link" => Braces.Handlebars.safe(~s(<a href="/">Home</a>))}

      for template <- [
            ~HBS"<p>{{name}} {{link}}</p>",
            Braces.Handlebars.compile!("<p>{{name}} {{link}}</p>"),
            Braces.Handlebars.parse!("<p>{{name}} {{link}}</p>"),
            "<p>{{name}} {{link}}</p>"
          ] do
        assigns = %{template: template, data: data}

        assert rendered_to_string(
                 ~H"<Braces.Handlebars.HTML.render template={@template} data={@data} />"
               ) ==
                 ~s(<p>&lt;Ada&gt; <a href="/">Home</a></p>)
      end
    end

    test "the error slot gets what failed" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Braces.Handlebars.HTML.render template="Hi {{name}}" data={%{}} strict>
          <:error :let={error}>Failed: {error.description}</:error>
        </Braces.Handlebars.HTML.render>
        """)

      assert html =~ ~s(Failed: &quot;name&quot; not defined in data)

      html =
        rendered_to_string(~H"""
        <Braces.Handlebars.HTML.render template="{{#if a}}">
          <:error :let={error}>{error.__struct__}</:error>
        </Braces.Handlebars.HTML.render>
        """)

      assert html =~ "Braces.Handlebars.ParseError"
    end

    test "without an error slot, the error is raised" do
      assigns = %{template: Braces.Handlebars.compile!("{{> footer}}")}

      assert_raise Braces.Handlebars.RenderError, fn ->
        rendered_to_string(~H"<Braces.Handlebars.HTML.render template={@template} />")
      end
    end
  end

  describe "Braces.Handlebars.HTML.render!/3" do
    test "is safe HTML, so HEEx escapes the values once" do
      assigns = %{template: ~HBS"<b>{{n}}</b>", data: %{"n" => "<A>"}}

      assert rendered_to_string(~H"""
             <p>{Braces.Handlebars.HTML.render!(@template, @data)}</p>
             <p><%= Braces.Handlebars.HTML.render!(@template, @data) %></p>
             """) == "<p><b>&lt;A&gt;</b></p>\n<p><b>&lt;A&gt;</b></p>"

      assert {:safe, iodata} =
               Braces.Handlebars.HTML.render!(~HBS"{{n}}", %{"n" => "<A>"}, no_escape: true)

      assert IO.iodata_to_binary(iodata) == "<A>"
    end

    test "raises what Braces.Handlebars.render!/3 raises" do
      assert_raise Braces.Handlebars.RenderError, fn ->
        Braces.Handlebars.HTML.render!(~HBS"{{name}}", %{}, strict: true)
      end
    end
  end

  describe "Braces.HTML" do
    test "renders a template in any language, escaped once" do
      data = %{"name" => "<Ada>"}

      for {template, language} <- [
            {Braces.Liquid.compile!("<p>{{ name }}</p>"), nil},
            {Braces.Mustache.compile!("<p>{{name}}</p>"), nil},
            {~HBS"<p>{{name}}</p>", nil},
            {"<p>{{ name|title }}</p>", :jinja},
            {"<p>{{name}}</p>", :mustache},
            {"<p>{{name}}</p>", :handlebars}
          ] do
        assigns = %{template: template, language: language, data: data}

        assert rendered_to_string(
                 ~H"<Braces.HTML.render template={@template} language={@language} data={@data} />"
               ) == "<p>&lt;Ada&gt;</p>"
      end

      assigns = %{template: Braces.Twig.compile!("<b>{{ n }}</b>")}

      assert rendered_to_string(~H"<p>{Braces.HTML.render!(@template, %{n: 1})}</p>") ==
               "<p><b>1</b></p>"
    end

    test "passes opts, and gives the error slot what failed" do
      assigns = %{}

      assert rendered_to_string(~H"""
             <Braces.HTML.render
               template={~s({% include "card" %})}
               language={:liquid}
               opts={[templates: %{"card" => "<i>card</i>"}]}
             />
             """) =~ "<i>card</i>"

      html =
        rendered_to_string(~H"""
        <Braces.HTML.render template="{% if a %}" language={:jinja}>
          <:error :let={error}>{error.__struct__}</:error>
        </Braces.HTML.render>
        """)

      assert html =~ "Braces.ConversionError"

      assert_raise ArgumentError, ~r/needs a language/, fn ->
        rendered_to_string(~H|<Braces.HTML.render template="x" />|)
      end
    end
  end

  test "Braces.Handlebars.safe/1 is safe HTML for Phoenix" do
    assigns = %{}

    assert rendered_to_string(~H"""
           <p>{Braces.Handlebars.safe(["<b>", "x</b>"])}</p>
           """) == "<p><b>x</b></p>"

    assert Phoenix.HTML.html_escape(Braces.Handlebars.safe("<i>")) == {:safe, "<i>"}
  end
end
