defmodule Braces.Parser.Syntax do
  @moduledoc false

  alias Braces.Parser.Combinators

  def next(source, position, parser) do
    remaining = binary_part(source, position, byte_size(source) - position)

    case apply(Combinators, parser, [remaining, [byte_offset: position]]) do
      {:ok, [{[delimiter], finish}], _rest, _context, _line, _offset} ->
        size = byte_size(delimiter)
        {finish - size, size}

      {:error, _reason, _rest, _context, _line, _offset} ->
        :nomatch
    end
  end

  def delimiter(source, position, delimiter) do
    remaining = binary_part(source, position, byte_size(source) - position)

    {:ok, [], rest, _context, _line, offset} =
      Combinators.mustache_dynamic_delimiter(remaining,
        context: %{delimiter: delimiter},
        byte_offset: position
      )

    if rest == "", do: :nomatch, else: {offset, byte_size(delimiter)}
  end

  def block(source, position, parser, expected \\ nil) do
    remaining = binary_part(source, position, byte_size(source) - position)

    case apply(Combinators, parser, [remaining, [byte_offset: position]]) do
      {:ok, [{[], body_start}, {:left, left}, name, {:right, right}, {[], finish}], _, _, _, _} ->
        if expected == nil or name == expected,
          do: {body_start - 2, finish, left == ["-"], right == ["-"], name},
          else: block(source, finish, parser, expected)

      {:ok, [{[], body_start}, {:left, left}, name, {[], finish}], _, _, _, _} ->
        right = binary_part(source, finish - 3, 3) == "-%}"
        {body_start - 2, finish, left == ["-"], right, name}

      {:error, _, _, _, _, _} ->
        :nomatch
    end
  end

  def tags(source, parser), do: tags(source, parser, 0, [])

  defp tags(source, parser, position, acc) do
    case apply(Combinators, parser, [source, [byte_offset: position]]) do
      {:ok, [{[opener], body_start}, inner, {[], finish}], rest, _context, _line, finish} ->
        start = body_start - byte_size(opener)
        tags(rest, parser, finish, [{start, finish, opener, inner} | acc])

      {:error, _reason, _rest, _context, _line, _offset} ->
        Enum.reverse(acc)
    end
  end
end
