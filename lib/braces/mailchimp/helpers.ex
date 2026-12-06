defmodule Braces.Mailchimp.Helpers do
  @moduledoc """
  Mailchimp helpers for ordinal and spelled-out numbers.
  """

  use Braces.Handlebars.Helpers

  import Braces.Helpers, only: [__text__: 1, __number__: 1, __ordinal__: 1]

  # Numbers in words, as Mailchimp's (DIGITORDINAL), (TEXT) and (TEXTORDINAL) write them.

  @ones ~w(zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen
           fifteen sixteen seventeen eighteen nineteen)
  @tens ~w(_ _ twenty thirty forty fifty sixty seventy eighty ninety)
  @ordinal_words %{
    "one" => "first",
    "two" => "second",
    "three" => "third",
    "five" => "fifth",
    "eight" => "eighth",
    "nine" => "ninth",
    "twelve" => "twelfth"
  }

  def ordinal(value, _options) do
    case __number__(value) do
      n when is_integer(n) -> Integer.to_string(n) <> ordinal_suffix(Kernel.abs(n))
      _not_integer -> __text__(value)
    end
  end

  def number_words(value, _options) do
    case __number__(value) do
      n when is_integer(n) and n >= 0 and n < 100 -> words(n)
      _other -> __text__(value)
    end
  end

  def ordinal_words(value, _options) do
    case __number__(value) do
      n when is_integer(n) and n >= 0 and n < 100 ->
        {head, last} = n |> words() |> String.split("-") |> Enum.split(-1)
        Enum.join(head ++ [ordinal_word(hd(last))], "-")

      _other ->
        __text__(value)
    end
  end

  defp words(n) when n < 20, do: Enum.at(@ones, n)
  defp words(n) when rem(n, 10) == 0, do: Enum.at(@tens, div(n, 10))
  defp words(n), do: Enum.at(@tens, div(n, 10)) <> "-" <> Enum.at(@ones, rem(n, 10))

  defp ordinal_word(word) do
    cond do
      Map.has_key?(@ordinal_words, word) -> @ordinal_words[word]
      String.ends_with?(word, "y") -> String.replace_suffix(word, "y", "ieth")
      true -> word <> "th"
    end
  end

  defp ordinal_suffix(n) when rem(n, 100) in [11, 12, 13], do: "th"
  defp ordinal_suffix(n), do: __ordinal__(rem(n, 10))
end
