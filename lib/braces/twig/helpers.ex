defmodule Braces.Twig.Helpers do
  @moduledoc """
  Filters and helpers used by `Braces.Twig` templates.
  """

  use Braces.Handlebars.Helpers

  @doc ~S"""
  Implements the `escape` and `e` filters. Choose the strategy that matches where
  the value is inserted.

      iex> Braces.Twig.render_to_string("{{ value | e('html') }}", %{"value" => "<b>"})
      {:ok, "&lt;b&gt;"}

  ### JavaScript, CSS, and URL components

      iex> Braces.Twig.render_to_string("{{ value | escape('js') }}", %{"value" => "<&"})
      {:ok, "\\u003C\\u0026"}
      iex> Braces.Twig.render_to_string("{{ value | e('css') }}", %{"value" => "a<b"})
      {:ok, "a\\3C b"}
      iex> Braces.Twig.render_to_string("{{ value | e('url') }}", %{"value" => "a/b c"})
      {:ok, "a%2Fb%20c"}

  ### Attribute names

  Use `html_attr` to escape an attribute name. Use `html_attr_relaxed` when the
  name needs characters such as `:`, `@`, or square brackets. In an autoescaped
  HTML template, place `raw` immediately after the explicit strategy so the
  HTML pass preserves the generated entities.

      iex> data = %{"name" => "v-bind:[id]"}
      iex> Braces.Twig.render_to_string("{{ name | e('html_attr') | raw }}", data)
      {:ok, "v-bind&#x3A;&#x5B;id&#x5D;"}
      iex> Braces.Twig.render_to_string("{{ name | e('html_attr_relaxed') | raw }}", data)
      {:ok, "v-bind:[id]"}

  ### Character sets

  The optional second filter argument identifies the input encoding. It
  defaults to UTF-8. ISO-8859-1 and US-ASCII accept bytes in those encodings.

      iex> Braces.Twig.render_to_string("{{ value | e('js', 'ISO-8859-1') }}", %{"value" => <<233>>})
      {:ok, "\\u00E9"}
  """
  def twig_escape(value, strategy, options), do: twig_escape(value, strategy, "UTF-8", options)

  def twig_escape(value, strategy, charset, _options) do
    text = Braces.Jinja.Runtime.text(value, :twig)
    encoding = encoding(charset)

    case strategy do
      "html" ->
        text
        |> utf8(encoding)
        |> Braces.Jinja.Runtime.escape(:twig)
        |> from_utf8(encoding)
        |> Braces.HTML.safe()

      "url" ->
        URI.encode(text, &URI.char_unreserved?/1)

      "js" ->
        text |> utf8(encoding) |> String.codepoints() |> Enum.map_join(&javascript_char/1)

      "css" ->
        text |> utf8(encoding) |> String.codepoints() |> Enum.map_join(&css_char/1)

      strategy when strategy in ["html_attr", "html_attr_relaxed"] ->
        text
        |> utf8(encoding)
        |> String.codepoints()
        |> Enum.map_join(&attribute_char(&1, strategy == "html_attr_relaxed"))

      _other ->
        raise ArgumentError, "Unsupported Twig escaping strategy #{inspect(strategy)}"
    end
  end

  defp encoding(charset) when is_binary(charset) do
    case String.upcase(charset) do
      utf8 when utf8 in ["UTF-8", "UTF8"] -> :utf8
      latin1 when latin1 in ["ISO-8859-1", "ISO8859-1", "LATIN1"] -> :latin1
      ascii when ascii in ["ASCII", "US-ASCII"] -> :ascii
      _other -> raise ArgumentError, "Unsupported Twig character set #{inspect(charset)}"
    end
  end

  defp encoding(charset),
    do: raise(ArgumentError, "Invalid Twig character set #{inspect(charset)}")

  defp utf8(text, :ascii) do
    if String.valid?(text) and text == String.replace(text, ~r/[^\x00-\x7F]/u, ""),
      do: text,
      else: raise(ArgumentError, "Twig escaping needs valid US-ASCII")
  end

  defp utf8(text, encoding) do
    case :unicode.characters_to_binary(text, encoding, :utf8) do
      value when is_binary(value) -> value
      _error -> raise ArgumentError, "Twig escaping needs valid UTF-8"
    end
  end

  defp from_utf8(text, :latin1), do: :unicode.characters_to_binary(text, :utf8, :latin1)
  defp from_utf8(text, _encoding), do: text

  defp css_char(<<char>>) when char in ?a..?z or char in ?A..?Z or char in ?0..?9,
    do: <<char>>

  defp css_char(<<codepoint::utf8>>), do: "\\" <> Integer.to_string(codepoint, 16) <> " "

  defp attribute_char(<<char>>, _relaxed)
       when char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char in ~c",.-_",
       do: <<char>>

  defp attribute_char(<<char>>, true) when char in ~c":@[]", do: <<char>>
  defp attribute_char("\"", _relaxed), do: "&quot;"
  defp attribute_char("&", _relaxed), do: "&amp;"
  defp attribute_char("<", _relaxed), do: "&lt;"
  defp attribute_char(">", _relaxed), do: "&gt;"

  defp attribute_char(<<char>>, _relaxed)
       when (char < 32 and char not in [9, 10, 13]) or char == 127,
       do: "&#xFFFD;"

  defp attribute_char(<<codepoint::utf8>> = char, _relaxed) do
    width = if byte_size(char) == 1, do: 2, else: 4
    "&#x" <> String.pad_leading(Integer.to_string(codepoint, 16), width, "0") <> ";"
  end

  @doc false
  def twig_starts_with(left, right, _options),
    do: is_binary(left) and is_binary(right) and String.starts_with?(left, right)

  @doc false
  def twig_ends_with(left, right, _options),
    do: is_binary(left) and is_binary(right) and String.ends_with?(left, right)

  @doc false
  def twig_matches(value, pattern, _options) do
    with <<open::utf8, rest::binary>> <- pattern,
         false <- Regex.match?(~r/[\p{L}\p{N}\s\\]/u, <<open::utf8>>),
         close = Map.get(%{?( => ?), ?[ => ?], ?{ => ?}, ?< => ?>}, open, open),
         [body, flags] <- split_regex(rest, <<close::utf8>>),
         {:ok, options} <- regex_options(flags),
         {:ok, regex} <- :re.compile(body, options) do
      :re.run(Braces.Jinja.Runtime.text(value, :twig), regex,
        capture: :none,
        match_limit: 1_000_000,
        match_limit_recursion: 100_000
      ) == :match
    else
      _other -> raise ArgumentError, "Invalid Twig regular expression #{inspect(pattern)}"
    end
  end

  defp split_regex(rest, delimiter) do
    case Enum.split(String.split(rest, delimiter), -1) do
      {[], _flags} -> nil
      {body, [flags]} -> [Enum.join(body, delimiter), flags]
    end
  end

  defp regex_options(flags) do
    options = %{
      ?i => :caseless,
      ?m => :multiline,
      ?s => :dotall,
      ?x => :extended,
      ?u => :unicode,
      ?A => :anchored,
      ?D => :dollar_endonly,
      ?U => :ungreedy,
      ?J => :dupnames,
      ?S => nil
    }

    Enum.reduce_while(String.to_charlist(flags), {:ok, []}, fn flag, {:ok, acc} ->
      case Map.fetch(options, flag) do
        {:ok, nil} -> {:cont, {:ok, acc}}
        {:ok, option} -> {:cont, {:ok, [option | acc]}}
        :error -> {:halt, :error}
      end
    end)
  end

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
