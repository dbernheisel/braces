defmodule Braces.MustacheTest do
  use ExUnit.Case, async: true

  alias Braces.Mustache

  doctest Mustache

  @specs Path.wildcard("test/fixtures/mustache_spec/*.json")
  for path <- @specs, do: @external_resource(path)

  for path <- @specs,
      %{"name" => name, "template" => template, "data" => data, "expected" => expected} = test <-
        path |> File.read!() |> JSON.decode!() |> Map.fetch!("tests") do
    @tag spec: Path.basename(path, ".json")
    test "#{Path.basename(path, ".json")}: #{name}" do
      partials = unquote(Macro.escape(Map.get(test, "partials", %{})))

      assert Mustache.render_to_string(unquote(template), unquote(Macro.escape(data)),
               partials: partials
             ) ==
               {:ok, unquote(expected)}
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
    assert_raise Mustache.ParseError, fn -> Mustache.compile!("{{#x}}") end
  end

  test "a partial that doesn't parse, and one that recurses forever" do
    assert {:error, %Mustache.ParseError{message: "The partial p: " <> _}} =
             Mustache.render("{{>p}}", %{}, partials: %{"p" => "{{#x}}"})

    assert {:error, %ArgumentError{}} =
             Mustache.render("{{>p}}", %{}, partials: %{"p" => "{{>p}}"})
  end
end
