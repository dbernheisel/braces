defmodule Braces.Jinja.MutableList do
  @moduledoc false

  @enforce_keys [:table, :key]
  defstruct [:table, :key]

  def wrap(value, nil), do: value

  def wrap(list, table) when is_list(list) do
    key = make_ref()
    true = :ets.insert(table, {key, Enum.map(list, &wrap(&1, table))})
    %__MODULE__{table: table, key: key}
  end

  def wrap(map, table) when is_map(map) and not is_struct(map),
    do: Map.new(map, fn {key, value} -> {key, wrap(value, table)} end)

  def wrap({:safe, _iodata} = safe, _table), do: safe

  def wrap(tuple, table) when is_tuple(tuple) do
    tuple |> Tuple.to_list() |> Enum.map(&wrap(&1, table)) |> List.to_tuple()
  end

  def wrap(value, _table), do: value

  def items(%__MODULE__{table: table, key: key}), do: :ets.lookup_element(table, key, 2)

  def pop(%__MODULE__{table: table, key: key} = list, index) when is_integer(index) do
    missing = make_ref()

    case List.pop_at(items(list), index, missing) do
      {^missing, _rest} ->
        {:error, "List pop index is out of range"}

      {value, rest} ->
        true = :ets.insert(table, {key, rest})
        {:ok, value}
    end
  end

  def pop(%__MODULE__{}, _index), do: {:error, "List pop index must be an integer"}
  def pop(_value, _index), do: {:error, "pop() requires a list"}

  def unwrap(%__MODULE__{} = list), do: list |> items() |> unwrap()
  def unwrap(list) when is_list(list), do: Enum.map(list, &unwrap/1)

  def unwrap(map) when is_map(map) and not is_struct(map),
    do: Map.new(map, fn {key, value} -> {key, unwrap(value)} end)

  def unwrap(tuple) when is_tuple(tuple) do
    tuple |> Tuple.to_list() |> Enum.map(&unwrap/1) |> List.to_tuple()
  end

  def unwrap(value), do: value

  def used?({:jinja_list_pop, _, _}), do: true
  def used?(list) when is_list(list), do: Enum.any?(list, &used?/1)
  def used?(tuple) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> used?()
  def used?(_other), do: false
end
