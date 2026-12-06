defmodule Braces.ASTSpecTest do
  @moduledoc """
  handlebars-parser's spec/ast.js (commit c3c048f): whitespace control, standalone lines,
  path details and locations.
  """
  use ExUnit.Case, async: true

  alias Braces.HandlebarsParserFixture, as: Parser

  defp raw!(source) do
    {:ok, ast} = Braces.HandlebarsParserFixture.parse(source)
    ast
  end

  describe "whitespace control" do
    test "mustache" do
      ast = Parser.processed!("  {{~comment~}} ")
      assert Enum.at(ast.body, 0).value == ""
      assert Enum.at(ast.body, 2).value == ""

      ast = raw!("  {{~comment~}} ")
      assert Enum.at(ast.body, 0).value == "  "
      assert Enum.at(ast.body, 2).value == " "
    end

    test "block statements" do
      ast = Parser.processed!(" {{# comment~}} \nfoo\n {{~/comment}}")
      assert Enum.at(ast.body, 0).value == ""
      assert hd(Enum.at(ast.body, 1).program.body).value == "foo"

      ast = raw!(" {{# comment~}} \nfoo\n {{~/comment}}")
      assert Enum.at(ast.body, 0).value == " "
      assert hd(Enum.at(ast.body, 1).program.body).value == " \nfoo\n "
    end

    test "tilde on one else-if does not strip trailing whitespace in later branches" do
      [block] = Parser.processed!("{{#if a}}A{{else if b}}B {{~else if c}}C {{/if}}").body
      [b_block] = block.inverse.body
      [c_block] = b_block.inverse.body

      assert hd(block.program.body).value == "A"
      assert hd(b_block.program.body).value == "B"
      assert hd(c_block.program.body).value == "C "
    end

    test "strips whitespace in linear time" do
      spaces = String.duplicate(" ", 100_000)
      ast = Parser.processed!(spaces <> "x" <> spaces <> "{{~foo}}")
      assert hd(ast.body).value == spaces <> "x"
    end

    test "detects standalone lines in linear time" do
      newlines = String.duplicate("\n", 100_000)
      assert hd(Parser.processed!(newlines <> "x{{foo}}").body).value == newlines <> "x"

      assert Enum.at(Parser.processed!("{{foo}}" <> newlines <> "x{{foo}}").body, 1).value ==
               newlines <> "x"
    end

    test "finds partial indentation" do
      spaces = String.duplicate(" ", 1000)
      ast = Parser.processed!(spaces <> "x\n  {{> dude}}\n")
      assert Enum.at(ast.body, 0).value == spaces <> "x\n"
      assert Enum.at(ast.body, 1).indent == "  "
      assert Enum.at(ast.body, 2).value == ""
    end
  end

  describe "paths" do
    test "{{this}}" do
      [%{path: path}] = Parser.processed!("{{this}}").body
      assert {path.original, path.head, path.tail, path.parts} == {"this", nil, [], []}
    end

    test "{{this.bar}}" do
      [%{path: path}] = Parser.processed!("{{this.bar}}").body
      assert {path.original, path.head, path.tail, path.parts} == {"this.bar", "bar", [], ["bar"]}
    end

    test "{{this.#bar}}" do
      [%{path: path}] = Parser.processed!("{{this.#bar}}").body
      assert {path.original, path.head, path.parts} == {"this.#bar", "#bar", ["#bar"]}
    end

    test "{{foo.bar}}" do
      [%{path: path}] = Parser.processed!("{{foo.bar}}").body

      assert {path.original, path.head, path.tail, path.parts} ==
               {"foo.bar", "foo", ["bar"], ["foo", "bar"]}
    end

    test "{{foo.#bar}}" do
      [%{path: path}] = Parser.processed!("{{foo.#bar}}").body

      assert {path.original, path.head, path.tail, path.parts} ==
               {"foo.#bar", "foo", ["#bar"], ["foo", "#bar"]}
    end
  end

  describe "standalone" do
    test "does not mark mustaches as standalone" do
      ast = Parser.processed!("  {{comment}} ")
      assert Enum.at(ast.body, 0).value == "  "
      assert Enum.at(ast.body, 2).value == " "
    end

    test "block mustaches without processing" do
      ast = raw!(" {{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}} ")
      block = Enum.at(ast.body, 1)
      assert Enum.at(ast.body, 0).value == " "
      assert hd(block.program.body).value == " \nfoo\n "
      assert hd(block.inverse.body).value == " \n  bar \n  "
      assert Enum.at(ast.body, 2).value == " "
    end

    test "marks block mustaches as standalone" do
      ast = Parser.processed!(" {{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}} ")
      block = Enum.at(ast.body, 1)
      assert Enum.at(ast.body, 0).value == ""
      assert hd(block.program.body).value == "foo\n"
      assert hd(block.inverse.body).value == "  bar \n"
      assert Enum.at(ast.body, 2).value == ""
    end

    test "marks initial block mustaches as standalone" do
      [block] = Parser.processed!("{{# comment}} \nfoo\n {{/comment}}").body
      assert hd(block.program.body).value == "foo\n"
    end

    test "marks mustaches with children as standalone" do
      [block] = Parser.processed!("{{# comment}} \n{{foo}}\n {{/comment}}").body
      assert Enum.at(block.program.body, 0).value == ""
      assert Enum.at(block.program.body, 1).path.original == "foo"
      assert Enum.at(block.program.body, 2).value == "\n"
    end

    test "marks nested block mustaches as standalone" do
      ast =
        Parser.processed!(
          "{{#foo}} \n{{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}} \n{{/foo}}"
        )

      body = hd(ast.body).program.body
      block = Enum.at(body, 1)
      assert Enum.at(body, 0).value == ""
      assert hd(block.program.body).value == "foo\n"
      assert hd(block.inverse.body).value == "  bar \n"
    end

    test "does not mark nested block mustaches as standalone" do
      ast =
        Parser.processed!(
          "{{#foo}} {{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}} {{/foo}}"
        )

      block = Enum.at(hd(ast.body).program.body, 1)
      assert hd(block.program.body).value == " \nfoo\n"
      assert hd(block.inverse.body).value == "  bar \n  "
    end

    test "does not mark nested initial block mustaches as standalone" do
      ast =
        Parser.processed!(
          "{{#foo}}{{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}}{{/foo}}"
        )

      block = hd(hd(ast.body).program.body)
      assert hd(block.program.body).value == " \nfoo\n"
      assert hd(block.inverse.body).value == "  bar \n  "
    end

    test "marks column 0 block mustaches as standalone" do
      ast = Parser.processed!("test\n{{# comment}} \nfoo\n {{else}} \n  bar \n  {{/comment}} ")
      block = Enum.at(ast.body, 1)
      assert hd(block.program.body).value == "foo\n"
      assert hd(block.inverse.body).value == "  bar \n"
      assert Enum.at(ast.body, 2).value == ""
    end

    # Handlebars.js strips a close tag's indent from the inverse's last node, which for an
    # {{else if}} chain is its block, so the last branch keeps it.
    test "keeps the close tag's indent in the last chained else-if branch, as Handlebars.js does" do
      ast =
        Parser.processed!(
          "  {{#if a}}\n    foo\n  {{else if b}}\n    bar\n  {{else if c}}\n    baz\n  {{/if}}"
        )

      block = Enum.at(ast.body, 1)
      [b_block] = block.inverse.body
      [c_block] = b_block.inverse.body
      assert Enum.at(ast.body, 0).value == ""
      assert hd(block.program.body).value == "    foo\n"
      assert hd(b_block.program.body).value == "    bar\n"
      assert hd(c_block.program.body).value == "    baz\n  "
    end

    test "partials" do
      assert Enum.at(raw!("{{> partial }} ").body, 1).value == " "
      ast = raw!("  {{> partial }} ")
      assert {Enum.at(ast.body, 0).value, Enum.at(ast.body, 1).indent} == {"  ", ""}

      assert Enum.at(Parser.processed!("{{> partial }} ").body, 1).value == ""
      ast = Parser.processed!("  {{> partial }} ")
      assert Enum.at(ast.body, 0).value == ""
      assert Enum.at(ast.body, 1).indent == "  "
      assert Enum.at(ast.body, 2).value == ""
    end

    test "comments" do
      assert Enum.at(raw!("{{! comment }} ").body, 1).value == " "
      assert Enum.at(Parser.processed!("{{! comment }} ").body, 1).value == ""
      ast = Parser.processed!("  {{! comment }} ")
      assert {Enum.at(ast.body, 0).value, Enum.at(ast.body, 2).value} == {"", ""}
      assert hd(Parser.processed!("a{{! comment }}").body).value == "a"
    end
  end

  test "GH1024 - tracks program locations" do
    ast =
      Parser.processed!(
        "\n  {{#if foo}}\n    {{bar}}\n       {{else}}    {{baz}}\n\n     {{/if}}\n    "
      )

    assert ast.loc == %{start: %{line: 1, column: 0}, end: %{line: 7, column: 4}}
    block = Enum.at(ast.body, 1)
    assert block.program.loc == %{start: %{line: 2, column: 13}, end: %{line: 4, column: 7}}
    assert block.inverse.loc == %{start: %{line: 4, column: 15}, end: %{line: 6, column: 5}}
  end

  test "closing braces after a tag are read as handlebars-parser's lexer reads them" do
    for source <- ["{{foo}}}", "{{#if a}}}{{/if}}", "{{#if a}}{{/if}}}", "{{{foo}}}}"] do
      assert {:error, %Braces.ParseError{}} =
               Braces.HandlebarsParserFixture.processed(source)
    end

    assert [_, _, %{value: "}"}] = Parser.processed!("{{{foo}}}{{!}}}").body
    assert [_, %{value: "}"}] = Parser.processed!("{{! c }}}").body
  end

  test "a block whose body starts or ends with a comment isn't standalone" do
    assert [_, %{program: %{body: [_, %{value: "}\n"}, _]}}, _] =
             Parser.processed!("x\n{{#if a}}{{!}}}\n{{!}}{{/if}}\n").body
  end
end
