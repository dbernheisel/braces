defmodule Braces.Handlebars.SafeString do
  @moduledoc """
  Text that `Braces.Handlebars.render/3` writes without HTML escaping, even in `{{value}}`, like
  Handlebars.js's `SafeString`. Make one with `Braces.Handlebars.safe/1`. A `{:safe, iodata}` tuple,
  as `Phoenix.HTML` makes, is written without escaping too.
  """
  @enforce_keys [:value]
  defstruct [:value]

  @type t :: %__MODULE__{value: iodata()}

  defimpl String.Chars do
    def to_string(%{value: value}), do: IO.iodata_to_binary(value)
  end
end
