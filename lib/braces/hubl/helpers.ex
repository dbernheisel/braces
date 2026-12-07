defmodule Braces.HubL.Helpers do
  @moduledoc "Filters specific to HubSpot's HubL templates."

  use Braces.Handlebars.Helpers

  @doc """
  Formats a HubL date. Accepts Unix milliseconds, ISO dates,
  and Elixir date or datetime values. The default timezone is UTC. Named
  timezones use the application's configured Elixir time zone database.

  The locale defaults to `en-US`. Without Localize, the filter supports English,
  the `short`, `medium`, `long`, and `full` styles, and explicit patterns with
  year, month, day, and weekday fields.

  If your application includes [Localize](https://hex.pm/packages/localize),
  Braces uses its CLDR date formatter for named styles and explicit patterns.
  Add the locales to your application's Localize configuration and run
  `mix localize.download_locales` to install their data. Localize uses its
  configured locale fallback when a locale's data is missing. Pass a locale
  as the third filter argument, after the format and timezone.

      # config/config.exs
      config :localize, supported_locales: [:en, :de]

      Braces.HubL.render_to_string(
        "{{ stamp | format_date('medium', 'Etc/UTC', 'de-DE') }}",
        %{"stamp" => 1709078400000}
      )
      #=> {:ok, "28.02.2024"}

      iex> Braces.HubL.render_to_string(~s<{{ stamp | format_date("yyyy.MMMM.dd") }}>,
      ...>   %{"stamp" => 1709078400000}
      ...> )
      {:ok, "2024.February.28"}
  """
  def format_date(value, options),
    do: format_date(value, "medium", options)

  def format_date(value, format, options),
    do: format_date(value, format, nil, options)

  def format_date(value, format, timezone, options),
    do: format_date(value, format, timezone, "en-US", options)

  def format_date(value, format, timezone, locale, _options) do
    with {:ok, datetime} <- datetime(value),
         {:ok, datetime} <- DateTime.shift_zone(datetime, timezone || "Etc/UTC") do
      field_format(format, locale, datetime)
    else
      {:error, reason} -> raise ArgumentError, "format_date: #{reason}"
    end
  end

  defp datetime(nil), do: {:ok, ~U[2024-09-30 00:00:00Z]}
  defp datetime(value) when is_integer(value), do: DateTime.from_unix(value, :millisecond)

  defp datetime(value) do
    case Braces.Helpers.__datetime__(value) do
      nil -> {:error, "expected a date or a Unix timestamp in milliseconds"}
      datetime -> {:ok, datetime}
    end
  end

  @date_styles %{"short" => :short, "medium" => :medium, "long" => :long, "full" => :full}

  defp field_format(format, locale, datetime) do
    if Code.ensure_loaded?(Localize.Date) and function_exported?(Localize.Date, :to_string, 2) do
      options = [format: Map.get(@date_styles, format, format), locale: locale]

      case apply(Localize.Date, :to_string, [DateTime.to_date(datetime), options]) do
        {:ok, formatted} -> formatted
        {:error, reason} -> raise ArgumentError, "format_date: #{Exception.message(reason)}"
      end
    else
      english_date(format, locale, datetime)
    end
  end

  defp english_date(format, locale, datetime) when locale in ["en", "en-US"] do
    pattern =
      case format do
        "short" -> "M/d/yy"
        "medium" -> "MMM d, yyyy"
        "long" -> "MMMM d, yyyy"
        "full" -> "EEEE, MMMM d, yyyy"
        pattern -> pattern
      end

    ~r/''|'(?:[^']|'')*'|[A-Za-z]+|[^A-Za-z']+/u
    |> Regex.scan(pattern)
    |> Enum.map_join(fn [part] -> date_field(part, datetime) end)
  end

  defp english_date(_format, locale, _datetime),
    do: raise(ArgumentError, "format_date: locale #{inspect(locale)} requires Localize")

  defp date_field("yyyy", datetime), do: Calendar.strftime(datetime, "%Y")
  defp date_field("yy", datetime), do: Calendar.strftime(datetime, "%y")
  defp date_field("MMMM", datetime), do: Calendar.strftime(datetime, "%B")
  defp date_field("MMM", datetime), do: Calendar.strftime(datetime, "%b")
  defp date_field("MM", datetime), do: Calendar.strftime(datetime, "%m")
  defp date_field("M", datetime), do: Integer.to_string(datetime.month)
  defp date_field("dd", datetime), do: Calendar.strftime(datetime, "%d")
  defp date_field("d", datetime), do: Integer.to_string(datetime.day)
  defp date_field("EEEE", datetime), do: Calendar.strftime(datetime, "%A")
  defp date_field("EEE", datetime), do: Calendar.strftime(datetime, "%a")
  defp date_field("''", _datetime), do: "'"

  defp date_field("'" <> quoted, _datetime),
    do: quoted |> String.replace_suffix("'", "") |> String.replace("''", "'")

  defp date_field(<<char, _::binary>> = part, _datetime)
       when char in ?a..?z or char in ?A..?Z,
       do: raise(ArgumentError, "format_date: unsupported date field #{inspect(part)}")

  defp date_field(part, _datetime), do: part
end
