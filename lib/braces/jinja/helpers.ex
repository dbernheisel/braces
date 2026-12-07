defmodule Braces.Jinja.Helpers do
  @moduledoc """
  Filters and helpers used by `Braces.Jinja` templates.
  """

  use Braces.Handlebars.Helpers

  import Braces.Helpers, only: [__text__: 1, __number__: 1, __compare__: 2, __truthy__: 1]

  def is(value, test, _options), do: test(test, value, nil)
  def is(value, test, argument, _options), do: test(test, value, argument)

  defp test("defined", value, _argument), do: value not in [nil, :undefined]
  defp test("undefined", value, _argument), do: value in [nil, :undefined]
  defp test("none", value, _argument), do: value in [nil, :undefined]
  defp test("truthy", value, _argument), do: __truthy__(value)
  defp test("even", value, _argument), do: is_integer(value) and rem(value, 2) == 0
  defp test("odd", value, _argument), do: is_integer(value) and rem(value, 2) == 1
  defp test("number", value, _argument), do: is_number(value)
  defp test("string", value, _argument), do: is_binary(value)
  defp test("sequence", value, _argument), do: is_list(value)
  defp test("mapping", value, _argument), do: is_map(value) and not is_struct(value)

  defp test("divisibleby", value, by),
    do: is_integer(value) and is_integer(by) and by != 0 and rem(value, by) == 0

  defp test("string_containing", value, part),
    do: is_binary(value) and String.contains?(value, __text__(part))

  defp test("string_startingwith", value, part),
    do: is_binary(value) and String.starts_with?(value, __text__(part))

  defp test("string_endingwith", value, part),
    do: is_binary(value) and String.ends_with?(value, __text__(part))

  defp test("empty", value, _argument), do: value in [nil, :undefined, false, "", [], %{}]
  defp test("iterable", value, _argument), do: is_list(value) or test("mapping", value, nil)
  defp test("containing", value, part), do: Braces.Helpers.in(part, value, nil)

  # Liquid's `x == blank` and `x == empty`.
  defp test("blank", value, _argument) when is_binary(value), do: value =~ ~r/\A[ \n\r\t\f\v]*\z/
  defp test("blank", value, _argument), do: value in [nil, :undefined, false, [], %{}]
  defp test("liquid_empty", value, _argument), do: value in ["", [], %{}]
  defp test("sameas", value, other), do: value === other
  defp test("boolean", value, _argument), do: is_boolean(value)
  defp test("true", value, _argument), do: value === true
  defp test("false", value, _argument), do: value === false
  defp test("integer", value, _argument), do: is_integer(value)
  defp test("float", value, _argument), do: is_float(value)
  defp test("lower", value, _argument), do: is_binary(value) and String.downcase(value) == value
  defp test("upper", value, _argument), do: is_binary(value) and String.upcase(value) == value
  defp test("escaped", value, _argument), do: match?({:ok, _}, Braces.SafeString.iodata(value))

  # Jinja's: whether a filter or a test of that name exists.
  defp test("filter", name, _argument) when is_binary(name) do
    find_filter(name, 2) != nil
  end

  defp test("filter", _name, _argument), do: false

  defp test("test", name, _argument) when is_binary(name),
    do: name in ~w(defined undefined none even odd number string sequence mapping divisibleby
      iterable sameas boolean true false integer float lower upper escaped filter test eq ne lt
      le gt ge in equalto lessthan greaterthan callable)

  defp test("test", _name, _argument), do: false
  defp test("js_iterable", value, _argument), do: is_list(value) or is_binary(value)

  defp test(_unknown, _value, _argument), do: false

  @doc ~S"""
  A list sorted, as Jinja's `sort`: `reverse`, `case_sensitive` (false: "a" and "B" sort as
  "a" and "b") and `attribute`, a key, a path, `"a.b"`, or keys, `"a,b"`, to sort items by.
  Given in order or by name: `{{sort xs true}}`, `{{sort xs attribute="name"}}`. A map sorts its
  keys.

  ### Django `dictsortreversed`

      iex> template = "{% for item in value|dictsortreversed:\"name\" %}{{item.name}};{% endfor %}"
      iex> data = %{"value" => [%{"name" => "Bo"}, %{"name" => "Ada"}]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Bo;Ada;"}

  ### HubL `sort`

      iex> template = "{{ value | sort | join(\",\") }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}

  ### Jinja `sort`

      iex> template = "{{ value | sort | join(\",\") }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}

  ### Nunjucks `sort`

      iex> template = "{{ value | sort | join(\",\") }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}

  ### Tera `sort`

      iex> template = "{{ value | sort | join(sep=\",\") }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}

  ### Twig `sort`

      iex> template = "{{ value | sort | join(\",\") }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}
  """
  def sort(value, options), do: sorted(value, options.hash)
  def sort(value, reverse, options), do: sorted(value, Map.put(options.hash, "reverse", reverse))

  def sort(value, reverse, case_sensitive, options),
    do:
      sorted(
        value,
        Map.merge(options.hash, %{"reverse" => reverse, "case_sensitive" => case_sensitive})
      )

  def sort(value, reverse, case_sensitive, attribute, options) do
    sorted(
      value,
      Map.merge(options.hash, %{
        "reverse" => reverse,
        "case_sensitive" => case_sensitive,
        "attribute" => attribute
      })
    )
  end

  defp sorted(value, opts) do
    items =
      case value do
        list when is_list(list) -> list
        map when is_map(map) and not is_struct(map) -> Map.keys(map)
        _other -> []
      end

    paths =
      case opts["attribute"] do
        nil ->
          [[]]

        attribute ->
          attribute |> __text__() |> String.split(",") |> Enum.map(&String.split(&1, "."))
      end

    key = fn item ->
      Enum.map(paths, fn path ->
        value = Enum.reduce(path, item, &Braces.Handlebars.Renderer.__property__(&2, &1))

        if is_binary(value) and opts["case_sensitive"] not in [true, "true"],
          do: String.downcase(value),
          else: value
      end)
    end

    direction = if opts["reverse"] in [true, "true"], do: :desc, else: :asc
    Enum.sort_by(items, key, direction)
  end

  # Jinja's text filters, with its keyword arguments in the options' hash.

  @doc ~S"""
  How many words: runs of letters, digits and `_`.

  ### Django `wordcount`

      iex> template = "{{ value | wordcount }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### HubL `wordcount`

      iex> template = "{{ value | wordcount }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Jinja `wordcount`

      iex> template = "{{ value | wordcount }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Nunjucks `wordcount`

      iex> template = "{{ value | wordcount }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Tera `wordcount`

      iex> template = "{{ value | wordcount }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2"}
  """
  def wordcount(value, _options), do: ~r/\w+/u |> Regex.scan(__text__(value)) |> Kernel.length()

  @doc """
  Each line after the first indented by `width` spaces, or by `width` when it's text, as
  Jinja's `indent`: `first` indents the first line too, and `blank` blank lines.
  """
  def indent(value, width, options),
    do: indent(value, %{options | hash: Map.put(options.hash, "width", width)})

  def indent(value, width, first, options),
    do:
      indent(value, %{
        options
        | hash: Map.merge(options.hash, %{"width" => width, "first" => first})
      })

  def indent(value, width, first, blank, options) do
    hash = Map.merge(options.hash, %{"width" => width, "first" => first, "blank" => blank})
    indent(value, %{options | hash: hash})
  end

  @doc ~S"""
  Indent lines by the given width.

  ### HubL `indent`

      iex> template = "{{ value | indent(2) }}"
      iex> data = %{"value" => "one\ntwo"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "one\n  two"}

  ### Jinja `indent`

      iex> template = "{{ value | indent(2) }}"
      iex> data = %{"value" => "one\ntwo"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "one\n  two"}

  ### Nunjucks `indent`

      iex> template = "{{ value | indent(2) }}"
      iex> data = %{"value" => "one\ntwo"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "one\n  two"}
  """
  def indent(value, options) do
    hash = options.hash

    indention =
      case Map.get(hash, "width", 4) do
        width when is_binary(width) -> width
        width -> String.duplicate(" ", trunc(__number__(width) || 4))
      end

    # Python's splitlines() of the text and a newline: its lines, without a last empty one.
    lines = (__text__(value) <> "\n") |> String.split(~r/\r\n|\r|\n/) |> Enum.drop(-1)

    indented =
      if __truthy__(hash["blank"]) do
        Enum.join(lines, "\n" <> indention)
      else
        [first | rest] = lines
        Enum.join([first | Enum.map(rest, &if(&1 == "", do: &1, else: indention <> &1))], "\n")
      end

    if __truthy__(hash["first"]), do: indention <> indented, else: indented
  end

  @doc ~S"""
  The text in the middle of `width` characters, as Python's `center`.

  ### HubL `center`

      iex> template = "{{ value | center(5) }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, " Tea "}

  ### Jinja `center`

      iex> template = "{{ value | center(5) }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, " Tea "}

  ### Nunjucks `center`

      iex> template = "{{ value | center(5) }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, " Tea "}
  """
  def center(value, options), do: center(value, 80, options)

  def center(value, width, _options) do
    text = __text__(value)
    width = trunc(__number__(width) || 80)
    margin = width - String.length(text)

    if margin <= 0 do
      text
    else
      left = div(margin, 2) + Bitwise.band(Bitwise.band(margin, width), 1)
      String.duplicate(" ", left) <> text <> String.duplicate(" ", margin - left)
    end
  end

  @doc """
  The text in lines of at most `width` characters, as Jinja's `wordwrap`: each line of the
  text wrapped on its own, joined with `wrapstring`, and words longer than a line broken
  unless `break_long_words` is false.
  """
  def wordwrap(value, width, options),
    do: wordwrap(value, %{options | hash: Map.put(options.hash, "width", width)})

  def wordwrap(value, width, break_long_words, options) do
    hash = Map.merge(options.hash, %{"width" => width, "break_long_words" => break_long_words})
    wordwrap(value, %{options | hash: hash})
  end

  @doc ~S"""
  Wrap words at the given width.

  ### Django `wordwrap`

      iex> template = "{{ value | wordwrap: 8 }}"
      iex> data = %{"value" => "tea cake bread"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "tea cake\nbread"}

  ### HubL `wordwrap`

      iex> template = "{{ value | wordwrap(8) }}"
      iex> data = %{"value" => "tea cake bread"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "tea cake\nbread"}

  ### Jinja `wordwrap`

      iex> template = "{{ value | wordwrap(8) }}"
      iex> data = %{"value" => "tea cake bread"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "tea cake\nbread"}
  """
  def wordwrap(value, options) do
    width = trunc(__number__(Map.get(options.hash, "width", 79)) || 79)
    wrapstring = options.hash["wrapstring"] || "\n"
    break? = Map.get(options.hash, "break_long_words", true) not in [false, "false"]

    value
    |> __text__()
    |> String.split(~r/\r\n|\r|\n/)
    |> Enum.map_join(wrapstring, &(&1 |> wrap(width, break?) |> Enum.join(wrapstring)))
  end

  defp wrap(line, width, break?) do
    line
    |> String.split(" ", trim: true)
    |> Enum.flat_map(fn word ->
      if break? and String.length(word) > width,
        do: word |> String.graphemes() |> Enum.chunk_every(width) |> Enum.map(&Enum.join/1),
        else: [word]
    end)
    |> Enum.reduce([], fn
      word, [] ->
        [word]

      word, [current | done] ->
        if String.length(current) + 1 + String.length(word) <= width,
          do: [current <> " " <> word | done],
          else: [word, current | done]
    end)
    |> Enum.reverse()
  end

  @doc ~S"""
  The text with `%s`, `%d`, `%i`, `%f` and `%r` replaced by the arguments, as Python's `%`
  formats them.

  ### HubL `format`

      iex> template = "{{ value | format(2) }}"
      iex> data = %{"value" => "%s cups"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2 cups"}

  ### Jinja `format`

      iex> template = "{{ value | format(2) }}"
      iex> data = %{"value" => "%s cups"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2 cups"}

  ### Twig `format`

      iex> template = "{{ value | format(2) }}"
      iex> data = %{"value" => "%s cups"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "2 cups"}
  """
  def format(value, options), do: python_format(value, [], options)
  def format(value, a, options), do: python_format(value, [a], options)
  def format(value, a, b, options), do: python_format(value, [a, b], options)
  def format(value, a, b, c, options), do: python_format(value, [a, b, c], options)
  def format(value, a, b, c, d, options), do: python_format(value, [a, b, c, d], options)

  defp python_format(value, args, _options) do
    {formatted, _rest} =
      Regex.split(~r/%(?:\.(\d+))?[sdifr%]/, __text__(value), include_captures: true)
      |> Enum.map_reduce(args, fn
        "%%", args ->
          {"%", args}

        "%" <> spec = part, [arg | rest] when spec != "" ->
          {format_one(part, arg), rest}

        part, args ->
          {part, args}
      end)

    Enum.join(formatted)
  end

  defp format_one(spec, arg) do
    case Regex.run(~r/\A%(?:\.(\d+))?([sdifr])\z/, spec) do
      [_spec, _places, type] when type in ["d", "i"] ->
        Integer.to_string(trunc(__number__(arg) || 0))

      [_spec, "", "f"] ->
        :erlang.float_to_binary((__number__(arg) || 0) / 1, decimals: 6)

      [_spec, places, "f"] ->
        :erlang.float_to_binary((__number__(arg) || 0) / 1, decimals: String.to_integer(places))

      [_spec, _places, _type] ->
        __text__(arg)

      nil ->
        spec
    end
  end

  @doc ~S"""
  A number of bytes as text, as Jinja's `filesizeformat`: `3.0 kB`, or with `binary`, `2.9 KiB`.

  ### HubL `filesizeformat`

      iex> template = "{{ value | filesizeformat }}"
      iex> data = %{"value" => 1500}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1.5 kB"}

  ### Jinja `filesizeformat`

      iex> template = "{{ value | filesizeformat }}"
      iex> data = %{"value" => 1500}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1.5 kB"}

  ### Nunjucks `filesizeformat`

      iex> template = "{{ value | filesizeformat }}"
      iex> data = %{"value" => 1500}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1.5 kB"}
  """
  def filesizeformat(value, options), do: filesizeformat(value, false, options)

  def filesizeformat(value, binary, _options) do
    bytes = (__number__(value) || 0) / 1
    binary? = __truthy__(binary)
    base = if binary?, do: 1024, else: 1000

    prefixes =
      if binary?,
        do: ~w(KiB MiB GiB TiB PiB EiB ZiB YiB),
        else: ~w(kB MB GB TB PB EB ZB YB)

    cond do
      bytes == 1 ->
        "1 Byte"

      bytes < base ->
        "#{trunc(bytes)} Bytes"

      true ->
        units = Enum.map(Enum.with_index(prefixes, 2), fn {p, n} -> {p, Integer.pow(base, n)} end)

        {prefix, unit} =
          Enum.find(units, List.last(units), fn {_prefix, unit} -> bytes < unit end)

        :erlang.float_to_binary(base * bytes / unit, decimals: 1) <> " " <> prefix
    end
  end

  @doc """
  The text with its links, `http://`, `https://`, `www.` and domains, and email addresses as
  `<a>` links, escaped, as Jinja's `urlize`: `trim_url_limit`, `rel` (`noopener`), `target`,
  `nofollow` and `extra_schemes`.
  """
  def urlize(value, trim_url_limit, options),
    do: urlize(value, %{options | hash: Map.put(options.hash, "trim_url_limit", trim_url_limit)})

  @doc ~S"""
  Turn URLs in text into links.

  ### Django `urlize`

      iex> template = "{{ value | urlize }}"
      iex> data = %{"value" => "https://example.com"}
      iex> Braces.Django.render_to_string(template, data)
      {:ok, "<a href=\"https://example.com\" rel=\"noopener\">https://example.com</a>"}

  ### HubL `urlize`

      iex> template = "{{ value | urlize }}"
      iex> data = %{"value" => "https://example.com"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "<a href=\"https://example.com\" rel=\"noopener\">https://example.com</a>"}

  ### Jinja `urlize`

      iex> template = "{{ value | urlize }}"
      iex> data = %{"value" => "https://example.com"}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, "<a href=\"https://example.com\" rel=\"noopener\">https://example.com</a>"}

  ### Nunjucks `urlize`

      iex> template = "{{ value | urlize }}"
      iex> data = %{"value" => "https://example.com"}
      iex> Braces.Nunjucks.render_to_string(template, data)
      {:ok, "<a href=\"https://example.com\" rel=\"noopener\">https://example.com</a>"}
  """
  def urlize(value, options) do
    hash = options.hash

    rel =
      if __truthy__(hash["nofollow"]),
        do: "nofollow noopener",
        else: Map.get(hash, "rel", "noopener")

    rel_attr =
      if rel in [nil, false, ""],
        do: "",
        else: ~s( rel="#{Braces.Handlebars.escape(__text__(rel))}")

    target_attr =
      if hash["target"] in [nil, false, ""],
        do: "",
        else: ~s( target="#{Braces.Handlebars.escape(__text__(hash["target"]))}")

    limit = hash["trim_url_limit"] && __number__(hash["trim_url_limit"])

    trim = fn url ->
      if limit && String.length(url) > limit, do: String.slice(url, 0, limit) <> "...", else: url
    end

    extra = List.wrap(hash["extra_schemes"])

    escaped =
      value
      |> __text__()
      |> String.replace(["&", "<", ">", "\"", "'"], fn
        "&" -> "&amp;"
        "<" -> "&lt;"
        ">" -> "&gt;"
        "\"" -> "&#34;"
        "'" -> "&#39;"
      end)

    ~r/(\s+)/
    |> Regex.split(escaped, include_captures: true)
    |> Enum.map_join(fn word ->
      {head, middle} =
        case Regex.run(~r/\A(?:[(<]|&lt;)+/, word) do
          [head] -> {head, binary_part(word, byte_size(head), byte_size(word) - byte_size(head))}
          nil -> {"", word}
        end

      {middle, tail} =
        case Regex.run(~r/(?:[)>.,\n]|&gt;)+\z/, middle) do
          [tail] -> {binary_part(middle, 0, byte_size(middle) - byte_size(tail)), tail}
          nil -> {middle, ""}
        end

      {middle, tail} = balance(middle, tail)
      head <> link(middle, rel_attr, target_attr, trim, extra) <> tail
    end)
    |> Braces.HTML.safe()
  end

  # Brackets the link opens move back from its trailing punctuation.
  defp balance(middle, tail) do
    Enum.reduce([{"(", ")"}, {"<", ">"}, {"&lt;", "&gt;"}], {middle, tail}, fn {open, close},
                                                                               {middle, tail} ->
      opens = occurrences(middle, open)

      if opens <= occurrences(middle, close) do
        {middle, tail}
      else
        Enum.reduce(1..Kernel.min(opens, occurrences(tail, close))//1, {middle, tail}, fn _n,
                                                                                          {middle,
                                                                                           tail} ->
          [before, rest] = String.split(tail, close, parts: 2)
          {middle <> before <> close, rest}
        end)
      end
    end)
  end

  defp occurrences(text, part), do: Kernel.length(String.split(text, part)) - 1

  @http ~r/\A(((https?:\/\/|www\.)(([\w%-]+\.)+)?([a-z]{2,63}|xn--[\w%]{2,59})|([\w%-]{2,63}\.)+(com|net|int|edu|gov|org|info|mil)|(https?:\/\/)((\d{1,3})(\.\d{1,3}){3}))(?::\d{1,5})?(?:[\/?#]\S*)?)\z/iu
  @email ~r/\A\S+@\w[\w.-]*\.\w+\z/u

  defp link(middle, rel, target, trim, extra) do
    cond do
      middle =~ @http and String.starts_with?(middle, ["http://", "https://"]) ->
        ~s(<a href="#{middle}"#{rel}#{target}>#{trim.(middle)}</a>)

      middle =~ @http ->
        ~s(<a href="https://#{middle}"#{rel}#{target}>#{trim.(middle)}</a>)

      String.starts_with?(middle, "mailto:") and
          String.slice(middle, 7..-1//1) =~ @email ->
        ~s(<a href="#{middle}">#{String.slice(middle, 7..-1//1)}</a>)

      String.contains?(middle, "@") and not String.starts_with?(middle, ["www.", "@"]) and
        not String.contains?(middle, ":") and middle =~ @email ->
        ~s(<a href="mailto:#{middle}">#{middle}</a>)

      Enum.any?(extra, &(middle != __text__(&1) and String.starts_with?(middle, __text__(&1)))) ->
        ~s(<a href="#{middle}"#{rel}#{target}>#{middle}</a>)

      true ->
        middle
    end
  end

  @doc ~S"""
  A map as HTML attributes, as Jinja's `xmlattr`: ` key="value"` for each key whose value
  isn't missing or `nil`, escaped.

  ### HubL `xmlattr`

      iex> template = "{{ value | xmlattr }}"
      iex> data = %{"value" => %{"title" => "Tea & Cake"}}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, " title=\"Tea &amp; Cake\""}

  ### Jinja `xmlattr`

      iex> template = "{{ value | xmlattr }}"
      iex> data = %{"value" => %{"title" => "Tea & Cake"}}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, " title=\"Tea &amp; Cake\""}
  """
  def xmlattr(value, options), do: xmlattr(value, true, options)

  def xmlattr(value, autospace, _options) do
    attributes =
      value
      |> xmlattr_pairs()
      |> Enum.reject(fn {_key, value} -> value in [nil, :undefined] end)
      |> tap(
        &Enum.each(&1, fn {key, _value} ->
          if __text__(key) =~ ~r/[\s\/>=]/u,
            do: raise(ArgumentError, "#{inspect(__text__(key))} isn't an attribute's name")
        end)
      )
      |> Enum.map_join(" ", fn {key, value} ->
        ~s(#{Braces.Handlebars.escape(__text__(key))}="#{Braces.Handlebars.escape(__text__(value))}")
      end)

    attributes =
      if __truthy__(autospace) and attributes != "", do: " " <> attributes, else: attributes

    Braces.HTML.safe(attributes)
  end

  defp xmlattr_pairs(pairs) when is_list(pairs) do
    if Enum.all?(pairs, &match?({_, _}, &1)), do: pairs, else: []
  end

  defp xmlattr_pairs(value), do: pairs(value)

  # Jinja's list filters. Their keyword arguments come in the options' hash; `attribute` is a
  # key, a path, "a.b", or an index of each item.

  @doc ~S"""
  The value as text.

  ### Jinja `string`

      iex> template = "{{ value | string }}"
      iex> data = %{"value" => 12}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "12"}

  ### Nunjucks `string`

      iex> template = "{{ value | string }}"
      iex> data = %{"value" => 12}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "12"}
  """
  def string(value, _options), do: __text__(value)

  @doc """
  Displays a value in Python-style notation, wrapping long lists across lines.

      iex> Braces.Jinja.render_to_string("{{ value | pprint }}", %{"value" => ["tea", true]}, escape: false)
      {:ok, "['tea', True]"}
  """
  def pprint(value, _options), do: Braces.Jinja.Runtime.pretty(value)

  @doc ~S"""
  A list of the value's items: a map's keys, or a string's characters.

  ### HubL `list`

      iex> template = "{{ value | list | join(\"-\") }}"
      iex> data = %{"value" => "tea"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "t-e-a"}

  ### Jinja `list`

      iex> template = "{{ value | list | join(\"-\") }}"
      iex> data = %{"value" => "tea"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "t-e-a"}

  ### Nunjucks `list`

      iex> template = "{{ value | list | join(\"-\") }}"
      iex> data = %{"value" => "tea"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "t-e-a"}
  """
  def list(value, _options), do: items(value)

  @doc """
  Selects a random item from a sequence. An empty sequence renders as an undefined value.

      iex> Braces.Jinja.render_to_string("{{ value | random }}", %{"value" => ["tea"]})
      {:ok, "tea"}
      iex> Braces.Jinja.render_to_string("{{ value | random | default('none') }}", %{"value" => []})
      {:ok, "none"}
  """
  def random(value, options) when is_binary(value), do: random(String.codepoints(value), options)
  def random(value, options) when is_tuple(value), do: random(Tuple.to_list(value), options)
  def random([_ | _] = values, _options), do: Enum.random(values)
  def random(_value, _options), do: nil

  @doc ~S"""
  The items without repeats, the first of each kept, as Jinja's `unique`: `case_sensitive`,
  `attribute`.

  ### HubL `unique`

      iex> template = "{{ value | unique | join(\",\") }}"
      iex> data = %{"value" => [2, 1, 2]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2,1"}

  ### Jinja `unique`

      iex> template = "{{ value | unique | join(\",\") }}"
      iex> data = %{"value" => [2, 1, 2]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2,1"}

  ### Nunjucks `unique`

      iex> template = "{{ value | unique | join(\",\") }}"
      iex> data = %{"value" => [2, 1, 2]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "2,1"}

  ### Tera `unique`

      iex> template = "{{ value | unique | join(sep=\",\") }}"
      iex> data = %{"value" => [2, 1, 2]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2,1"}
  """
  def unique(value, options) do
    key = sort_key(options.hash)
    value |> items() |> Enum.uniq_by(&key.(&1))
  end

  @doc ~S"""
  The sum of the items, or of their `attribute`, from `start`.

  ### HubL `sum`

      iex> template = "{{ value | sum }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "7"}

  ### Jinja `sum`

      iex> template = "{{ value | sum }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "7"}

  ### Nunjucks `sum`

      iex> template = "{{ value | sum }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "7"}

  ### Tera `sum`

      iex> template = "{{ value | sum }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "7"}
  """
  def sum(value, options), do: sum(value, options.hash["attribute"], options)

  def sum(value, attribute, options) do
    value
    |> items()
    |> Enum.map(&attribute(&1, attribute))
    |> Enum.reduce(options.hash["start"] || 0, fn item, total ->
      case {__number__(total), __number__(item)} do
        {a, b} when is_number(a) and is_number(b) -> a + b
        _not_numbers -> total
      end
    end)
  end

  @doc ~S"""
  The smallest item, as Jinja's `min`: `case_sensitive`, `attribute`.

  ### HubL `min`

      iex> template = "{{ value | min }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1"}

  ### Jinja `min`

      iex> template = "{{ value | min }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1"}

  ### Nunjucks `min`

      iex> template = "{{ value | min }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1"}

  ### Tera `min`

      iex> template = "{{ value | min }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "1"}

  ### Twig `min`

      iex> template = "{{ value | min }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "1"}
  """
  def min(value, options), do: extreme(value, options, &Enum.min_by/2)

  @doc ~S"""
  The largest item, as Jinja's `max`: `case_sensitive`, `attribute`.

  ### HubL `max`

      iex> template = "{{ value | max }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Jinja `max`

      iex> template = "{{ value | max }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Nunjucks `max`

      iex> template = "{{ value | max }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Tera `max`

      iex> template = "{{ value | max }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Twig `max`

      iex> template = "{{ value | max }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "4"}
  """
  def max(value, options), do: extreme(value, options, &Enum.max_by/2)

  defp extreme(value, options, by) do
    key = sort_key(options.hash)

    case items(value) do
      [] -> nil
      items -> by.(items, &key.(&1))
    end
  end

  @doc ~S"""
  The items in lists of `count`, the last filled with `fill` when it's given.

  ### HubL `batch`

      iex> template = "{{ value | batch(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Jinja `batch`

      iex> template = "{{ value | batch(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Nunjucks `batch`

      iex> template = "{{ value | batch(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Twig `batch`

      iex> template = "{{ value | batch(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "1,2"}
  """
  def batch(value, count, options), do: batch(value, count, nil, options)

  def batch(value, count, fill, options) do
    fill = fill || options.hash["fill_with"]
    count = Kernel.max(trunc(__number__(count) || 1), 1)

    value
    |> items()
    |> Enum.chunk_every(count)
    |> Enum.map(fn chunk ->
      if fill == nil, do: chunk, else: chunk ++ List.duplicate(fill, count - Kernel.length(chunk))
    end)
  end

  @doc ~S"""
  The items in `count` lists, as Jinja's `slice`, the shorter filled with `fill`.

  ### Django `slice`

      iex> template = "{{ value | slice: 2|first|join:\",\" }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### HubL `slice`

      iex> template = "{{ value | slice(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Jinja `slice`

      iex> template = "{{ value | slice(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Nunjucks `slice`

      iex> template = "{{ value | slice(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Tera `slice`

      iex> template = "{{ value | slice(2) | first | join(sep=\",\") }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "1,2"}

  ### Twig `slice`

      iex> template = "{{ value | slice(2) | first | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "1,2"}
  """
  def slice(value, count, options), do: slice(value, count, nil, options)

  def slice(value, count, fill, options) do
    fill = fill || options.hash["fill_with"]
    items = items(value)
    count = Kernel.max(trunc(__number__(count) || 1), 1)
    per = div(Kernel.length(items), count)
    extra = rem(Kernel.length(items), count)

    {slices, _rest} =
      Enum.map_reduce(0..(count - 1)//1, items, fn index, rest ->
        {slice, rest} = Enum.split(rest, per + if(index < extra, do: 1, else: 0))

        slice =
          if fill != nil and extra > 0 and index >= extra, do: slice ++ [fill], else: slice

        {slice, rest}
      end)

    slices
  end

  @doc ~S"""
  Each item through a filter, `map("upper")`, or its `attribute`, `map(attribute="name")`,
  with `default` for an item without it.

  ### HubL `map`

      iex> template = "{{ value | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Jinja `map`

      iex> template = "{{ value | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Nunjucks `map`

      iex> template = "{{ value | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Tera `map`

      iex> template = "{{ value | map(attribute=\"name\") | join(sep=\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Twig `map`

      iex> template = "{{ value | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}
  """
  def map(value, options) do
    attribute = options.hash["attribute"]
    default = options.hash["default"]

    value
    |> items()
    |> Enum.map(fn item ->
      case attribute(item, attribute) do
        nil -> default
        value -> value
      end
    end)
  end

  def map(value, filter, options), do: map_filter(value, filter, [], options)
  def map(value, filter, a, options), do: map_filter(value, filter, [a], options)
  def map(value, filter, a, b, options), do: map_filter(value, filter, [a, b], options)

  defp map_filter(value, filter, args, options) do
    {module, function} =
      find_filter(__text__(filter), Kernel.length(args) + 2) ||
        raise(ArgumentError, "#{__text__(filter)} isn't a filter")

    options = %{options | hash: %{}}
    value |> items() |> Enum.map(&apply(module, function, [&1 | args] ++ [options]))
  end

  defp find_filter(name, arity) do
    Enum.find_value([__MODULE__, Braces.Helpers], fn module ->
      with function when not is_nil(function) <- Map.get(module.__braces_helpers__(), name),
           true <- function_exported?(module, function, arity) do
        {module, function}
      else
        _missing -> nil
      end
    end)
  end

  @doc ~S"""
  The items a test is true for, `select("odd")`, or that are true.

  ### HubL `select`

      iex> template = "{{ value | select(\"odd\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1,3"}

  ### Jinja `select`

      iex> template = "{{ value | select(\"odd\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1,3"}

  ### Nunjucks `select`

      iex> template = "{{ value | select(\"odd\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1,3"}
  """
  def select(value, _options), do: selected(value, nil, nil, [], true)
  def select(value, test, _options), do: selected(value, nil, test, [], true)
  def select(value, test, a, _options), do: selected(value, nil, test, [a], true)

  @doc ~S"""
  The items a test is false for, `reject("odd")`, or that are false.

  ### HubL `reject`

      iex> template = "{{ value | reject(\"even\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "1,3"}

  ### Jinja `reject`

      iex> template = "{{ value | reject(\"even\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "1,3"}

  ### Nunjucks `reject`

      iex> template = "{{ value | reject(\"even\") | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "1,3"}
  """
  def reject(value, _options), do: selected(value, nil, nil, [], false)
  def reject(value, test, _options), do: selected(value, nil, test, [], false)
  def reject(value, test, a, _options), do: selected(value, nil, test, [a], false)

  @doc ~S"""
  The items whose `attribute` a test is true for, or is true.

  ### HubL `selectattr`

      iex> template = "{{ value | selectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Jinja `selectattr`

      iex> template = "{{ value | selectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Nunjucks `selectattr`

      iex> template = "{{ value | selectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def selectattr(value, attribute, _options), do: selected(value, attribute, nil, [], true)

  def selectattr(value, attribute, test, _options),
    do: selected(value, attribute, test, [], true)

  def selectattr(value, attribute, test, a, _options),
    do: selected(value, attribute, test, [a], true)

  @doc ~S"""
  The items whose `attribute` a test is false for, or is false.

  ### HubL `rejectattr`

      iex> template = "{{ value | rejectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Jinja `rejectattr`

      iex> template = "{{ value | rejectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Nunjucks `rejectattr`

      iex> template = "{{ value | rejectattr(\"sold\") | map(attribute=\"name\") | join(\", \") }}"
      iex> data = %{"value" => [%{"name" => "Tea", "sold" => true}, %{"name" => "Cake", "sold" => false}]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """
  def rejectattr(value, attribute, _options), do: selected(value, attribute, nil, [], false)

  def rejectattr(value, attribute, test, _options),
    do: selected(value, attribute, test, [], false)

  def rejectattr(value, attribute, test, a, _options),
    do: selected(value, attribute, test, [a], false)

  defp selected(value, attribute, test, args, keep) do
    Enum.filter(items(value), fn item ->
      item = attribute(item, attribute)

      passes =
        if test == nil, do: python_truthy?(item), else: __test__(__text__(test), item, args)

      passes == keep
    end)
  end

  @doc false
  # A test by any of Jinja's names, its comparisons included.
  def __test__(name, value, [other]) when name in ~w(== eq equalto),
    do: __compare__(value, other) == :eq

  def __test__(name, value, [other]) when name in ~w(!= ne), do: __compare__(value, other) != :eq

  def __test__(name, value, [other]) when name in ~w(< lt lessthan),
    do: __compare__(value, other) == :lt

  def __test__(name, value, [other]) when name in ~w(<= le),
    do: __compare__(value, other) in [:lt, :eq]

  def __test__(name, value, [other]) when name in ~w(> gt greaterthan),
    do: __compare__(value, other) == :gt

  def __test__(name, value, [other]) when name in ~w(>= ge),
    do: __compare__(value, other) in [:gt, :eq]

  def __test__("in", value, [container]), do: Braces.Helpers.in(value, container, nil)
  def __test__(name, value, args), do: test(name, value, List.first(args))

  defp python_truthy?(value),
    do: value not in [nil, :undefined, false, "", [], %{}] and value != 0

  @doc ~S"""
  The items in groups by their `attribute`, as Jinja's `groupby`: `{grouper, items}` pairs in
  the groupers' order, read as `group.grouper` and `group.list`, or in a loop as
  `for grouper, items in …`; `default` for an item without it, and `case_sensitive`.

  ### HubL `groupby`

      iex> template = "{% for group in value | groupby(\"kind\") %}{{ group.grouper }};{% endfor %}"
      iex> data = %{"value" => [%{"kind" => "fruit"}, %{"kind" => "tea"}, %{"kind" => "fruit"}]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "fruit;tea;"}

  ### Jinja `groupby`

      iex> template = "{% for group in value | groupby(\"kind\") %}{{ group.grouper }};{% endfor %}"
      iex> data = %{"value" => [%{"kind" => "fruit"}, %{"kind" => "tea"}, %{"kind" => "fruit"}]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "fruit;tea;"}

  ### Nunjucks `groupby`

      iex> template = "{% for group in value | groupby(\"kind\") %}{{ group.grouper }};{% endfor %}"
      iex> data = %{"value" => [%{"kind" => "fruit"}, %{"kind" => "tea"}, %{"kind" => "fruit"}]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "fruit;tea;"}

  ### Tera `groupby`

      iex> template = "{% for group in value | groupby(\"kind\") %}{{ group.grouper }};{% endfor %}"
      iex> data = %{"value" => [%{"kind" => "fruit"}, %{"kind" => "tea"}, %{"kind" => "fruit"}]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "fruit;tea;"}
  """
  def groupby(value, attribute, options) do
    default = options.hash["default"]
    cased? = options.hash["case_sensitive"] in [true, "true"]

    grouper = fn item ->
      case attribute(item, attribute) do
        nil -> default
        key -> key
      end
    end

    value
    |> items()
    |> Enum.group_by(fn item ->
      key = grouper.(item)
      if is_binary(key) and not cased?, do: String.downcase(key), else: key
    end)
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map(fn {_key, items} -> {grouper.(hd(items)), items} end)
  end

  @doc ~S"""
  A map's `{key, value}` pairs sorted by key, or `by: "value"`, as Jinja's `dictsort`.

  ### Django `dictsort`

      iex> template = "{% for item in value|dictsort:\"name\" %}{{item.name}};{% endfor %}"
      iex> data = %{"value" => [%{"name" => "Bo"}, %{"name" => "Ada"}]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Ada;Bo;"}

  ### HubL `dictsort`

      iex> template = "{{ value | dictsort | first | first }}"
      iex> data = %{"value" => %{"b" => 2, "a" => 1}}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "a"}

  ### Jinja `dictsort`

      iex> template = "{{ value | dictsort | first | first }}"
      iex> data = %{"value" => %{"b" => 2, "a" => 1}}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "a"}

  ### Nunjucks `dictsort`

      iex> template = "{{ value | dictsort | first | first }}"
      iex> data = %{"value" => %{"b" => 2, "a" => 1}}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "a"}
  """
  def dictsort(value, options) do
    by = if options.hash["by"] == "value", do: 1, else: 0
    cased? = options.hash["case_sensitive"] in [true, "true"]
    direction = if options.hash["reverse"] in [true, "true"], do: :desc, else: :asc

    value
    |> pairs()
    |> Enum.sort_by(
      fn pair ->
        key = elem(pair, by)
        if is_binary(key) and not cased?, do: String.downcase(key), else: key
      end,
      direction
    )
  end

  @doc ~S"""
  A map's `{key, value}` pairs, as Jinja's `items`.

  ### HubL `items`

      iex> template = "{{ value | items | first | first }}"
      iex> data = %{"value" => %{"name" => "Ada"}}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "name"}

  ### Jinja `items`

      iex> template = "{{ value | items | first | first }}"
      iex> data = %{"value" => %{"name" => "Ada"}}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "name"}
  """
  def items(value, _options), do: pairs(value)

  defp pairs(map) when is_map(map) and not is_struct(map),
    do: Braces.Handlebars.Renderer.__entries__(map)

  defp pairs(_value), do: []

  defp items(list) when is_list(list), do: list
  defp items(tuple) when is_tuple(tuple), do: Tuple.to_list(tuple)
  defp items(text) when is_binary(text), do: String.graphemes(text)
  defp items(map) when is_map(map) and not is_struct(map), do: Map.keys(map)
  defp items(_value), do: []

  defp attribute(item, nil), do: item

  defp attribute(tuple, attribute) when is_tuple(tuple),
    do: attribute(Tuple.to_list(tuple), attribute)

  defp attribute(item, attribute) when is_integer(attribute),
    do: Braces.Handlebars.Renderer.__property__(item, attribute)

  defp attribute(item, attribute) do
    attribute
    |> __text__()
    |> String.split(".")
    |> Enum.reduce(item, &Braces.Handlebars.Renderer.__property__(&2, &1))
  end

  # How sort, unique, min and max compare items: by `attribute`, a path, or paths separated by
  # commas, ignoring case unless `case_sensitive`.
  defp sort_key(opts) do
    paths =
      case opts["attribute"] do
        nil -> [nil]
        attribute when is_integer(attribute) -> [attribute]
        attribute -> attribute |> __text__() |> String.split(",")
      end

    fn item ->
      Enum.map(paths, fn path ->
        value = attribute(item, path)

        if is_binary(value) and opts["case_sensitive"] not in [true, "true"],
          do: String.downcase(value),
          else: value
      end)
    end
  end

  @doc ~S"""
  Convert a value to an integer.

  ### HubL `int`

      iex> template = "{{ value | int }}"
      iex> data = %{"value" => "12"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "12"}

  ### Jinja `int`

      iex> template = "{{ value | int }}"
      iex> data = %{"value" => "12"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "12"}

  ### Nunjucks `int`

      iex> template = "{{ value | int }}"
      iex> data = %{"value" => "12"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "12"}

  ### Tera `int`

      iex> template = "{{ value | int }}"
      iex> data = %{"value" => "12"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "12"}
  """
  def int(value, options), do: int(value, Map.get(options.hash, "default", 0), options)

  def int(value, default, options),
    do: int(value, default, Map.get(options.hash, "base", 10), options)

  # Jinja's int: a number, a string of one in `base`, or one with a 0x, 0o or 0b prefix in
  # base 16, 8 and 2, or `default`.
  def int(value, default, base, _options) when is_binary(value) do
    text = value |> String.trim() |> String.replace("_", "")
    base = trunc(__number__(base) || 10)

    {digits, base} =
      case String.downcase(text) do
        "0x" <> digits when base in [16, 0] -> {digits, 16}
        "0o" <> digits when base in [8, 0] -> {digits, 8}
        "0b" <> digits when base in [2, 0] -> {digits, 2}
        _other -> {text, if(base == 0, do: 10, else: base)}
      end

    case Integer.parse(digits, base) do
      {integer, ""} ->
        integer

      _not_integer when base == 10 ->
        case Float.parse(text) do
          {float, ""} -> trunc(float)
          _not_number -> default
        end

      _not_integer ->
        default
    end
  end

  def int(value, default, _base, _options) do
    case __number__(value) do
      x when is_number(x) -> trunc(x)
      _not_number -> default
    end
  end

  @doc ~S"""
  Convert a value to a floating-point number.

  ### HubL `float`

      iex> template = "{{ value | float }}"
      iex> data = %{"value" => "2.5"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2.5"}

  ### Jinja `float`

      iex> template = "{{ value | float }}"
      iex> data = %{"value" => "2.5"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2.5"}

  ### Nunjucks `float`

      iex> template = "{{ value | float }}"
      iex> data = %{"value" => "2.5"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "2.5"}

  ### Tera `float`

      iex> template = "{{ value | float }}"
      iex> data = %{"value" => "2.5"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2.5"}
  """
  def float(value, options), do: float(value, Map.get(options.hash, "default", 0.0), options)

  def float(value, default, _options) do
    case __number__(value) do
      x when is_number(x) -> x / 1
      _not_number -> default
    end
  end
end
