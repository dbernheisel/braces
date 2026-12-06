defmodule Braces.FilterImportsTest do
  use ExUnit.Case, async: true

  defmodule Filters do
    use Braces.Handlebars.Helpers

    def excited(text, _options), do: text <> "!"
  end

  @tag :tmp_dir
  test "Phoenix engines use private helpers defined after embedding and imported helpers", %{
    tmp_dir: dir
  } do
    for {extension, source} <- [
          {"hbs", "{{excited name}} {{decorate name}} {{excited}}"},
          {"liquid", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"jinja", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"django", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"njk", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"twig", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"tera", "{{ name|excited }} {{ name|decorate }} {{ excited }}"},
          {"hubl", "{{ name|excited }} {{ name|decorate }} {{ excited }}"}
        ] do
      File.write!(Path.join(dir, "#{extension}.html.#{extension}"), source)
    end

    module = Module.concat(__MODULE__, "View#{System.unique_integer([:positive])}")

    Code.compile_string("""
    defmodule #{inspect(module)} do
      use Phoenix.Component
      import #{inspect(Filters)}, only: [excited: 2]

      embed_templates "*", root: #{inspect(dir)}

      defp decorate(name, _options), do: "[" <> name <> "]"
    end
    """)

    for name <- ~w(hbs liquid jinja django njk twig tera hubl) do
      assigns = %{name: "Ada", excited: "data"}
      assert Phoenix.Template.render_to_string(module, name, "html", assigns) == "Ada! [Ada] data"
    end
  end

  test "a standalone filter sigil requires helpers to be supplied" do
    {template, _binding} =
      Code.eval_string("""
      import Braces.Liquid, only: :sigils
      import #{inspect(Filters)}, only: [excited: 2], warn: false
      ~LIQUID"{{ name | excited }}"
      """)

    data = %{"name" => "Ada"}
    assert Braces.Liquid.render_to_string(template, data) == {:ok, "Ada"}
    assert Braces.Liquid.render_to_string(template, data, helpers: Filters) == {:ok, "Ada!"}
  end

  test "a standalone Handlebars sigil cannot call an in-scope import" do
    assert_raise CompileError, ~r/Missing helper: "excited"/, fn ->
      Code.eval_string("""
      import Braces.Handlebars, only: :sigils
      import #{inspect(Filters)}, only: [excited: 2], warn: false
      ~HBS"{{excited name}}"
      """)
    end
  end
end
