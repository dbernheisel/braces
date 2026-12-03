defmodule Handlebars.Snippet do
  @moduledoc false

  def at_utf16_column(source, line, column) do
    with {:ok, text} <- line(source, line, ["\r\n", "\r", "\n"]) do
      text |> utf16_prefix(column) |> caret(text)
    end
  end

  def at_byte_column(source, line, column) do
    with {:ok, text} <- line(source, line, ["\n"]) do
      text = String.trim_trailing(text, "\r")
      text |> binary_slice(0, column - 1) |> caret(text)
    end
  end

  defp line(source, line, breaks) when is_integer(line) and line > 0 do
    case source |> String.split(breaks) |> Enum.at(line - 1) do
      nil -> ""
      text -> {:ok, text}
    end
  end

  defp line(_source, _line, _breaks), do: ""

  defp caret(prefix, text) do
    padding =
      prefix
      |> visible()
      |> String.graphemes()
      |> Enum.map_join(&padding/1)

    "\n\n    " <> visible(text) <> "\n    " <> padding <> "^"
  end

  defp padding("\t"), do: "\t"

  defp padding(grapheme) do
    case :unicode.characters_to_list(grapheme) do
      codepoints when is_list(codepoints) ->
        if Enum.any?(codepoints, &:unicode_util.is_wide/1), do: "  ", else: " "

      _partial ->
        ""
    end
  end

  defp visible(text) do
    text
    |> String.codepoints()
    |> Enum.map_join(fn
      "\t" -> "\t"
      <<codepoint::utf8>> when codepoint < 0x20 -> <<0x2400 + codepoint::utf8>>
      "\d" -> "\u2421"
      <<codepoint::utf8>> when codepoint in 0x80..0x9F -> "\uFFFD"
      codepoint -> codepoint
    end)
  end

  defp utf16_prefix(text, units) do
    text
    |> String.to_charlist()
    |> Enum.reduce_while({"", 0}, fn codepoint, {prefix, count} ->
      if count < units,
        do: {:cont, {prefix <> <<codepoint::utf8>>, count + utf16_units(codepoint)}},
        else: {:halt, {prefix, count}}
    end)
    |> elem(0)
  end

  defp utf16_units(codepoint) when codepoint > 0xFFFF, do: 2
  defp utf16_units(_codepoint), do: 1
end
