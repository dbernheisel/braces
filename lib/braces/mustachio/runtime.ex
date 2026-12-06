defmodule Braces.Mustachio.Runtime do
  @moduledoc false

  alias Braces.Handlebars.{Renderer, Runtime}

  def truthy?(value, _truth), do: Braces.IR.truthy?(value, :python)
  defdelegate lookup(value, key), to: Runtime
  defdelegate items(value, bind), to: Runtime
  defdelegate call(name, args, kwargs), to: Runtime

  @entities %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&quot;", "'" => "&#39;"}
  @escaped Map.keys(@entities)

  def write(value, escape, state) do
    output = text(value)

    if escape and state.escape,
      do: output |> IO.iodata_to_binary() |> String.replace(@escaped, &Map.fetch!(@entities, &1)),
      else: output
  end

  defp text(true), do: "True"
  defp text(false), do: "False"
  defp text(value), do: Renderer.append(value)
end
