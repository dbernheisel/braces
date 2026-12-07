defmodule Braces.InterpolationTarget do
  @moduledoc false

  alias Braces.{ConversionError, IR}

  def print(%IR{body: body}, target) do
    {:ok, body |> combine_text() |> Enum.map(&statement(&1, target)) |> IO.iodata_to_binary()}
  catch
    {:unsupported, description, loc} ->
      {:error, ConversionError.exception(description: description, loc: loc)}
  end

  defp combine_text(body) do
    body
    |> Enum.reduce([], fn
      {:at, _loc, {:text, text}}, acc -> append_text(text, acc)
      {:text, text}, acc -> append_text(text, acc)
      item, acc -> [item | acc]
    end)
    |> Enum.reverse()
  end

  defp append_text(text, [{:text, previous} | rest]), do: [{:text, [text | previous]} | rest]
  defp append_text(text, rest), do: [{:text, [text]} | rest]

  defp statement({:at, loc, item}, target) do
    statement(item, target)
  catch
    {:unsupported, description, nil} -> throw({:unsupported, description, %{start: loc}})
  end

  defp statement({:text, parts}, target) do
    text = parts |> Enum.reverse() |> IO.iodata_to_binary()
    opener = if target == :mailchimp, do: "*|", else: "{{"

    if String.contains?(text, opener) or (target != :mailchimp and String.ends_with?(text, "{")),
      do: unsupported(target, "literal text containing a template delimiter"),
      else: text
  end

  defp statement({:output, {:path, base, segments}, escape}, target)
       when base in [:root, :this, :search] and is_boolean(escape) do
    if segments != [] and Enum.all?(segments, &valid_segment?(&1, target)) and
         (target != :mailchimp or length(segments) == 1) do
      output(Enum.join(segments, "."), escape, target)
    else
      unsupported(target, "this variable path")
    end
  end

  defp statement({:output, _expression, _escape}, target),
    do: unsupported(target, "this output expression")

  defp statement(item, target) when is_tuple(item),
    do: unsupported(target, "the #{elem(item, 0)} instruction")

  defp statement(item, target), do: unsupported(target, "the #{inspect(item)} instruction")

  defp valid_segment?(name, target) when is_binary(name) do
    case target do
      :mustache ->
        Regex.match?(~r/\A[A-Za-z0-9_-]+\z/, name)

      :mustachio ->
        Regex.match?(~r/\A[A-Za-z0-9_]+\z/, name)

      :mailchimp ->
        Regex.match?(~r/\A[A-Za-z0-9_]+\z/, name) and Braces.Mailchimp.__plain_field__?(name)
    end
  end

  defp valid_segment?(_name, _target), do: false

  defp output(name, escape, :mailchimp),
    do: ["*|", if(escape, do: "", else: "HTML:"), name, "|*"]

  defp output(name, escape, _target),
    do: ["{{", if(escape, do: "", else: "&"), name, "}}"]

  defp unsupported(target, description),
    do: throw({:unsupported, "#{target} can't convert #{description}", nil})
end
