defmodule Braces.ParserSpecTest do
  @moduledoc """
  The cases of handlebars-parser's spec/parser.js (commit c3c048f, version 2.2.4), read from
  test/fixtures/handlebars_parser_spec.json: each source with the AST handlebars-parser prints
  for it, or the error it raises.
  """
  use ExUnit.Case, async: true

  @cases "test/fixtures/handlebars_parser_spec.json" |> File.read!() |> JSON.decode!()

  for %{"kind" => "ast", "source" => source, "expected" => expected} <- @cases do
    test "parses #{inspect(source)}" do
      assert Braces.HandlebarsFixturePrinter.print(
               Braces.HandlebarsParserFixture.processed!(unquote(source))
             ) ==
               unquote(expected) <> "\n"
    end
  end

  for %{"kind" => "error", "source" => source, "pattern" => pattern} <- @cases do
    test "rejects #{inspect(source)}" do
      assert {:error, %Braces.ParseError{message: message}} =
               Braces.HandlebarsParserFixture.processed(unquote(source))

      assert message =~ Regex.compile!(unquote(pattern || ""))
    end
  end
end
