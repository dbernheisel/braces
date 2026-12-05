defmodule Braces.Mustache.Template do
  @moduledoc """
  A parsed Mustache template, from `Braces.Mustache.compile/1`: its `source`, and the parsed
  `tree` that `Braces.Mustache.render/3` renders.
  """

  @enforce_keys [:source, :tree]
  defstruct [:source, :tree]

  @type t :: %__MODULE__{source: String.t(), tree: list()}
end
