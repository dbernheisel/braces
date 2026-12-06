defmodule Braces.SafeStringTest do
  use ExUnit.Case, async: true

  import Phoenix.Component, only: [sigil_H: 2]

  doctest Braces.HTML

  test "trusted HTML round-trips through every language and HEEx" do
    iodata = ["<b>", ["Ada"], "</b>"]
    value = Braces.HTML.safe(iodata)
    phoenix = Phoenix.HTML.raw(iodata)
    assert Phoenix.HTML.Safe.to_iodata(value) == iodata
    assert Braces.HTML.safe(phoenix) == value
    assert Braces.HTML.safe(value) == value
    assert heex_text(value) == "<b>Ada</b>"
    assert heex_text(phoenix) == "<b>Ada</b>"
    assert heex_text(IO.iodata_to_binary(iodata)) == "&lt;b&gt;Ada&lt;/b&gt;"

    for language <- Braces.languages().read, safe <- [value, phoenix] do
      {source, key} =
        if language == :mailchimp, do: {"*|NAME|*", "NAME"}, else: {"{{name}}", "name"}

      assert {:ok, output} = Braces.to_iodata(source, %{key => safe}, language: language)
      assert IO.iodata_to_binary(output) == "<b>Ada</b>", inspect({language, safe, output})
    end
  end

  test "explicit force escape works on both safe representations and through filter chains" do
    for {language, filter} <- [
          jinja: "forceescape",
          nunjucks: "forceescape",
          hubl: "forceescape",
          django: "force_escape"
        ],
        safe <- [Braces.HTML.safe(["<b>", "x", "</b>"]), Phoenix.HTML.raw("<b>x</b>")] do
      data = %{"x" => safe}
      assert {:ok, "<b>x</b>"} = Braces.render_to_string("{{x|escape}}", data, language: language)

      assert {:ok, "&lt;b&gt;x&lt;/b&gt;"} =
               Braces.render_to_string("{{x|#{filter}|safe}}", data, language: language)

      assert {:ok, "&amp;lt;b&amp;gt;x&amp;lt;/b&amp;gt;"} =
               Braces.render_to_string("{{x|#{filter}|#{filter}}}", data, language: language)
    end
  end

  test "Jinja assignment retains safety and inspection reports the raw value" do
    template =
      Braces.Jinja.compile!("{% set y = x|safe %}{{y}}|{{y|forceescape}}")

    assert {:ok, "<b>x</b>|&lt;b&gt;x&lt;/b&gt;"} =
             Braces.render_to_string(template, %{"x" => "<b>x</b>"})

    assert [%{name: "x"}] = Braces.unescaped_outputs(template)
  end

  test "forced escape survives conversion or produces a conversion error" do
    source = "{{x|forceescape}}"
    data = %{"x" => Phoenix.HTML.raw("<b>x</b>")}

    for target <- [:jinja, :nunjucks, :django, :hubl] do
      assert {:ok, template} = Braces.convert(source, from: :jinja, to: target, as: :template)
      assert {:ok, "&lt;b&gt;x&lt;/b&gt;"} = Braces.render_to_string(template, data)
    end

    for target <- [:handlebars, :liquid, :tera, :twig] do
      assert {:error, %Braces.ConversionError{description: description}} =
               Braces.convert(source, from: :jinja, to: target)

      assert description =~ "forced HTML escaping"
    end
  end

  test "Liquid explicit escaping, raw output, and automatic escaping run at their own stages" do
    data = %{"x" => Phoenix.HTML.raw("<b>x</b>"), "y" => "<&"}
    source = "{{x|escape}}|{{y|raw}}|{{y|escape|append: '!'}}"

    assert {:ok, "&lt;b&gt;x&lt;/b&gt;|<&|&amp;lt;&amp;amp;!"} =
             Braces.Liquid.render_to_string(source, data)

    assert {:ok, "&lt;b&gt;x&lt;/b&gt;|<&|&lt;&amp;!"} =
             Braces.Liquid.render_to_string(source, data, escape: false)

    assert {:ok, template} =
             Braces.convert("{{x|escape}}", from: :liquid, to: :handlebars, as: :template)

    assert {:ok, "&lt;b&gt;x&lt;/b&gt;"} = Braces.render_to_string(template, data)
  end

  test "HTML rendering wraps the result once and inspection can account for no_escape" do
    data = %{"x" => "<b>x</b>"}
    template = Braces.Handlebars.compile!("{{x}}")

    assert heex_text(Braces.HTML.render!(template, data)) == "&lt;b&gt;x&lt;/b&gt;"
    assert heex_text(Braces.HTML.render!(template, data, no_escape: true)) == "<b>x</b>"
    assert [%{name: "x"}] = Braces.unescaped_outputs(template, no_escape: true)
  end

  defp heex_text(value) do
    %{value: value}
    |> interpolation()
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
  end

  defp interpolation(assigns), do: ~H"{@value}"
end
