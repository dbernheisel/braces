defmodule Braces.MustachioTest do
  use ExUnit.Case, async: true

  alias Braces.Mustachio

  doctest Mustachio

  @data %{
    "name" => "Ada",
    "company" => %{
      "name" => "Acme",
      "employees" => [%{"name" => "Bo"}, %{"name" => "Cy"}],
      "ceo" => %{"name" => "Di"}
    },
    "tags" => ["a", "b"],
    "missing" => nil,
    "placeholder" => "P",
    "html" => "<b>"
  }

  defp render(mustachio, data \\ @data, opts \\ []) do
    source = Mustachio.convert!(mustachio)

    {:ok, rendered} =
      Braces.Handlebars.render_to_string(
        Braces.Handlebars.compile!(source),
        data,
        Keyword.put(opts, :helpers, Braces.Handlebars.ConversionHelpers)
      )

    assert Mustachio.render_to_string(mustachio, data, opts) == {:ok, rendered}
    rendered
  end

  test "values, escaped unless in {{{ }}} or {{& }}" do
    assert render("{{ name }} {{html}} {{{ html }}} {{& html}} {{ nope }}") ==
             "Ada &lt;b&gt; <b> <b> "
  end

  test "tag parsing preserves UTF-8 names and byte offsets" do
    source = "Préface {{ café }} | {{{ café }}}"
    data = %{"café" => "<b>Thé</b>"}

    assert Mustachio.render_to_string(source, data) ==
             {:ok, "Préface &lt;b&gt;Thé&lt;/b&gt; | <b>Thé</b>"}
  end

  test "uses Mustachio boolean text, HTML escaping, and object truthiness" do
    source = "{{yes}}|{{no}}|{{html}}|{{#object}}present{{/object}}{{^object}}empty{{/object}}"
    template = Braces.compile!(source, language: :mustachio)
    data = %{yes: true, no: false, html: "<a x=`&>", object: %{}}

    assert Braces.render_to_string(template, data) == {:ok, "True|False|&lt;a x=`&amp;&gt;|empty"}

    assert Braces.render_to_string(template, %{data | object: %{name: "Ada"}}) ==
             {:ok, "True|False|&lt;a x=`&amp;&gt;|present"}
  end

  test "converted sections retain empty object truthiness" do
    assert render("{{#company}}present{{^company}}empty{{/company}}", %{"company" => %{}}) ==
             "empty"
  end

  test "sections render once in their value's context, with {{^x}} as else" do
    assert render("{{#company}}{{ name }}{{^company}}none{{/company}}") == "Acme"
    assert render("{{^company}}none{{#company}}{{ name }}{{/company}}") == "Acme"
    assert render("{{#company}}{{ name }}{{^company}}none{{/company}}", %{}) == "none"
    assert render("{{#tags}}[{{.}}]{{/tags}}") == "[a,b]"
    assert render("{{#missing}}x{{/missing}}{{^missing}}none{{/missing}}") == "none"
  end

  test "an inverted section's names are read in its missing value" do
    assert render("{{^missing}}{{placeholder}}|{{../placeholder}}{{/missing}}") == "|P"
  end

  test "#each repeats, and ../ goes up one segment" do
    assert render(
             "{{#each company.employees}}{{name}} of {{../../name}} ({{../../../name}}); {{/each}}"
           ) ==
             "Bo of Acme (Ada); Cy of Acme (Ada); "

    assert render("{{#company.ceo}}{{name}} {{../name}} {{../../name}}{{/company.ceo}}") ==
             "Di Acme Ada"

    assert render("{{#each tags}}[{{.}}]{{/each}}") == "[a][b]"
  end

  test "keeps the lines around block tags, and drops comments" do
    assert render("<ul>\n  {{#each tags}}\n  <li>{{.}}</li>\n  {{/each}}\n</ul>{{! note }}") ==
             "<ul>\n  \n  <li>a</li>\n  \n  <li>b</li>\n  \n</ul>"
  end

  test "layouts' @content, and pm:unsubscribe" do
    data = Map.put(@data, "pm:unsubscribe", "https://u")

    assert render("<main>{{{ @content }}}</main> {{{ pm:unsubscribe }}}", data,
             data: %{"content" => Braces.Handlebars.safe("<p>Hi</p>")}
           ) == "<main><p>Hi</p></main> https://u"
  end

  test "errors" do
    message = fn source -> source |> Mustachio.convert() |> elem(1) |> Exception.message() end

    assert message.("{{#a}}x") == "{{#a}} isn't closed on line 1, column 0"
    assert message.("{{#a}}x{{/b}}") == "{{#a}} is closed by {{/b}} on line 1, column 0"
    assert message.("{{#each a}}x{{/a}}") == "{{#each a}} is closed by {{/a}} on line 1, column 0"
    assert message.("\n {{a-b}}") == "{{a-b}} isn't a valid path on line 2, column 1"
    assert message.("{{@index}}") == "{{@index}} isn't a valid path on line 1, column 0"
    assert message.("{{/x}}") == "{{/x}} closes a block that isn't open on line 1, column 0"
  end
end
