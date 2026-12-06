defmodule Braces.Django.Helpers do
  @moduledoc """
  Filters and helpers used by `Braces.Django` templates.
  """

  use Braces.Handlebars.Helpers

  import Braces.Helpers, only: [__number__: 1, __datetime__: 1]

  @doc ~S"""
  Format a number with fixed decimal places.

  ### Django `floatformat`

      iex> template = "{{ value | floatformat: 2 }}"
      iex> data = %{"value" => 2.5}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "2.50"}
  """
  def floatformat(value, options), do: floatformat(value, -1, options)

  def floatformat(value, places, _options) do
    case {__number__(value), __number__(places)} do
      {x, n} when is_number(x) and is_integer(n) ->
        rounded = Float.round(x / 1, Kernel.abs(n))

        if n < 0 and rounded == Float.round(rounded),
          do: Integer.to_string(trunc(rounded)),
          else: :erlang.float_to_binary(rounded, decimals: Kernel.abs(n))

      _not_number ->
        ""
    end
  end

  @doc ~S"""
  Read a date value for use with other date filters.

  ### Django `format_date_string`

      iex> template = "{{ value | format_date_string|date:\"Y-m-d\" }}"
      iex> data = %{"value" => "2026-12-05"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "2026-12-05"}
  """
  def format_date_string(value, _options), do: __datetime__(value) || value
end
