defmodule Braces.SafeString do
  @moduledoc false

  @enforce_keys [:value]
  defstruct [:value]

  @type t :: %__MODULE__{value: iodata()}

  @doc false
  def new(%__MODULE__{} = safe), do: safe
  def new({:safe, iodata}), do: new(iodata)
  def new(iodata), do: %__MODULE__{value: iodata}

  def iodata(%__MODULE__{value: iodata}), do: {:ok, iodata}
  def iodata({:safe, iodata}), do: {:ok, iodata}
  def iodata(_value), do: :error

  defimpl String.Chars do
    def to_string(%{value: value}), do: IO.iodata_to_binary(value)
  end
end

if Code.ensure_loaded?(Phoenix.HTML.Safe) do
  defimpl Phoenix.HTML.Safe, for: Braces.SafeString do
    def to_iodata(%{value: value}), do: value
  end
end
