defmodule Braces.Filters do
  @moduledoc """
  The filters, tests and operators of Jinja, Django, Nunjucks, Twig, Tera, Mailchimp, HubL and
  Klaviyo, which those languages' modules render with. They're Handlebars helpers, so a
  template converted to Handlebars renders with them too:

      {:ok, source} = Braces.Django.convert("Hi {{ first_name|default:'friend'|title }}")
      source
      #=> "Hi {{title (default first_name \\"friend\\")}}"

      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), %{}, helpers: Braces.Filters)
      #=> {:ok, "Hi Friend"}

  Add your own helpers after them, `helpers: [Braces.Filters, MyApp.EmailHelpers]`, for
  filters that aren't here: a filter is converted to a helper of the same name.

  Values are true unless they're `nil`, `false`, `0`, `""`, `[]` or `%{}`, as in Python.
  Comparisons compare numbers as numbers, and a number with a string that is a number, so
  `"18"` equals `18`, as Mailchimp's merge fields and Klaviyo's `== 1` expect. Other values
  are compared as strings.

  ## Helpers

  - Comparisons: `eq`, `ne`, `gt`, `gte`, `lt`, `lte`, `in` (a list's element, a map's key,
    or a substring), `and`, `or`, `not`, and `is` for HubL's tests (`defined`, `undefined`,
    `none`, `truthy`, `even`, `odd`, `number`, `string`, `sequence`, `mapping`,
    `divisibleby`, `string_containing`, `string_startingwith`, `string_endingwith`, `empty`,
    `iterable`, `containing`, `boolean`, `true`, `false`, `integer`, `float`, `lower`,
    `upper`, `escaped`, `filter`, `test`).
  - Text: `upper` (`upcase`), `lower` (`downcase`), `title`, `capitalize` (`capfirst`),
    `trim` (with `chars`), `truncate`, `truncate_after`, `replace` (`find_replace`),
    `striptags` (`strip_html`), `urlencode`, `escape` (`e`, `escape_html`), `safe`, `append`,
    `prepend`, `concat`, `split`, `string`, and Jinja's `wordcount`, `wordwrap`, `indent`,
    `center`, `format`, `filesizeformat`, `urlize` and `xmlattr`.
  - Lists: `length` (`size`, `count`), `join`, `first`, `last`, `reverse`, and Jinja's
    `sort`, `list`, `unique`, `sum`, `min`, `max`, `batch`, `slice`, `map`, `select`,
    `reject`, `selectattr`, `rejectattr`, `groupby`, `dictsort` and `items`, with Jinja's
    keyword arguments as the hash: `{{sort people attribute="name"}}`. `groupby`, `dictsort`
    and `items` give `{key, value}` tuples.
  - Numbers in words: `ordinal` (`3rd`), `number_words` (`three`) and `ordinal_words`
    (`third`), for numbers from 0 to 99.
  - Numbers: `add` (`plus`), `subtract` (`minus`), `multiply`, `divide`, `modulo`, `round`,
    `abs`, `int` (with `default` and `base`), `float` (with `default`), `floatformat`.
  - `default`: the value, or the fallback when the value isn't true. With `undefined: true`,
    as Jinja's `default` without its second argument, only when it's missing; with
    `empty: true`, as Twig's, when it's missing, `false`, `""`, `[]` or `%{}`; with `truth:`,
    when it's false by that language's rules, as `truthy`.
  - `truthy`: whether a value is true, by Python's rules or a language's, `(truthy x "liquid")`.
  - Dates: `date` formats a date with PHP's and Django's format characters, as
    `*|DATE:d/m/y|*` and Klaviyo's `|date:'F j, Y'`; `strftime` formats one with `%Y-%m-%d`;
    `now` is the current time in UTC; and
    `format_date_string` reads an ISO 8601 string.
  """

  use Braces.Handlebars.Helpers

  import Kernel, except: [length: 1, max: 2, min: 2]

  # Comparisons

  def eq(a, b, _options), do: compare(a, b) == :eq

  @doc "A map's keys, or a list's indexes, as Twig's `keys` gives them."
  def keys(map, _options) when is_map(map) and not is_struct(map), do: Map.keys(map)
  def keys(list, _options) when is_list(list), do: Enum.to_list(0..(Kernel.length(list) - 1)//1)
  def keys(_value, _options), do: []

  @doc "Liquid's range, `(1..5)`: the integers from one to the other, both included."
  def liquid_range(from, to, _options),
    do: Enum.to_list(liquid_integer(from)..liquid_integer(to)//1)

  @doc "A Liquid loop's `offset:`: the list after its first `count` items."
  def liquid_offset(list, count, _options),
    do: list |> liquid_list() |> Enum.drop(Kernel.max(liquid_integer(count), 0))

  @doc "A Liquid loop's `limit:`: the list's first `count` items."
  def liquid_limit(list, count, _options),
    do: list |> liquid_list() |> Enum.take(Kernel.max(liquid_integer(count), 0))

  # A negative offset takes away from the limit, since the loop ends at offset + limit.
  def liquid_limit(list, count, offset, options),
    do: liquid_limit(list, liquid_integer(count) + Kernel.min(liquid_integer(offset), 0), options)

  defp liquid_list(list) when is_list(list), do: list
  defp liquid_list(map) when is_map(map) and not is_struct(map), do: Enum.to_list(map)
  defp liquid_list(nil), do: []
  defp liquid_list(value), do: [value]

  defp liquid_integer(value) when is_integer(value), do: value
  defp liquid_integer(value) when is_float(value), do: trunc(value)

  defp liquid_integer(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {integer, _rest} -> integer
      :error -> 0
    end
  end

  defp liquid_integer(_value), do: 0

  @doc "An empty list, for a template with no literal for one."
  def empty_list(_options), do: []

  @doc "An empty map, for a template with no literal for one."
  def empty_map(_options), do: %{}
  def ne(a, b, _options), do: compare(a, b) != :eq
  def gt(a, b, _options), do: compare(a, b) == :gt
  def gte(a, b, _options), do: compare(a, b) in [:gt, :eq]
  def lt(a, b, _options), do: compare(a, b) == :lt
  def lte(a, b, _options), do: compare(a, b) in [:lt, :eq]

  def unquote(:and)(a, b, _options), do: if(truthy?(a), do: b, else: a)
  def unquote(:and)(a, b, c, _options), do: Enum.find([a, b], c, &(not truthy?(&1)))
  def unquote(:or)(a, b, _options), do: if(truthy?(a), do: a, else: b)
  def unquote(:or)(a, b, c, _options), do: Enum.find([a, b], c, &truthy?/1)
  def unquote(:not)(value, _options), do: not truthy?(value)

  def unquote(:in)(item, container, _options) when is_list(container),
    do: Enum.any?(container, &(compare(item, &1) == :eq))

  def unquote(:in)(item, container, _options) when is_map(container) and not is_struct(container),
    do: Map.has_key?(container, to_string(item))

  def unquote(:in)(item, container, _options) when is_binary(container),
    do: String.contains?(container, text(item))

  def unquote(:in)(_item, _container, _options), do: false

  def is(value, test, _options), do: test(test, value, nil)
  def is(value, test, argument, _options), do: test(test, value, argument)

  defp test("defined", value, _argument), do: value not in [nil, :undefined]
  defp test("undefined", value, _argument), do: value in [nil, :undefined]
  defp test("none", value, _argument), do: value in [nil, :undefined]
  defp test("truthy", value, _argument), do: truthy?(value)
  defp test("even", value, _argument), do: is_integer(value) and rem(value, 2) == 0
  defp test("odd", value, _argument), do: is_integer(value) and rem(value, 2) == 1
  defp test("number", value, _argument), do: is_number(value)
  defp test("string", value, _argument), do: is_binary(value)
  defp test("sequence", value, _argument), do: is_list(value)
  defp test("mapping", value, _argument), do: is_map(value) and not is_struct(value)

  defp test("divisibleby", value, by),
    do: is_integer(value) and is_integer(by) and by != 0 and rem(value, by) == 0

  defp test("string_containing", value, part),
    do: is_binary(value) and String.contains?(value, text(part))

  defp test("string_startingwith", value, part),
    do: is_binary(value) and String.starts_with?(value, text(part))

  defp test("string_endingwith", value, part),
    do: is_binary(value) and String.ends_with?(value, text(part))

  defp test("empty", value, _argument), do: value in [nil, :undefined, false, "", [], %{}]
  defp test("iterable", value, _argument), do: is_list(value) or test("mapping", value, nil)
  defp test("containing", value, part), do: __MODULE__.in(part, value, nil)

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
  defp test("escaped", value, _argument), do: is_struct(value, Braces.Handlebars.SafeString)

  # Jinja's: whether a filter or a test of that name exists.
  defp test("filter", name, _argument) when is_binary(name) do
    function_exported?(__MODULE__, String.to_existing_atom(name), 2)
  rescue
    ArgumentError -> false
  end

  defp test("filter", _name, _argument), do: false

  defp test("test", name, _argument) when is_binary(name),
    do: name in ~w(defined undefined none even odd number string sequence mapping divisibleby
      iterable sameas boolean true false integer float lower upper escaped filter test eq ne lt
      le gt ge in equalto lessthan greaterthan callable)

  defp test("test", _name, _argument), do: false
  defp test("js_iterable", value, _argument), do: is_list(value) or is_binary(value)

  defp test(_unknown, _value, _argument), do: false

  # Defaults

  def default(value, fallback, options) do
    missing? =
      cond do
        options.hash["undefined"] -> value in [nil, :undefined]
        options.hash["empty"] -> test("empty", value, nil)
        truth = options.hash["truth"] -> not truthy(value, truth, options)
        true -> not truthy?(value)
      end

    if missing?, do: fallback, else: value
  end

  # Text

  def upper(value, _options), do: value |> text() |> String.upcase()
  def upcase(value, options), do: upper(value, options)
  def lower(value, _options), do: value |> text() |> String.downcase()
  def downcase(value, options), do: lower(value, options)

  def title(value, _options) do
    # Jinja's: a word begins after spaces, `-` and opening brackets, so "it's" is "It's".
    ~r/([-\s\(\{\[\<]+)/u
    |> Regex.split(text(value), include_captures: true)
    |> Enum.map_join(fn part ->
      {first, rest} = String.split_at(part, 1)
      String.upcase(first) <> String.downcase(rest)
    end)
  end

  def capitalize(value, _options) do
    {first, rest} = value |> text() |> String.split_at(1)
    String.upcase(first) <> rest
  end

  def capfirst(value, options), do: capitalize(value, options)
  def trim(value, _options), do: value |> text() |> String.trim()

  @doc """
  The first `length` characters, then `ending` when there were more, as Tera's `truncate`.
  """
  def truncate_after(value, length, options), do: truncate_after(value, length, "…", options)

  def truncate_after(value, length, ending, _options) do
    text = text(value)
    length = number(length)

    if is_integer(length) and String.length(text) > length,
      do: String.slice(text, 0, length) <> text(ending),
      else: text
  end

  def truncate(value, options), do: truncate(value, 50, options)

  def truncate(value, length, _options) do
    text = text(value)

    if String.length(text) > length,
      do: String.slice(text, 0, Kernel.max(length - 3, 0)) <> "...",
      else: text
  end

  def replace(value, both, _options) do
    case String.split(text(both), "|", parts: 2) do
      [from, to] -> String.replace(text(value), from, to)
      [_from] -> text(value)
    end
  end

  def replace(value, from, to, _options), do: String.replace(text(value), text(from), text(to))
  def find_replace(value, both, options), do: replace(value, both, options)
  def striptags(value, _options), do: Regex.replace(~r/<[^>]*>/, text(value), "")
  def strip_html(value, options), do: striptags(value, options)
  def urlencode(value, _options), do: URI.encode_www_form(text(value))
  def escape(value, _options), do: Braces.Handlebars.safe(Braces.Handlebars.escape(text(value)))
  def e(value, options), do: escape(value, options)
  def escape_html(value, options), do: escape(value, options)
  def safe(value, _options), do: Braces.Handlebars.safe(text(value))
  def append(value, suffix, _options), do: text(value) <> text(suffix)
  def prepend(value, prefix, _options), do: text(prefix) <> text(value)
  def concat(a, b, _options), do: text(a) <> text(b)
  def split(value, separator, _options), do: String.split(text(value), text(separator))

  # Lists

  def length(value, _options) when is_list(value), do: Kernel.length(value)
  def length(value, _options) when is_map(value) and not is_struct(value), do: map_size(value)
  def length(value, _options) when is_binary(value), do: String.length(value)
  def length(value, _options) when is_tuple(value), do: tuple_size(value)
  def length(_value, _options), do: 0
  def size(value, options), do: length(value, options)
  def count(value, options), do: length(value, options)

  def join(value, options), do: join(value, "", options)

  def join(value, separator, _options) when is_list(value),
    do: Enum.map_join(value, text(separator), &text/1)

  def join(value, _separator, _options), do: text(value)

  @doc """
  A list sorted, as Jinja's `sort`: `reverse`, `case_sensitive` (false: "a" and "B" sort as
  "a" and "b") and `attribute`, a key, a path, `"a.b"`, or keys, `"a,b"`, to sort items by.
  Given in order or by name: `{{sort xs true}}`, `{{sort xs attribute="name"}}`. A map sorts its
  keys.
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
        nil -> [[]]
        attribute -> attribute |> text() |> String.split(",") |> Enum.map(&String.split(&1, "."))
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

  def first(value, _options) when is_list(value), do: List.first(value)
  def first(value, _options) when is_binary(value), do: String.first(value)
  def first(_value, _options), do: nil
  def last(value, _options) when is_list(value), do: List.last(value)
  def last(value, _options) when is_binary(value), do: String.last(value)
  def last(_value, _options), do: nil
  def reverse(value, _options) when is_list(value), do: Enum.reverse(value)
  def reverse(value, _options), do: value |> text() |> String.reverse()

  # Jinja's text filters, with its keyword arguments in the options' hash.

  @doc "How many words: runs of letters, digits and `_`."
  def wordcount(value, _options), do: ~r/\w+/u |> Regex.scan(text(value)) |> Kernel.length()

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

  def indent(value, options) do
    hash = options.hash

    indention =
      case Map.get(hash, "width", 4) do
        width when is_binary(width) -> width
        width -> String.duplicate(" ", trunc(number(width) || 4))
      end

    # Python's splitlines() of the text and a newline: its lines, without a last empty one.
    lines = (text(value) <> "\n") |> String.split(~r/\r\n|\r|\n/) |> Enum.drop(-1)

    indented =
      if truthy?(hash["blank"]) do
        Enum.join(lines, "\n" <> indention)
      else
        [first | rest] = lines
        Enum.join([first | Enum.map(rest, &if(&1 == "", do: &1, else: indention <> &1))], "\n")
      end

    if truthy?(hash["first"]), do: indention <> indented, else: indented
  end

  @doc "The text in the middle of `width` characters, as Python's `center`."
  def center(value, options), do: center(value, 80, options)

  def center(value, width, _options) do
    text = text(value)
    width = trunc(number(width) || 80)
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

  def wordwrap(value, options) do
    width = trunc(number(Map.get(options.hash, "width", 79)) || 79)
    wrapstring = options.hash["wrapstring"] || "\n"
    break? = Map.get(options.hash, "break_long_words", true) not in [false, "false"]

    value
    |> text()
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

  @doc """
  The text with `%s`, `%d`, `%i`, `%f` and `%r` replaced by the arguments, as Python's `%`
  formats them.
  """
  def format(value, options), do: python_format(value, [], options)
  def format(value, a, options), do: python_format(value, [a], options)
  def format(value, a, b, options), do: python_format(value, [a, b], options)
  def format(value, a, b, c, options), do: python_format(value, [a, b, c], options)
  def format(value, a, b, c, d, options), do: python_format(value, [a, b, c, d], options)

  defp python_format(value, args, _options) do
    {formatted, _rest} =
      Regex.split(~r/%(?:\.(\d+))?[sdifr%]/, text(value), include_captures: true)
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
        Integer.to_string(trunc(number(arg) || 0))

      [_spec, "", "f"] ->
        :erlang.float_to_binary((number(arg) || 0) / 1, decimals: 6)

      [_spec, places, "f"] ->
        :erlang.float_to_binary((number(arg) || 0) / 1, decimals: String.to_integer(places))

      [_spec, _places, _type] ->
        text(arg)

      nil ->
        spec
    end
  end

  @doc """
  A number of bytes as text, as Jinja's `filesizeformat`: `3.0 kB`, or with `binary`, `2.9 KiB`.
  """
  def filesizeformat(value, options), do: filesizeformat(value, false, options)

  def filesizeformat(value, binary, _options) do
    bytes = (number(value) || 0) / 1
    binary? = truthy?(binary)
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

  def urlize(value, options) do
    hash = options.hash

    rel =
      if truthy?(hash["nofollow"]),
        do: "nofollow noopener",
        else: Map.get(hash, "rel", "noopener")

    rel_attr =
      if rel in [nil, false, ""], do: "", else: ~s( rel="#{Braces.Handlebars.escape(text(rel))}")

    target_attr =
      if hash["target"] in [nil, false, ""],
        do: "",
        else: ~s( target="#{Braces.Handlebars.escape(text(hash["target"]))}")

    limit = hash["trim_url_limit"] && number(hash["trim_url_limit"])

    trim = fn url ->
      if limit && String.length(url) > limit, do: String.slice(url, 0, limit) <> "...", else: url
    end

    extra = List.wrap(hash["extra_schemes"])

    escaped =
      value
      |> text()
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
    |> Braces.Handlebars.safe()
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

      Enum.any?(extra, &(middle != text(&1) and String.starts_with?(middle, text(&1)))) ->
        ~s(<a href="#{middle}"#{rel}#{target}>#{middle}</a>)

      true ->
        middle
    end
  end

  @doc """
  A map as HTML attributes, as Jinja's `xmlattr`: ` key="value"` for each key whose value
  isn't missing or `nil`, escaped.
  """
  def xmlattr(value, options), do: xmlattr(value, true, options)

  def xmlattr(value, autospace, _options) do
    attributes =
      value
      |> pairs()
      |> Enum.reject(fn {_key, value} -> value in [nil, :undefined] end)
      |> tap(
        &Enum.each(&1, fn {key, _value} ->
          if text(key) =~ ~r/[\s\/>=]/u,
            do: raise(ArgumentError, "#{inspect(text(key))} isn't an attribute's name")
        end)
      )
      |> Enum.map_join(" ", fn {key, value} ->
        ~s(#{Braces.Handlebars.escape(text(key))}="#{Braces.Handlebars.escape(text(value))}")
      end)

    attributes =
      if truthy?(autospace) and attributes != "", do: " " <> attributes, else: attributes

    Braces.Handlebars.safe(attributes)
  end

  @doc "The text without spaces, or the characters of `chars`, at its ends."
  def trim(value, chars, _options) when chars in [nil, :undefined],
    do: value |> text() |> String.trim()

  def trim(value, chars, _options) do
    set = chars |> text() |> String.graphemes() |> Enum.map_join(&Regex.escape/1)

    if set == "",
      do: text(value),
      else: Regex.replace(~r/\A[#{set}]+|[#{set}]+\z/u, text(value), "")
  end

  # Jinja's list filters. Their keyword arguments come in the options' hash; `attribute` is a
  # key, a path, "a.b", or an index of each item.

  @doc "The value as text."
  def string(value, _options), do: text(value)

  @doc "A list of the value's items: a map's keys, or a string's characters."
  def list(value, _options), do: items(value)

  @doc """
  The items without repeats, the first of each kept, as Jinja's `unique`: `case_sensitive`,
  `attribute`.
  """
  def unique(value, options) do
    key = sort_key(options.hash)
    value |> items() |> Enum.uniq_by(&key.(&1))
  end

  @doc "The sum of the items, or of their `attribute`, from `start`."
  def sum(value, options), do: sum(value, options.hash["attribute"], options)

  def sum(value, attribute, options) do
    value
    |> items()
    |> Enum.map(&attribute(&1, attribute))
    |> Enum.reduce(options.hash["start"] || 0, fn item, total ->
      case {number(total), number(item)} do
        {a, b} when is_number(a) and is_number(b) -> a + b
        _not_numbers -> total
      end
    end)
  end

  @doc "The smallest item, as Jinja's `min`: `case_sensitive`, `attribute`."
  def min(value, options), do: extreme(value, options, &Enum.min_by/2)

  @doc "The largest item, as Jinja's `max`: `case_sensitive`, `attribute`."
  def max(value, options), do: extreme(value, options, &Enum.max_by/2)

  defp extreme(value, options, by) do
    key = sort_key(options.hash)

    case items(value) do
      [] -> nil
      items -> by.(items, &key.(&1))
    end
  end

  @doc "The items in lists of `count`, the last filled with `fill` when it's given."
  def batch(value, count, options), do: batch(value, count, nil, options)

  def batch(value, count, fill, options) do
    fill = fill || options.hash["fill_with"]
    count = Kernel.max(trunc(number(count) || 1), 1)

    value
    |> items()
    |> Enum.chunk_every(count)
    |> Enum.map(fn chunk ->
      if fill == nil, do: chunk, else: chunk ++ List.duplicate(fill, count - Kernel.length(chunk))
    end)
  end

  @doc "The items in `count` lists, as Jinja's `slice`, the shorter filled with `fill`."
  def slice(value, count, options), do: slice(value, count, nil, options)

  def slice(value, count, fill, options) do
    fill = fill || options.hash["fill_with"]
    items = items(value)
    count = Kernel.max(trunc(number(count) || 1), 1)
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

  @doc """
  Each item through a filter, `map("upper")`, or its `attribute`, `map(attribute="name")`,
  with `default` for an item without it.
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
    function = filter_function(filter, Kernel.length(args) + 2)
    options = %{options | hash: %{}}
    value |> items() |> Enum.map(&apply(__MODULE__, function, [&1 | args] ++ [options]))
  end

  defp filter_function(name, arity) do
    function = String.to_existing_atom(text(name))

    if function_exported?(__MODULE__, function, arity),
      do: function,
      else: raise(ArgumentError, "#{text(name)} isn't a filter")
  rescue
    ArgumentError -> raise ArgumentError, "#{text(name)} isn't a filter"
  end

  @doc ~S|The items a test is true for, `select("odd")`, or that are true.|
  def select(value, _options), do: selected(value, nil, nil, [], true)
  def select(value, test, _options), do: selected(value, nil, test, [], true)
  def select(value, test, a, _options), do: selected(value, nil, test, [a], true)

  @doc ~S|The items a test is false for, `reject("odd")`, or that are false.|
  def reject(value, _options), do: selected(value, nil, nil, [], false)
  def reject(value, test, _options), do: selected(value, nil, test, [], false)
  def reject(value, test, a, _options), do: selected(value, nil, test, [a], false)

  @doc "The items whose `attribute` a test is true for, or is true."
  def selectattr(value, attribute, _options), do: selected(value, attribute, nil, [], true)

  def selectattr(value, attribute, test, _options),
    do: selected(value, attribute, test, [], true)

  def selectattr(value, attribute, test, a, _options),
    do: selected(value, attribute, test, [a], true)

  @doc "The items whose `attribute` a test is false for, or is false."
  def rejectattr(value, attribute, _options), do: selected(value, attribute, nil, [], false)

  def rejectattr(value, attribute, test, _options),
    do: selected(value, attribute, test, [], false)

  def rejectattr(value, attribute, test, a, _options),
    do: selected(value, attribute, test, [a], false)

  defp selected(value, attribute, test, args, keep) do
    Enum.filter(items(value), fn item ->
      item = attribute(item, attribute)
      passes = if test == nil, do: python_truthy?(item), else: __test__(text(test), item, args)
      passes == keep
    end)
  end

  @doc false
  # A test by any of Jinja's names, its comparisons included.
  def __test__(name, value, [other]) when name in ~w(== eq equalto),
    do: compare(value, other) == :eq

  def __test__(name, value, [other]) when name in ~w(!= ne), do: compare(value, other) != :eq

  def __test__(name, value, [other]) when name in ~w(< lt lessthan),
    do: compare(value, other) == :lt

  def __test__(name, value, [other]) when name in ~w(<= le),
    do: compare(value, other) in [:lt, :eq]

  def __test__(name, value, [other]) when name in ~w(> gt greaterthan),
    do: compare(value, other) == :gt

  def __test__(name, value, [other]) when name in ~w(>= ge),
    do: compare(value, other) in [:gt, :eq]

  def __test__("in", value, [container]), do: __MODULE__.in(value, container, nil)
  def __test__(name, value, args), do: test(name, value, List.first(args))

  defp python_truthy?(value),
    do: value not in [nil, :undefined, false, "", [], %{}] and value != 0

  @doc """
  The items in groups by their `attribute`, as Jinja's `groupby`: `{grouper, items}` pairs in
  the groupers' order, read as `group.grouper` and `group.list`, or in a loop as
  `for grouper, items in …`; `default` for an item without it, and `case_sensitive`.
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

  @doc ~S|A map's `{key, value}` pairs sorted by key, or `by: "value"`, as Jinja's `dictsort`.|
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

  @doc "A map's `{key, value}` pairs, as Jinja's `items`."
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
    |> text()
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
        attribute -> attribute |> text() |> String.split(",")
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

  # Numbers

  def add(a, b, _options), do: arithmetic(a, b, &+/2)
  def plus(a, b, options), do: add(a, b, options)
  def subtract(a, b, _options), do: arithmetic(a, b, &-/2)
  def minus(a, b, options), do: subtract(a, b, options)
  def multiply(a, b, _options), do: arithmetic(a, b, &*/2)

  def divide(a, b, _options) do
    with {x, y} when y != 0 <- {number(a), number(b)},
         true <- is_number(x) and is_number(y) do
      if is_integer(x) and is_integer(y), do: Integer.floor_div(x, y), else: x / y
    else
      _not_numbers -> nil
    end
  end

  @doc "`a // b`: the quotient rounded down, as Python's."
  def floordiv(a, b, _options) do
    case {number(a), number(b)} do
      {_x, y} when y == 0 -> nil
      {x, y} when is_integer(x) and is_integer(y) -> Integer.floor_div(x, y)
      {x, y} when is_number(x) and is_number(y) -> Float.floor(x / y)
      _not_numbers -> nil
    end
  end

  @doc "`a ** b`: `a` to the power `b`."
  def power(a, b, _options) do
    case {number(a), number(b)} do
      {x, y} when is_integer(x) and is_integer(y) and y >= 0 -> Integer.pow(x, y)
      {x, y} when is_number(x) and is_number(y) -> :math.pow(x, y)
      _not_numbers -> nil
    end
  end

  def modulo(a, b, _options) do
    case {number(a), number(b)} do
      {x, y} when is_integer(x) and is_integer(y) and y != 0 -> Integer.mod(x, y)
      _not_integers -> nil
    end
  end

  def round(value, options), do: round(value, 0, options)

  def round(value, precision, _options) do
    case number(value) do
      x when is_integer(x) -> x
      x when is_float(x) and precision == 0 -> Kernel.round(x)
      x when is_float(x) -> Float.round(x, precision)
      _not_number -> nil
    end
  end

  def abs(value, _options), do: if(is_number(number(value)), do: Kernel.abs(number(value)))

  def int(value, options), do: int(value, Map.get(options.hash, "default", 0), options)

  def int(value, default, options),
    do: int(value, default, Map.get(options.hash, "base", 10), options)

  # Jinja's int: a number, a string of one in `base`, or one with a 0x, 0o or 0b prefix in
  # base 16, 8 and 2, or `default`.
  def int(value, default, base, _options) when is_binary(value) do
    text = value |> String.trim() |> String.replace("_", "")
    base = trunc(number(base) || 10)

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
    case number(value) do
      x when is_number(x) -> trunc(x)
      _not_number -> default
    end
  end

  def float(value, options), do: float(value, Map.get(options.hash, "default", 0.0), options)

  def float(value, default, _options) do
    case number(value) do
      x when is_number(x) -> x / 1
      _not_number -> default
    end
  end

  def floatformat(value, options), do: floatformat(value, -1, options)

  def floatformat(value, places, _options) do
    case {number(value), number(places)} do
      {x, n} when is_number(x) and is_integer(n) ->
        rounded = Float.round(x / 1, Kernel.abs(n))

        if n < 0 and rounded == Float.round(rounded),
          do: Integer.to_string(trunc(rounded)),
          else: :erlang.float_to_binary(rounded, decimals: Kernel.abs(n))

      _not_number ->
        ""
    end
  end

  # Numbers in words, as Mailchimp's (DIGITORDINAL), (TEXT) and (TEXTORDINAL) write them.

  @ones ~w(zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen
           fifteen sixteen seventeen eighteen nineteen)
  @tens ~w(_ _ twenty thirty forty fifty sixty seventy eighty ninety)
  @ordinal_words %{
    "one" => "first",
    "two" => "second",
    "three" => "third",
    "five" => "fifth",
    "eight" => "eighth",
    "nine" => "ninth",
    "twelve" => "twelfth"
  }

  def ordinal(value, _options) do
    case number(value) do
      n when is_integer(n) -> Integer.to_string(n) <> ordinal_suffix(Kernel.abs(n))
      _not_integer -> text(value)
    end
  end

  def number_words(value, _options) do
    case number(value) do
      n when is_integer(n) and n >= 0 and n < 100 -> words(n)
      _other -> text(value)
    end
  end

  def ordinal_words(value, _options) do
    case number(value) do
      n when is_integer(n) and n >= 0 and n < 100 ->
        {head, last} = n |> words() |> String.split("-") |> Enum.split(-1)
        Enum.join(head ++ [ordinal_word(hd(last))], "-")

      _other ->
        text(value)
    end
  end

  defp words(n) when n < 20, do: Enum.at(@ones, n)
  defp words(n) when rem(n, 10) == 0, do: Enum.at(@tens, div(n, 10))
  defp words(n), do: Enum.at(@tens, div(n, 10)) <> "-" <> Enum.at(@ones, rem(n, 10))

  defp ordinal_word(word) do
    cond do
      Map.has_key?(@ordinal_words, word) -> @ordinal_words[word]
      String.ends_with?(word, "y") -> String.replace_suffix(word, "y", "ieth")
      true -> word <> "th"
    end
  end

  defp ordinal_suffix(n) when rem(n, 100) in [11, 12, 13], do: "th"
  defp ordinal_suffix(n), do: ordinal(rem(n, 10))

  # Dates

  def now(_options), do: DateTime.utc_now()

  def format_date_string(value, _options), do: datetime(value) || value

  def date(value, format, _options) do
    case datetime(value) do
      nil -> ""
      datetime -> format_date(datetime, text(format))
    end
  end

  @doc """
  Formats a date with `strftime`'s format, `%Y-%m-%d`, as Tera's, Liquid's and Python's dates do.
  """
  def strftime(value, format, _options) do
    case datetime(value) do
      nil -> ""
      datetime -> Calendar.strftime(datetime, text(format))
    end
  end

  defp datetime(%DateTime{} = datetime), do: datetime
  defp datetime(%NaiveDateTime{} = naive), do: DateTime.from_naive!(naive, "Etc/UTC")
  defp datetime(%Date{} = date), do: DateTime.new!(date, ~T[00:00:00])
  defp datetime(seconds) when is_integer(seconds), do: DateTime.from_unix!(seconds)

  defp datetime(text) when is_binary(text) do
    with {:error, _reason} <- DateTime.from_iso8601(text) |> datetime_result(),
         {:error, _reason} <- NaiveDateTime.from_iso8601(text),
         {:error, _reason} <- Date.from_iso8601(text) do
      nil
    else
      {:ok, value} -> datetime(value)
    end
  end

  defp datetime(_value), do: nil

  defp datetime_result({:ok, datetime, _offset}), do: {:ok, datetime}
  defp datetime_result(error), do: error

  @days ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  @months ~w(January February March April May June July August September October November December)

  defp format_date(datetime, format) do
    format
    |> String.graphemes()
    |> format_date(datetime, [])
  end

  defp format_date([], _datetime, acc), do: acc |> Enum.reverse() |> IO.iodata_to_binary()
  defp format_date(["\\", char | rest], dt, acc), do: format_date(rest, dt, [char | acc])
  defp format_date([char | rest], dt, acc), do: format_date(rest, dt, [date_part(char, dt) | acc])

  defp date_part("d", dt), do: pad(dt.day)
  defp date_part("j", dt), do: Integer.to_string(dt.day)
  defp date_part("D", dt), do: dt |> Date.day_of_week() |> day() |> String.slice(0, 3)
  defp date_part("l", dt), do: dt |> Date.day_of_week() |> day()
  defp date_part("N", dt), do: dt |> Date.day_of_week() |> Integer.to_string()
  defp date_part("w", dt), do: dt |> Date.day_of_week() |> rem(7) |> Integer.to_string()
  defp date_part("S", dt), do: ordinal(dt.day)
  defp date_part("z", dt), do: Integer.to_string(Date.day_of_year(dt) - 1)
  defp date_part("F", dt), do: month(dt.month)
  defp date_part("M", dt), do: dt.month |> month() |> String.slice(0, 3)
  defp date_part("m", dt), do: pad(dt.month)
  defp date_part("n", dt), do: Integer.to_string(dt.month)
  defp date_part("t", dt), do: dt |> Date.days_in_month() |> Integer.to_string()
  defp date_part("L", dt), do: if(Date.leap_year?(dt), do: "1", else: "0")
  defp date_part("Y", dt), do: Integer.to_string(dt.year)
  defp date_part("y", dt), do: dt.year |> rem(100) |> pad()
  defp date_part("a", dt), do: if(dt.hour < 12, do: "am", else: "pm")
  defp date_part("A", dt), do: if(dt.hour < 12, do: "AM", else: "PM")
  defp date_part("g", dt), do: dt |> hour12() |> Integer.to_string()
  defp date_part("G", dt), do: Integer.to_string(dt.hour)
  defp date_part("h", dt), do: dt |> hour12() |> pad()
  defp date_part("H", dt), do: pad(dt.hour)
  defp date_part("i", dt), do: pad(dt.minute)
  defp date_part("s", dt), do: pad(dt.second)
  defp date_part("e", dt), do: dt.time_zone
  defp date_part("T", dt), do: dt.zone_abbr
  defp date_part("O", dt), do: offset(dt, "")
  defp date_part("P", dt), do: offset(dt, ":")
  defp date_part("U", dt), do: dt |> DateTime.to_unix() |> Integer.to_string()
  defp date_part("c", dt), do: DateTime.to_iso8601(%{dt | microsecond: {0, 0}})
  defp date_part(char, _dt), do: char

  defp day(number), do: Enum.at(@days, number - 1)
  defp month(number), do: Enum.at(@months, number - 1)
  defp hour12(dt), do: if(rem(dt.hour, 12) == 0, do: 12, else: rem(dt.hour, 12))
  defp pad(number), do: number |> Integer.to_string() |> String.pad_leading(2, "0")

  defp ordinal(day) when day in [11, 12, 13], do: "th"
  defp ordinal(0), do: "th"
  defp ordinal(day) when rem(day, 10) == 1, do: "st"
  defp ordinal(day) when rem(day, 10) == 2, do: "nd"
  defp ordinal(day) when rem(day, 10) == 3, do: "rd"
  defp ordinal(_day), do: "th"

  defp offset(dt, separator) do
    total = dt.utc_offset + dt.std_offset
    sign = if total < 0, do: "-", else: "+"
    total = Kernel.abs(total)
    sign <> pad(div(total, 3600)) <> separator <> pad(div(rem(total, 3600), 60))
  end

  # Values

  @doc false
  def truthy?(value), do: value not in [nil, :undefined, false, "", 0, +0.0, -0.0, [], %{}]

  @truths ~w(handlebars python javascript php liquid mustache)

  @doc """
  Whether a value is true by a language's rules, `"python"` when not given: see
  `t:Braces.IR.truth/0`.
  """
  def truthy(value, _options), do: truthy?(value)

  def truthy(value, truth, _options) when truth in @truths,
    do: Braces.IR.truthy?(value, String.to_existing_atom(truth))

  defp compare(a, b) when a in [nil, :undefined] or b in [nil, :undefined],
    do: if(a in [nil, :undefined] and b in [nil, :undefined], do: :eq, else: :none)

  defp compare(a, b) do
    case {number(a), number(b)} do
      {x, y} when is_number(x) and is_number(y) ->
        cond do
          x == y -> :eq
          x > y -> :gt
          true -> :lt
        end

      _not_numbers ->
        case {text(a), text(b)} do
          {same, same} -> :eq
          {x, y} when x > y -> :gt
          _less -> :lt
        end
    end
  end

  defp number(value) when is_number(value), do: value
  defp number(true), do: 1
  defp number(false), do: 0

  defp number(value) when is_binary(value) do
    trimmed = String.trim(value)

    case Integer.parse(trimmed) do
      {integer, ""} ->
        integer

      _not_integer ->
        case Float.parse(trimmed) do
          {float, ""} -> float
          _not_float -> nil
        end
    end
  end

  defp number(_value), do: nil

  defp arithmetic(a, b, operation) do
    case {number(a), number(b)} do
      {x, y} when is_number(x) and is_number(y) -> operation.(x, y)
      _not_numbers -> nil
    end
  end

  defp text(nil), do: ""
  defp text(:undefined), do: ""
  defp text(value) when is_binary(value), do: value
  defp text(%Braces.Handlebars.SafeString{} = safe), do: to_string(safe)
  defp text(value) when is_float(value), do: Braces.Handlebars.Renderer.js_string(value)
  defp text(value) when is_integer(value) or is_atom(value), do: to_string(value)
  defp text(value) when is_list(value), do: Enum.map_join(value, ",", &text/1)
  defp text(value), do: inspect(value)
end
