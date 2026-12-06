defmodule Braces.Twig.Helpers do
  @moduledoc """
  Filters and helpers used by `Braces.Twig` templates.
  """

  use Braces.Handlebars.Helpers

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
