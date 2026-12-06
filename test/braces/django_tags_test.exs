defmodule Braces.DjangoTagsTest do
  use ExUnit.Case, async: false

  alias Braces.Django

  defmodule EmailLibrary do
    use Braces.Handlebars.Helpers

    def shout(value, _options), do: String.upcase(value)
    def label(value, _options), do: "[" <> value <> "]"
  end

  test "cycles repeat independently and accept variables and quoted values" do
    source =
      ~S({% for item in items %}{% cycle "first row" next %}:{% cycle "x" "y" %};{% endfor %})

    assert Django.render_to_string(source, %{"items" => [1, 2, 3], "next" => "<even>"}) ==
             {:ok, "first row:x;&lt;even&gt;:y;first row:x;"}
  end

  test "named cycles share their position and silent cycles still bind their current value" do
    source =
      ~S({% cycle "odd" "even" as row silent %}{{ row }}|{% cycle row %}{{ row }}|{% cycle row %}{{ row }})

    template = Braces.compile!(source, language: :django)
    assert Braces.render_to_string(template, %{}) == {:ok, "odd|even|odd"}
    assert Braces.render_to_string(template, %{}) == {:ok, "odd|even|odd"}

    assert Django.render_to_string(~S({% cycle "odd" "even" as row %}/{% cycle row %}), %{}) ==
             {:ok, "odd/even"}
  end

  test "loads the built-in humanize filter" do
    assert Django.render_to_string("{% load humanize %}{{ count|intcomma }}", %{"count" => 12345}) ==
             {:ok, "12,345"}

    assert {:error, %Braces.RenderError{}} =
             Django.render("{{ count|intcomma }}", %{"count" => 12})
  end

  test "loads registered libraries and selected members in source order" do
    previous = Application.fetch_env(:braces, :django_libraries)

    Application.put_env(:braces, :django_libraries, %{
      "email" => %{filters: EmailLibrary, tags: %{"badge" => {EmailLibrary, :label}}}
    })

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:braces, :django_libraries, value)
        :error -> Application.delete_env(:braces, :django_libraries)
      end
    end)

    source = "{% load shout badge from email %}{{ name|shout }} {% badge name %}"
    assert Django.render_to_string(source, %{"name" => "Ada"}) == {:ok, "ADA [Ada]"}

    assert Django.render_to_string("{% load email %}{% badge name %}", %{"name" => "<Ada>"}) ==
             {:ok, "[&lt;Ada&gt;]"}

    assert {:error, %Braces.ParseError{}} = Django.compile("{% badge name %}{% load email %}")
    assert {:error, %Braces.ParseError{}} = Django.compile("{% load missing from email %}")
  end

  test "reports invalid cycle names and unknown libraries at their tags" do
    assert {:error, %Braces.ParseError{line: 2}} = Django.compile("\n{% cycle missing %}")
    assert {:error, %Braces.ParseError{line: 2}} = Django.compile("\n{% load missing %}")
  end

  test "runtime-only tags report conversion errors" do
    for source <- [~S({% cycle "odd" "even" %}), "{% load humanize %}{{ count|intcomma }}"],
        target <- [:handlebars, :liquid, :jinja] do
      assert {:error, %Braces.ConversionError{}} =
               Braces.convert(source, from: :django, to: target)
    end
  end
end
