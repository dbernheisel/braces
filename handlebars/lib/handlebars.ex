defmodule Handlebars do
  @moduledoc """
  Handlebars templates in Elixir: a parser ported from Handlebars.js's
  [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser), the
  `~HANDLEBARS` sigil (`Handlebars.Sigil`), and a converter from Liquid
  (`Handlebars.Liquid`).

  The parser gives the same AST as handlebars-parser, as `Handlebars.AST` structs, with each
  node's `loc` (`line` from 1, `column` from 0, in UTF-16 code units as Handlebars.js counts). `parse/2` applies Handlebars' whitespace
  control: `~` strips, and block, comment and partial tags alone on a line take the line
  with them. `parse_without_processing/1` leaves the text as written.
  """

  alias Handlebars.{Parser, WhitespaceControl}

  @doc """
  Parses a Handlebars template into its AST, after whitespace control.

  Pass `ignore_standalone: true` to keep the lines around block, comment and partial tags
  alone on their line, as Handlebars.js's `ignoreStandalone` does.

      iex> {:ok, ast} = Handlebars.parse("Hi {{name}}")
      iex> [%Handlebars.AST.ContentStatement{value: "Hi "}, %Handlebars.AST.MustacheStatement{}] = ast.body

      iex> {:error, error} = Handlebars.parse("{{#if a}}{{/each}}")
      iex> error.message
      "if doesn't match each - 1:3"
  """
  def parse(source, opts \\ []) when is_binary(source) do
    with {:ok, program} <- Parser.parse(source) do
      {:ok, WhitespaceControl.process(program, opts)}
    end
  end

  @doc """
  Like `parse/2`, raising `Handlebars.ParseError` when the template doesn't parse.
  """
  def parse!(source, opts \\ []) do
    case parse(source, opts) do
      {:ok, program} -> program
      {:error, error} -> raise error
    end
  end

  @doc """
  Parses a Handlebars template into its AST with no whitespace control: each
  `Handlebars.AST.ContentStatement`'s `value` is the text as written.
  """
  def parse_without_processing(source) when is_binary(source), do: Parser.parse(source)
end
