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
    `iterable`, `containing`).
  - Text: `upper` (`upcase`), `lower` (`downcase`), `title`, `capitalize` (`capfirst`),
    `trim`, `truncate`, `truncate_after`, `replace` (`find_replace`), `striptags`
    (`strip_html`), `urlencode`,
    `escape` (`e`, `escape_html`), `safe`, `append`, `prepend`, `concat`, `split`.
  - Lists: `length` (`size`, `count`), `join`, `first`, `last`, `reverse`.
  - Numbers in words: `ordinal` (`3rd`), `number_words` (`three`) and `ordinal_words`
    (`third`), for numbers from 0 to 99.
  - Numbers: `add` (`plus`), `subtract` (`minus`), `multiply`, `divide`, `modulo`, `round`,
    `abs`, `int`, `float`, `floatformat`.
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

  import Kernel, except: [length: 1]

  # Comparisons

  def eq(a, b, _options), do: compare(a, b) == :eq

  @doc "A map's keys, or a list's indexes, as Twig's `keys` gives them."
  def keys(map, _options) when is_map(map) and not is_struct(map), do: Map.keys(map)
  def keys(list, _options) when is_list(list), do: Enum.to_list(0..(Kernel.length(list) - 1)//1)
  def keys(_value, _options), do: []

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
    Regex.replace(~r/\w+/u, text(value), fn word ->
      {first, rest} = String.split_at(word, 1)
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
      do: String.slice(text, 0, max(length - 3, 0)) <> "...",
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
  def length(_value, _options), do: 0
  def size(value, options), do: length(value, options)
  def count(value, options), do: length(value, options)

  def join(value, options), do: join(value, "", options)

  def join(value, separator, _options) when is_list(value),
    do: Enum.map_join(value, text(separator), &text/1)

  def join(value, _separator, _options), do: text(value)

  def first(value, _options) when is_list(value), do: List.first(value)
  def first(value, _options) when is_binary(value), do: String.first(value)
  def first(_value, _options), do: nil
  def last(value, _options) when is_list(value), do: List.last(value)
  def last(value, _options) when is_binary(value), do: String.last(value)
  def last(_value, _options), do: nil
  def reverse(value, _options) when is_list(value), do: Enum.reverse(value)
  def reverse(value, _options), do: value |> text() |> String.reverse()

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

  def int(value, _options) do
    case number(value) do
      x when is_number(x) -> trunc(x)
      _not_number -> 0
    end
  end

  def float(value, _options) do
    case number(value) do
      x when is_number(x) -> x / 1
      _not_number -> 0.0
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
