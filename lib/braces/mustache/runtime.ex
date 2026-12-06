defmodule Braces.Mustache.Runtime do
  @moduledoc false

  def truthy?(value, :mustache), do: value not in [nil, false, []]

  def lookup(context, key) do
    case fetch(context, key) do
      {:ok, value} -> value
      :error -> nil
    end
  end

  # A present null in an inner context shadows values in its parents.
  def fetch(%_{} = struct, key), do: struct |> Map.from_struct() |> fetch(key)

  def fetch(map, key) when is_map(map) do
    case Map.fetch(map, key) do
      {:ok, _value} = found -> found
      :error -> fetch_atom(map, key)
    end
  end

  def fetch(_context, _key), do: :error

  defp fetch_atom(map, key) do
    Map.fetch(map, String.to_existing_atom(key))
  rescue
    ArgumentError -> :error
  end

  def escape(text), do: Braces.Handlebars.Renderer.escape(text)

  def text(nil), do: ""
  def text(text) when is_binary(text), do: text
  def text(number) when is_number(number), do: Braces.Handlebars.Renderer.js_string(number)
  def text(list) when is_list(list), do: Enum.map_join(list, ",", &text/1)

  def text(value) do
    if String.Chars.impl_for(value), do: to_string(value), else: inspect(value)
  end
end
