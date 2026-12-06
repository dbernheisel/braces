defmodule Braces.Handlebars.Runtime do
  @moduledoc false

  alias Braces.Handlebars.Renderer

  def truthy?(value, truth), do: Braces.IR.truthy?(value, truth)
  defdelegate write(value, escape, state), to: Renderer
  defdelegate lookup(value, key), to: Renderer, as: :__property__

  def items(value, bind) do
    entries = Renderer.__entries__(value)
    if match?({:pair, _, _}, bind), do: entries, else: Enum.map(entries, &elem(&1, 1))
  end

  def call(name, _args, _kwargs), do: {:error, ~s(Missing helper: "#{name}")}
end
