defmodule Braces.SendGrid do
  @moduledoc """
  The helpers of SendGrid's dynamic templates, which are Handlebars: render a SendGrid
  template as SendGrid sends it.

      template =
        Braces.Handlebars.compile!(~S|{{#greaterThan (length cart) 0}}{{insert name "default=Customer"}}, | <>
          ~S|you left {{length cart}} items, {{formatDate saved_at "MMMM DD, YYYY h:mm A" "-0800"}}.| <>
          ~S|{{/greaterThan}}|)

      Braces.Handlebars.render!(template, data, helpers: Braces.SendGrid)

  - `{{#equals a b}}` and `{{#notEquals a b}}`: `3` equals `"3"`, as SendGrid compares them.
  - `{{#greaterThan a b}}` and `{{#lessThan a b}}`.
  - `{{#and a b}}` and `{{#or a b}}`, with two or more values. A value is false when it's
    missing, `false`, `""` or `0`.
  - `{{length value}}`: a string's length, as JavaScript counts it, or a list's; `0` for
    anything else.
  - `{{insert value "default=Customer"}}`: the value, or the default when it's missing or `""`.
  - `{{formatDate date "MMMM DD, YYYY"}}`, with an optional UTC offset such as `"-0800"`: a
    `DateTime`, an ISO 8601 string, or milliseconds since 1970, as JavaScript's `Date` reads
    them. Tokens: `YYYY`, `YY`, `MMMM`, `MMM`, `MM`, `M`, `DD`, `D`, `dddd`, `ddd`, `HH`, `H`,
    `hh`, `h`, `mm`, `m`, `ss`, `s`, `A`, `a`, `ZZ` and `Z`.

  The block helpers render `{{else}}` when their condition is false. `#if`, `#unless`,
  `#each`, `#with`, `@root` and the rest of Handlebars work as in Handlebars.js.
  """

  use Braces.Handlebars.Helpers

  import Kernel, except: [length: 1]

  def equals(a, b, options), do: block(loose_equal?(a, b), options)
  def notEquals(a, b, options), do: block(not loose_equal?(a, b), options)
  def greaterThan(a, b, options), do: block(order(a, b) == :gt, options)
  def lessThan(a, b, options), do: block(order(a, b) == :lt, options)

  def unquote(:and)(a, b, options), do: block(truthy?(a) and truthy?(b), options)
  def unquote(:and)(a, b, c, options), do: block(Enum.all?([a, b, c], &truthy?/1), options)
  def unquote(:and)(a, b, c, d, options), do: block(Enum.all?([a, b, c, d], &truthy?/1), options)
  def unquote(:or)(a, b, options), do: block(truthy?(a) or truthy?(b), options)
  def unquote(:or)(a, b, c, options), do: block(Enum.any?([a, b, c], &truthy?/1), options)
  def unquote(:or)(a, b, c, d, options), do: block(Enum.any?([a, b, c, d], &truthy?/1), options)

  def length(value, _options) when is_binary(value),
    do: value |> :unicode.characters_to_binary(:utf8, :utf16) |> byte_size() |> div(2)

  def length(value, _options) when is_list(value), do: Kernel.length(value)
  def length(_value, _options), do: 0

  def insert(value, default, _options) do
    if value in [nil, :undefined, ""] do
      case default do
        "default=" <> default -> default
        default -> default
      end
    else
      value
    end
  end

  def formatDate(date, format, options), do: formatDate(date, format, nil, options)

  def formatDate(date, format, offset, _options) do
    with %DateTime{} = utc <- datetime(date),
         {:ok, seconds} <- offset(offset) do
      local = DateTime.add(utc, seconds)
      format_tokens(format, local, seconds)
    else
      _invalid -> ""
    end
  end

  defp block(true, options), do: if(options.fn, do: options.fn.(options.this), else: true)

  defp block(false, options),
    do: if(options.inverse, do: options.inverse.(options.this), else: false)

  defp truthy?(value), do: value not in [nil, :undefined, false, "", 0, +0.0, -0.0]

  defp loose_equal?(a, b) do
    case {number(a), number(b)} do
      {x, y} when is_number(x) and is_number(y) -> x == y
      _not_numbers -> a == b or (scalar?(a) and scalar?(b) and to_string(a) == to_string(b))
    end
  end

  defp order(a, b) do
    case {number(a), number(b)} do
      {x, y} when is_number(x) and is_number(y) ->
        cond do
          x > y -> :gt
          x < y -> :lt
          true -> :eq
        end

      _not_numbers when is_binary(a) and is_binary(b) ->
        cond do
          a > b -> :gt
          a < b -> :lt
          true -> :eq
        end

      _other ->
        :none
    end
  end

  defp scalar?(value), do: is_binary(value) or is_number(value) or is_boolean(value)

  defp number(value) when is_number(value), do: value

  defp number(value) when is_binary(value) do
    case Float.parse(String.trim(value)) do
      {number, ""} -> number
      _not_number -> nil
    end
  end

  defp number(_value), do: nil

  defp datetime(%DateTime{} = datetime), do: DateTime.shift_zone!(datetime, "Etc/UTC")
  defp datetime(%NaiveDateTime{} = naive), do: DateTime.from_naive!(naive, "Etc/UTC")
  defp datetime(%Date{} = date), do: DateTime.new!(date, ~T[00:00:00])
  defp datetime(ms) when is_integer(ms), do: DateTime.from_unix!(ms, :millisecond)

  defp datetime(text) when is_binary(text) do
    case DateTime.from_iso8601(text) do
      {:ok, datetime, _offset} ->
        datetime

      _error ->
        case NaiveDateTime.from_iso8601(text) do
          {:ok, naive} ->
            datetime(naive)

          _error ->
            with {:ok, date} <- Date.from_iso8601(text), do: datetime(date), else: (_ -> nil)
        end
    end
  end

  defp datetime(_value), do: nil

  defp offset(nil), do: {:ok, 0}

  defp offset(text) when is_binary(text) do
    case Regex.run(~r/\A([+-])(\d\d):?(\d\d)\z/, String.trim(text)) do
      [_all, sign, hours, minutes] ->
        seconds = String.to_integer(hours) * 3600 + String.to_integer(minutes) * 60
        {:ok, if(sign == "-", do: -seconds, else: seconds)}

      nil ->
        :error
    end
  end

  defp offset(_other), do: :error

  @tokens ~r/YYYY|YY|MMMM|MMM|MM|M|DD|D|dddd|ddd|HH|H|hh|h|mm|m|ss|s|A|a|ZZ|Z/
  @days ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  @months ~w(January February March April May June July August September October November December)

  defp format_tokens(format, dt, offset) when is_binary(format),
    do: Regex.replace(@tokens, format, &token(&1, dt, offset))

  defp format_tokens(_format, _dt, _offset), do: ""

  defp token("YYYY", dt, _offset), do: Integer.to_string(dt.year)
  defp token("YY", dt, _offset), do: pad(rem(dt.year, 100))
  defp token("MMMM", dt, _offset), do: Enum.at(@months, dt.month - 1)
  defp token("MMM", dt, _offset), do: @months |> Enum.at(dt.month - 1) |> String.slice(0, 3)
  defp token("MM", dt, _offset), do: pad(dt.month)
  defp token("M", dt, _offset), do: Integer.to_string(dt.month)
  defp token("DD", dt, _offset), do: pad(dt.day)
  defp token("D", dt, _offset), do: Integer.to_string(dt.day)
  defp token("dddd", dt, _offset), do: Enum.at(@days, Date.day_of_week(dt) - 1)

  defp token("ddd", dt, _offset),
    do: @days |> Enum.at(Date.day_of_week(dt) - 1) |> String.slice(0, 3)

  defp token("HH", dt, _offset), do: pad(dt.hour)
  defp token("H", dt, _offset), do: Integer.to_string(dt.hour)
  defp token("hh", dt, _offset), do: pad(hour12(dt))
  defp token("h", dt, _offset), do: Integer.to_string(hour12(dt))
  defp token("mm", dt, _offset), do: pad(dt.minute)
  defp token("m", dt, _offset), do: Integer.to_string(dt.minute)
  defp token("ss", dt, _offset), do: pad(dt.second)
  defp token("s", dt, _offset), do: Integer.to_string(dt.second)
  defp token("A", dt, _offset), do: if(dt.hour < 12, do: "AM", else: "PM")
  defp token("a", dt, _offset), do: if(dt.hour < 12, do: "am", else: "pm")
  defp token("ZZ", _dt, offset), do: zone(offset, "")
  defp token("Z", _dt, offset), do: zone(offset, ":")

  defp hour12(dt), do: if(rem(dt.hour, 12) == 0, do: 12, else: rem(dt.hour, 12))
  defp pad(number), do: number |> Integer.to_string() |> String.pad_leading(2, "0")

  defp zone(offset, separator) do
    sign = if offset < 0, do: "-", else: "+"
    offset = abs(offset)
    sign <> pad(div(offset, 3600)) <> separator <> pad(div(rem(offset, 3600), 60))
  end
end
