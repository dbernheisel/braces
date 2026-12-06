defmodule Braces.MustacheTest do
  use ExUnit.Case, async: true

  alias Braces.Mustache

  doctest Mustache

  @specs Path.wildcard("test/fixtures/mustache_spec/*.json")
  for path <- @specs, do: @external_resource(path)

  for path <- @specs,
      {%{"name" => name, "template" => template, "data" => data, "expected" => expected} = test,
       index} <-
        path |> File.read!() |> JSON.decode!() |> Map.fetch!("tests") |> Enum.with_index(1) do
    @tag spec: Path.basename(path, ".json")
    test "#{Path.basename(path, ".json")} #{index}: #{name}" do
      partials = unquote(Macro.escape(Map.get(test, "partials", %{})))

      data = fixture_data(unquote(name), unquote(Macro.escape(data)))

      assert Mustache.render_to_string(unquote(template), data, partials: partials) ==
               {:ok, unquote(expected)}
    end
  end

  defp fixture_data(name, %{"lambda" => %{"__tag__" => "code"}} = data),
    do: Map.put(data, "lambda", lambda(name))

  defp fixture_data(_name, data), do: data

  defp lambda("Interpolation"), do: fn -> "world" end
  defp lambda("Interpolation - Expansion"), do: fn -> "{{planet}}" end
  defp lambda("Interpolation - Alternate Delimiters"), do: fn -> "|planet| => {{planet}}" end

  defp lambda("Interpolation - Multiple Calls") do
    counter = :counters.new(1, [])

    fn ->
      :counters.add(counter, 1, 1)
      Integer.to_string(:counters.get(counter, 1))
    end
  end

  defp lambda("Escaping"), do: fn -> ">" end
  defp lambda("Section"), do: fn text -> if text == "{{x}}", do: "yes", else: "no" end
  defp lambda("Section - Expansion"), do: fn text -> text <> "{{planet}}" <> text end

  defp lambda("Section - Alternate Delimiters"),
    do: fn text -> text <> "{{planet}} => |planet|" <> text end

  defp lambda("Section - Multiple Calls"), do: fn text -> "__" <> text <> "__" end

  defp lambda("Inverted Section"),
    do: fn _ -> flunk("inverted sections must never call lambdas") end

  test "lambdas can be disabled for function values supplied in data" do
    function = fn -> flunk("disabled lambda was invoked") end

    assert {:ok, _} = Mustache.render_to_string("{{name}}", %{"name" => function}, lambdas: false)
  end

  test "inheritance applies indentation to source and preserves multiline data" do
    template =
      Mustache.compile!("{{<parent}}{{$body}}{{value}}{{/body}}{{/parent}}", escape: false)

    partials = %{"parent" => "Header\n  {{$body}}\n  {{/body}}\n"}

    assert Mustache.render_to_string(template, %{"value" => "<first>\n<second>"},
             partials: partials
           ) ==
             {:ok, "Header\n  <first>\n<second>\n"}
  end

  test "inspection finds dynamic partial selectors and unescaped block output" do
    ir = Mustache.compile!("{{<*layout}}{{$body}}{{{bio}}}{{/body}}{{/*layout}}{{>*card}}")
    assert Braces.variables(ir) == ["bio", "card", "layout"]
    assert [%{name: "bio"}] = Braces.unescaped_outputs(ir)
  end

  test "conversion reports the limits of runtime partials and inheritance" do
    for source <- ["{{>*card}}", "{{<layout}}{{$body}}Hi{{/body}}{{/layout}}"],
        target <- [:handlebars, :jinja, :liquid] do
      assert {:error, %Braces.ConversionError{}} =
               Braces.convert(source, from: :mustache, to: target)
    end
  end

  test "atom keys and structs" do
    assert Mustache.render_to_string("{{a.b}} {{#l}}{{x}}{{/l}}", %{
             a: %{b: 1},
             l: [%{x: 2}, URI.parse("x")]
           }) ==
             {:ok, "1 2"}
  end

  test "escape: false" do
    assert Mustache.render_to_string("{{a}}", %{"a" => "<b>"}, escape: false) == {:ok, "<b>"}
  end

  test "parse errors" do
    message = fn source -> source |> Mustache.compile() |> elem(1) |> Exception.message() end

    assert message.("a\n{{#x}}") =~ "Section x isn't closed on line 2, column 0"
    assert message.("{{#x}}{{/y}}") =~ "Section x is closed by y on line 1, column 6"
    assert message.("{{/y}}") =~ "Section y closes but isn't open on line 1, column 0"
    assert message.("{{x") =~ "{{ has no }} on line 1, column 0"
    assert message.("{{=<%>=}}") =~ "doesn't set two delimiters"
    assert message.("{{}}") =~ "A tag's name is missing"
    assert_raise Braces.ParseError, fn -> Mustache.compile!("{{#x}}") end
  end

  test "a partial that doesn't parse, and one that recurses forever" do
    assert {:error, %Braces.ParseError{message: "The partial p: " <> _}} =
             Mustache.render("{{>p}}", %{}, partials: %{"p" => "{{#x}}"})

    assert {:error, %Braces.RenderError{}} =
             Mustache.render("{{>p}}", %{}, partials: %{"p" => "{{>p}}"})
  end
end
