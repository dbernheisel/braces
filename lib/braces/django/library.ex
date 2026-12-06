defmodule Braces.Django.Library do
  @moduledoc false

  def imports(names, filters, tags) do
    case Enum.split_while(names, &(&1 != "from")) do
      {[_ | _] = selected, ["from", library]} ->
        with {:ok, {new_filters, new_tags}} <- library(library),
             :ok <- check_names(selected, new_filters, new_tags) do
          {:ok,
           {Map.merge(filters, Map.take(new_filters, selected)),
            Map.merge(tags, Map.take(new_tags, selected))}}
        end

      {[_ | _] = libraries, []} ->
        Enum.reduce_while(libraries, {:ok, {filters, tags}}, fn name, {:ok, {filters, tags}} ->
          case library(name) do
            {:ok, {new_filters, new_tags}} ->
              {:cont, {:ok, {Map.merge(filters, new_filters), Map.merge(tags, new_tags)}}}

            {:error, _} = error ->
              {:halt, error}
          end
        end)

      _ ->
        {:error, "load expects a library or names followed by from and a library"}
    end
  end

  defp check_names(names, filters, tags) do
    case Enum.find(names, &(not Map.has_key?(filters, &1) and not Map.has_key?(tags, &1))) do
      nil -> :ok
      name -> {:error, "The Django library doesn't register #{inspect(name)}"}
    end
  end

  defp library(name) do
    configured = Application.get_env(:braces, :django_libraries, %{})

    case Map.get(configured, name) do
      nil when name == "humanize" ->
        {:ok, {%{"intcomma" => {__MODULE__, :intcomma}}, %{}}}

      module when is_atom(module) and not is_nil(module) ->
        {:ok, {Braces.Handlebars.Renderer.helpers(module), %{}}}

      %{filters: module, tags: tags} when is_atom(module) and is_map(tags) ->
        {:ok, {Braces.Handlebars.Renderer.helpers(module), tags}}

      %{tags: tags} when is_map(tags) ->
        {:ok, {%{}, tags}}

      _ ->
        {:error, "Unknown Django library #{inspect(name)}"}
    end
  end

  def intcomma(value, _options) do
    text = Braces.Helpers.__text__(value)

    Regex.replace(~r/\A([+-]?)(\d+)/, text, fn _match, sign, digits ->
      grouped = Regex.replace(~r/\B(?=(?:\d{3})+\z)/, digits, ",")
      sign <> grouped
    end)
  end
end
