defmodule Braces.Handlebars.Formatter do
  @moduledoc """
  A `mix format` plugin for Handlebars: `.hbs` and `.handlebars` files, and `~HBS`
  sigils.

      # .formatter.exs
      [
        plugins: [Braces.Handlebars.Formatter],
        inputs: ["{lib,test}/**/*.{ex,exs,hbs}", "*.exs"]
      ]

  It formats the inside of each tag, as `Braces.Handlebars.to_string/1` prints it, and leaves the
  text between tags exactly as it is, since in Handlebars that text is the output: indenting
  it would change what the template renders.

  | Before | After |
  | --- | --- |
  | `{{ first_name }}` | `{{first_name}}` |
  | `{{#if  vip }}` … `{{ else }}` | `{{#if vip}}` … `{{else}}` |
  | `{{  money  total  currency = "EUR" }}` | `{{money total currency="EUR"}}` |
  | `{{& raw}}` | `{{{raw}}}` |
  | `{{#each items as \\| item i \\|}}` | `{{#each items as \\|item i\\|}}` |

  Comments are kept as they're written, `{{!-- … --}}` included.

  The result always parses to the same template: when it wouldn't, the source is left as it
  is. A template that doesn't parse raises its `Braces.Handlebars.ParseError`, so `mix format`
  reports it.
  """

  if Code.ensure_loaded?(Mix.Tasks.Format) do
    @behaviour Mix.Tasks.Format
  end

  alias Braces.Handlebars.AST

  @doc false
  def features(_opts), do: [sigils: [:HBS], extensions: [".hbs", ".handlebars"]]

  @doc """
  Formats Handlebars source, as `mix format` does with this plugin.

      iex> Braces.Handlebars.Formatter.format("Hi {{ first_name }}!\\n{{#if  vip }}VIP{{ else }}{{!-- not yet --}}{{/if}}", [])
      "Hi {{first_name}}!\\n{{#if vip}}VIP{{else}}{{!-- not yet --}}{{/if}}"
  """
  def format(source, _opts) do
    ast =
      case Braces.Handlebars.parse_without_processing(source) do
        {:ok, ast} -> ast
        {:error, error} -> raise error
      end

    with {:ok, printed} <- print(ast),
         {:ok, formatted} <- restore_comments(source, ast, printed),
         true <- same?(ast, formatted) do
      formatted
    else
      _unsafe -> source
    end
  end

  defp print(ast) do
    {:ok, Braces.Handlebars.to_string(ast)}
  rescue
    ArgumentError -> :error
  end

  # The printer writes each comment in its shortest form; put back the comments as written.
  defp restore_comments(source, ast, printed) do
    with {:ok, printed_ast} <- Braces.Handlebars.parse_without_processing(printed) do
      originals = Enum.map(comments(ast), &slice(source, &1.loc))
      spans = Enum.map(comments(printed_ast), &span(printed, &1.loc))

      if length(originals) == length(spans) do
        formatted =
          spans
          |> Enum.zip(originals)
          |> Enum.reverse()
          |> Enum.reduce(printed, fn {{start, stop}, original}, text ->
            binary_part(text, 0, start) <>
              original <>
              binary_part(text, stop, byte_size(text) - stop)
          end)

        {:ok, formatted}
      else
        :error
      end
    end
  end

  defp same?(ast, formatted) do
    case Braces.Handlebars.parse_without_processing(formatted) do
      {:ok, formatted_ast} -> comparable(formatted_ast) == comparable(ast)
      {:error, _error} -> false
    end
  end

  # Comments in source order, in every block.
  defp comments(%AST.Program{body: body}), do: Enum.flat_map(body, &comments/1)
  defp comments(%AST.CommentStatement{} = comment), do: [comment]

  defp comments(%{} = node) when is_struct(node) do
    for key <- [:program, :inverse],
        %AST.Program{} = program <- [Map.get(node, key)],
        comment <- comments(program),
        do: comment
  end

  defp comparable(%_{} = node) do
    node
    |> Map.from_struct()
    |> Map.drop([:loc, :original])
    |> Map.new(fn {key, value} -> {key, comparable(value)} end)
  end

  defp comparable(list) when is_list(list), do: Enum.map(list, &comparable/1)
  defp comparable(value), do: value

  defp slice(source, loc) do
    {start, stop} = span(source, loc)
    binary_part(source, start, stop - start)
  end

  defp span(source, %{start: start, end: stop}),
    do: {offset(source, start.line, start.column), offset(source, stop.line, stop.column)}

  # The byte offset of a line (from 1) and a column (from 0, in UTF-16 code units).
  defp offset(source, line, column) do
    lines = String.split(source, "\n")
    before = lines |> Enum.take(line - 1) |> Enum.map(&(byte_size(&1) + 1)) |> Enum.sum()
    before + utf16_bytes(Enum.at(lines, line - 1, ""), column, 0)
  end

  defp utf16_bytes(_text, 0, bytes), do: bytes

  defp utf16_bytes(<<codepoint::utf8, rest::binary>>, units, bytes) do
    size = byte_size(<<codepoint::utf8>>)
    utf16_bytes(rest, units - if(codepoint > 0xFFFF, do: 2, else: 1), bytes + size)
  end

  defp utf16_bytes(_text, _units, bytes), do: bytes
end
