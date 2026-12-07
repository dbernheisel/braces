defmodule Braces.Twig.Helpers do
  @moduledoc """
  Filters and helpers used by `Braces.Twig` templates.
  """

  use Braces.Handlebars.Helpers

  @doc ~S"""
  Escapes a Twig value for HTML or for the contents of a JavaScript string.

      iex> Braces.Twig.render_to_string("{{ value | escape('js') }}", %{"value" => "<&"})
      {:ok, "\\u003C\\u0026"}
  """
  def twig_escape(value, "html", _options),
    do: Braces.HTML.safe(Braces.Jinja.Runtime.escape(value, :twig))

  def twig_escape(value, "js", _options) do
    value
    |> Braces.Jinja.Runtime.text(:twig)
    |> String.codepoints()
    |> Enum.map_join(&javascript_char/1)
  end

  def twig_escape(_value, strategy, _options),
    do: raise(ArgumentError, "Unsupported Twig escaping strategy #{inspect(strategy)}")

  defp javascript_char(<<char>>)
       when char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char in ~c",._",
       do: <<char>>

  defp javascript_char("\\"), do: "\\\\"
  defp javascript_char("/"), do: "\\/"
  defp javascript_char("\b"), do: "\\b"
  defp javascript_char("\f"), do: "\\f"
  defp javascript_char("\n"), do: "\\n"
  defp javascript_char("\r"), do: "\\r"
  defp javascript_char("\t"), do: "\\t"

  defp javascript_char(<<codepoint::utf8>>) when codepoint < 0x10000, do: js_hex(codepoint)

  defp javascript_char(<<codepoint::utf8>>) do
    scalar = codepoint - 0x10000
    js_hex(0xD800 + div(scalar, 1024)) <> js_hex(0xDC00 + rem(scalar, 1024))
  end

  defp javascript_char(_byte), do: raise(ArgumentError, "Twig escaping needs valid UTF-8")

  defp js_hex(codepoint),
    do: "\\u" <> (codepoint |> Integer.to_string(16) |> String.pad_leading(4, "0"))

  @doc ~S"""
  A map's keys, or a list's indexes, as Twig's `keys` gives them.

  ### Twig `keys`

      iex> template = "{{ value | keys | join(\",\") }}"
      iex> data = %{"value" => %{"name" => "Ada"}}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "name"}
  """
  def keys(map, _options) when is_map(map) and not is_struct(map), do: Map.keys(map)
  def keys(list, _options) when is_list(list), do: Enum.to_list(0..(Kernel.length(list) - 1)//1)
  def keys(_value, _options), do: []
end
