defmodule Braces.UnescapedTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  @payload "<img src=x onerror=alert(1)>"

  defp found(source, opts \\ []) do
    source
    |> Braces.Handlebars.compile!()
    |> Braces.Handlebars.unescaped_outputs(opts)
    |> Enum.map(&{&1.kind, &1.name, &1.line, &1.column})
  end

  test "lists triple-stashes and {{&}}, but not text written in the template" do
    assert found(~s(Hi {{name}}\n{{{bio}}} {{&note}} {{{"<br>"}}})) ==
             [{:unescaped, "bio", 2, 0}, {:unescaped, "note", 2, 10}]
  end

  test "lists block helpers that return a value: lookup, raw blocks and inverted blocks" do
    assert found(~s({{#lookup . "v"}}{{/lookup}}{{{{lookup . "v"}}}}x{{{{/lookup}}}})) ==
             [{:block_helper, "lookup", 1, 0}, {:block_helper, "lookup", 1, 28}]

    assert found(~s({{^lookup . "v"}}{{/lookup}}{{#if a}}{{else lookup . "v"}}{{/if}})) ==
             [{:block_helper, "lookup", 1, 0}, {:block_helper, "lookup", 1, 37}]
  end

  test "built-in block helpers that render their blocks aren't listed" do
    assert found(
             "{{#if a}}{{#each b}}{{#with c}}{{d}}{{/with}}{{/each}}{{else}}{{#unless e}}x{{/unless}}{{/if}}{{#v}}{{/v}}"
           ) ==
             []
  end

  test "looks inside inline partials and partial blocks" do
    assert found(~s({{#*inline "p"}}{{{a}}}{{/inline}}{{#> layout}}{{{b}}}{{/layout}})) ==
             [{:unescaped, "a", 1, 16}, {:unescaped, "b", 1, 47}]
  end

  test "custom helpers: their block calls and unescaped results, and the missing-helper hooks" do
    helpers = %{"button" => fn _url, _options -> "" end, "shout" => fn text, _options -> text end}

    assert found("{{shout a}}{{{shout a}}}{{{button}}}{{#button u}}x{{/button}}",
             helpers: helpers
           ) ==
             [
               {:unescaped, "shout", 1, 11},
               {:unescaped, "button", 1, 24},
               {:block_helper, "button", 1, 36}
             ]

    hooks = %{"helperMissing" => fn _ -> "" end, "blockHelperMissing" => fn _ -> "" end}

    assert found("{{#v}}{{/v}}{{#x 1}}{{/x}}", helpers: hooks) ==
             [
               {:block_helper, "blockHelperMissing", 1, 0},
               {:block_helper, "helperMissing", 1, 12}
             ]

    assert found("{{#v}}{{/v}}{{#x 1}}{{/x}}") == []
  end

  test "takes an AST, and each entry has a description" do
    assert [%{description: ~s("bio" is written without escaping)}] =
             Braces.Handlebars.unescaped_outputs(Braces.Handlebars.parse!("{{{bio}}}"))

    assert [
             %{
               description:
                 ~s(The block helper "lookup" returns a value that is written without escaping)
             }
           ] =
             Braces.Handlebars.unescaped_outputs(
               Braces.Handlebars.parse!(~s({{#lookup . "v"}}{{/lookup}}))
             )
  end

  # Templates built from the constructs above. When none is listed, rendering with every value
  # holding the payload must never write it as it is.
  @pieces [
    "{{v}}",
    "{{{v}}}",
    "{{&v}}",
    ~s({{lookup . "v"}}),
    ~s({{#lookup . "v"}}{{/lookup}}),
    ~s({{{{lookup . "v"}}}}{{{{/lookup}}}}),
    "{{#with this}}{{v}}{{/with}}",
    "{{#each l}}{{this}}{{@key}}{{/each}}",
    "{{#if v}}{{v}}{{else}}{{w}}{{/if}}",
    "{{#v}}{{.}}{{/v}}",
    ~s({{#*inline "p"}}{{v}}{{/inline}}{{> p}}),
    ~s({{> p}}),
    "{{log v}}",
    ~s({{{"<b>"}}})
  ]

  property "a template with nothing listed escapes every value" do
    check all(pieces <- list_of(member_of(@pieces), min_length: 1, max_length: 5)) do
      source = Enum.join(pieces)
      template = Braces.Handlebars.compile!(source)
      data = %{"v" => @payload, "w" => @payload, "l" => [@payload], @payload => @payload}
      partials = %{"p" => Braces.Handlebars.compile!("{{v}}")}

      {:ok, html} =
        ExUnit.CaptureLog.with_log(fn ->
          Braces.Handlebars.render_to_string(template, data, partials: partials)
        end)
        |> elem(0)

      if Braces.Handlebars.unescaped_outputs(template) == [] do
        refute html =~ "<img", "#{inspect(source)} wrote #{inspect(html)}"
      else
        assert html =~ "<img"
      end
    end
  end
end
