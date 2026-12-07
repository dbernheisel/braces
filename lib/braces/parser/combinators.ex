# Generated from lib/braces/parser/combinators.ex.exs, do not edit.
# Generated at 2026-12-07 01:26:24Z.

defmodule Braces.Parser.Combinators do
  @moduledoc false

  @doc """
  Parses the given `binary` as jinja_header.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_header (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_header(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_header(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_header__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_header__0(rest, acc, stack, context, line, offset) do
    jinja_header__15(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_header__2(rest, acc, stack, context, line, offset) do
    jinja_header__3(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_header__3(<<x0, _::binary>> = rest, _acc, _stack, context, line, offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    {:error,
     "did not expect string \"call\", followed by string \"(\" or ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\", followed by 1 bytes, followed by ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\", followed by 1 bytes, followed by ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\"",
     rest, context, line, offset}
  end

  defp jinja_header__3(rest, acc, stack, context, line, offset) do
    jinja_header__4(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__4(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_header__5(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_header__4(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"call\", followed by string \"(\" or ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\", followed by 1 bytes, followed by ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\", followed by 1 bytes, followed by ASCII character equal to \" \" or equal to \"\\t\" or equal to \"\\r\" or equal to \"\\n\" or equal to \"\\f\" or equal to \"\\v\"",
     rest, context, line, offset}
  end

  defp jinja_header__5(<<x0, _::binary>> = rest, acc, stack, context, line, offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    jinja_header__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__5(rest, acc, stack, context, line, offset) do
    jinja_header__7(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__7(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_header__8(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_header__7(rest, acc, stack, context, line, offset) do
    jinja_header__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__8(rest, acc, stack, context, line, offset) do
    jinja_header__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_header__9(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_header__9(rest, acc, stack, context, line, offset) do
    jinja_header__10(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_header__10(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    jinja_header__12(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp jinja_header__10(rest, acc, stack, context, line, offset) do
    jinja_header__11(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__12(rest, acc, stack, context, line, offset) do
    jinja_header__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_header__13(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_header__13(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_header__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_header__14(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_header__2(rest, [], stack, context, line, offset)
  end

  defp jinja_header__15(<<"call", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_header__16(rest, ["call"] ++ acc, stack, context, comb__line, comb__offset + 4)
  end

  defp jinja_header__15(rest, acc, stack, context, line, offset) do
    jinja_header__14(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__16(<<"(", _::binary>> = rest, acc, stack, context, line, offset) do
    jinja_header__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__16(rest, acc, stack, context, line, offset) do
    jinja_header__14(rest, acc, stack, context, line, offset)
  end

  defp jinja_header__17(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_header__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_header__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_header.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_header (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_header(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_header(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_header__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_header__0(rest, acc, stack, context, line, offset) do
    liquid_header__9(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_header__2(rest, acc, stack, context, line, offset) do
    liquid_header__3(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_header__3(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    liquid_header__4(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_header__3(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"#\" or ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or equal to \"_\", followed by ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\"",
     rest, context, line, offset}
  end

  defp liquid_header__4(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_header__6(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_header__4(rest, acc, stack, context, line, offset) do
    liquid_header__5(rest, acc, stack, context, line, offset)
  end

  defp liquid_header__6(rest, acc, stack, context, line, offset) do
    liquid_header__4(rest, acc, stack, context, line, offset)
  end

  defp liquid_header__5(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_header__7(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_header__7(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_header__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_header__8(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_header__2(rest, [], stack, context, line, offset)
  end

  defp liquid_header__9(<<"#", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_header__10(rest, ["#"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_header__9(rest, acc, stack, context, line, offset) do
    liquid_header__8(rest, acc, stack, context, line, offset)
  end

  defp liquid_header__10(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_header__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_header__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_comment_tag.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_comment_tag (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_comment_tag(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_comment_tag(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_comment_tag__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_comment_tag__0(rest, acc, stack, context, line, offset) do
    liquid_comment_tag__1(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_comment_tag__1(rest, acc, stack, context, line, offset) do
    liquid_comment_tag__3(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_comment_tag__3(rest, acc, stack, context, line, offset) do
    liquid_comment_tag__4(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_comment_tag__4(rest, acc, stack, context, line, offset) do
    case liquid_comment_tag_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        liquid_comment_tag__6(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        liquid_comment_tag__5(rest, acc, stack, context, line, offset)
    end
  end

  defp liquid_comment_tag__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_comment_tag__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag__5(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_comment_tag__7(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag__7(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag__8(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_comment_tag__7(rest, acc, stack, context, line, offset) do
    liquid_comment_tag__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_comment_tag__9(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag__8(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_comment_tag__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_comment_tag__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_comment_tag__10(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_comment_tag__10(rest, acc, stack, context, line, offset) do
    case liquid_comment_tag_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        liquid_comment_tag__11(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_comment_tag__11(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_comment_tag__12(
      rest,
      [{[], comb__offset}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset
    )
  end

  defp liquid_comment_tag__11(rest, _acc, _stack, context, line, offset) do
    {:error, "expected nothing", rest, context, line, offset}
  end

  defp liquid_comment_tag__12(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_raw_end.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_raw_end (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_raw_end(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_raw_end(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_raw_end__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_raw_end__0(rest, acc, stack, context, line, offset) do
    liquid_raw_end__1(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_raw_end__1(rest, acc, stack, context, line, offset) do
    liquid_raw_end__3(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_raw_end__3(rest, acc, stack, context, line, offset) do
    liquid_raw_end__4(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_raw_end__4(rest, acc, stack, context, line, offset) do
    case liquid_raw_end_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        liquid_raw_end__6(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        liquid_raw_end__5(rest, acc, stack, context, line, offset)
    end
  end

  defp liquid_raw_end__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_raw_end__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end__5(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_raw_end__7(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end__7(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end__8(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_raw_end__7(rest, acc, stack, context, line, offset) do
    liquid_raw_end__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_raw_end__9(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end__8(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_raw_end__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_raw_end__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_raw_end__10(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_raw_end__10(rest, acc, stack, context, line, offset) do
    case liquid_raw_end_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        liquid_raw_end__11(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_raw_end__11(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_raw_end__12(
      rest,
      [{[], comb__offset}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset
    )
  end

  defp liquid_raw_end__11(rest, _acc, _stack, context, line, offset) do
    {:error, "expected nothing", rest, context, line, offset}
  end

  defp liquid_raw_end__12(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_raw_end.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_raw_end (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_raw_end(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_raw_end(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_raw_end__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_raw_end__0(rest, acc, stack, context, line, offset) do
    jinja_raw_end__1(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_raw_end__1(rest, acc, stack, context, line, offset) do
    jinja_raw_end__3(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end__3(rest, acc, stack, context, line, offset) do
    jinja_raw_end__4(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end__4(rest, acc, stack, context, line, offset) do
    case jinja_raw_end_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        jinja_raw_end__6(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        jinja_raw_end__5(rest, acc, stack, context, line, offset)
    end
  end

  defp jinja_raw_end__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_raw_end__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end__5(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_raw_end__7(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end__7(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end__8(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_raw_end__7(rest, acc, stack, context, line, offset) do
    jinja_raw_end__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_raw_end__9(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end__8(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_raw_end__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_raw_end__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_raw_end__10(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_raw_end__10(rest, acc, stack, context, line, offset) do
    case jinja_raw_end_syntax__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        jinja_raw_end__11(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_raw_end__11(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_raw_end__12(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp jinja_raw_end__11(rest, _acc, _stack, context, line, offset) do
    {:error, "expected nothing", rest, context, line, offset}
  end

  defp jinja_raw_end__12(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp liquid_comment_tag_syntax__0(
         <<"{%", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__1(
      rest,
      [{[], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_comment_tag_syntax__0(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{%\"", rest, context, line, offset}
  end

  defp liquid_comment_tag_syntax__1(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__2(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_comment_tag_syntax__2(
         <<"-", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__3(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_comment_tag_syntax__2(
         <<rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__3(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_comment_tag_syntax__3(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_comment_tag_syntax__4(
      rest,
      [left: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_comment_tag_syntax__4(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__5(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_comment_tag_syntax__5(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    liquid_comment_tag_syntax__7(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp liquid_comment_tag_syntax__5(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__6(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__7(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__5(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_comment_tag_syntax__8(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__8(
         <<"endcomment", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__9(
      rest,
      ["endcomment"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 10
    )
  end

  defp liquid_comment_tag_syntax__8(
         <<"comment", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__9(
      rest,
      ["comment"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 7
    )
  end

  defp liquid_comment_tag_syntax__8(
         <<"endraw", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__9(
      rest,
      ["endraw"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 6
    )
  end

  defp liquid_comment_tag_syntax__8(
         <<"raw", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__9(
      rest,
      ["raw"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 3
    )
  end

  defp liquid_comment_tag_syntax__8(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"endcomment\" or string \"comment\" or string \"endraw\" or string \"raw\"",
     rest, context, line, offset}
  end

  defp liquid_comment_tag_syntax__9(<<x0, _::binary>> = rest, _acc, _stack, context, line, offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    {:error,
     "did not expect ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\"",
     rest, context, line, offset}
  end

  defp liquid_comment_tag_syntax__9(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__10(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__10(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__11(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_comment_tag_syntax__11(<<"%", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__12(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__11(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__13(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__13(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__14(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_comment_tag_syntax__13(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__12(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__14(rest, acc, stack, context, line, offset) do
    liquid_comment_tag_syntax__11(rest, acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__12(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_comment_tag_syntax__15(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_comment_tag_syntax__15(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_comment_tag_syntax__16(rest, [] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_comment_tag_syntax__15(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp liquid_comment_tag_syntax__16(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp liquid_raw_end_syntax__0(
         <<"{%", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__1(
      rest,
      [{[], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_raw_end_syntax__0(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{%\"", rest, context, line, offset}
  end

  defp liquid_raw_end_syntax__1(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__2(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_raw_end_syntax__2(
         <<"-", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__3(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_raw_end_syntax__2(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_raw_end_syntax__3(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_raw_end_syntax__3(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_raw_end_syntax__4(
      rest,
      [left: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_raw_end_syntax__4(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__5(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_raw_end_syntax__5(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    liquid_raw_end_syntax__7(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp liquid_raw_end_syntax__5(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__6(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__7(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__5(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_raw_end_syntax__8(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__8(
         <<"endraw", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__9(
      rest,
      ["endraw"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 6
    )
  end

  defp liquid_raw_end_syntax__8(
         <<"enddoc", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__9(
      rest,
      ["enddoc"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 6
    )
  end

  defp liquid_raw_end_syntax__8(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"endraw\" or string \"enddoc\"", rest, context, line, offset}
  end

  defp liquid_raw_end_syntax__9(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__10(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_raw_end_syntax__10(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    liquid_raw_end_syntax__12(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp liquid_raw_end_syntax__10(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__11(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__12(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__10(rest, acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_raw_end_syntax__13(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_raw_end_syntax__13(rest, acc, stack, context, line, offset) do
    liquid_raw_end_syntax__14(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_raw_end_syntax__14(
         <<"-", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__15(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_raw_end_syntax__14(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_raw_end_syntax__15(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_raw_end_syntax__15(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_raw_end_syntax__16(
      rest,
      [right: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_raw_end_syntax__16(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_raw_end_syntax__17(rest, [] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_raw_end_syntax__16(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp liquid_raw_end_syntax__17(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp jinja_raw_end_syntax__0(
         <<"{%", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__1(
      rest,
      [{[], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp jinja_raw_end_syntax__0(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{%\"", rest, context, line, offset}
  end

  defp jinja_raw_end_syntax__1(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__2(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_raw_end_syntax__2(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__6(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end_syntax__4(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_raw_end_syntax__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__5(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_raw_end_syntax__4(rest, [], stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__6(
         <<"-", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__7(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_raw_end_syntax__6(
         <<"+", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__7(rest, ["+"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_raw_end_syntax__6(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__7(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_raw_end_syntax__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__3(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_raw_end_syntax__8(
      rest,
      [left: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end_syntax__8(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__9(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_raw_end_syntax__9(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    jinja_raw_end_syntax__11(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp jinja_raw_end_syntax__9(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__11(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__9(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__10(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_raw_end_syntax__12(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__12(
         <<"endraw", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__13(
      rest,
      ["endraw"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 6
    )
  end

  defp jinja_raw_end_syntax__12(
         <<"endverbatim", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__13(
      rest,
      ["endverbatim"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 11
    )
  end

  defp jinja_raw_end_syntax__12(
         <<"endcomment", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__13(
      rest,
      ["endcomment"] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 10
    )
  end

  defp jinja_raw_end_syntax__12(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"endraw\" or string \"endverbatim\" or string \"endcomment\"",
     rest, context, line, offset}
  end

  defp jinja_raw_end_syntax__13(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__14(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_raw_end_syntax__14(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    jinja_raw_end_syntax__16(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp jinja_raw_end_syntax__14(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__15(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__16(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__14(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__15(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_raw_end_syntax__17(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__17(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__18(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_raw_end_syntax__18(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__22(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end_syntax__20(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_raw_end_syntax__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__21(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_raw_end_syntax__20(rest, [], stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__22(
         <<"-", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__23(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_raw_end_syntax__22(
         <<"+", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__23(rest, ["+"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_raw_end_syntax__22(rest, acc, stack, context, line, offset) do
    jinja_raw_end_syntax__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__23(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_raw_end_syntax__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_raw_end_syntax__19(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_raw_end_syntax__24(
      rest,
      [right: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_raw_end_syntax__24(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_raw_end_syntax__25(rest, [] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_raw_end_syntax__24(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp jinja_raw_end_syntax__25(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mailchimp_condition.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mailchimp_condition (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mailchimp_condition(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mailchimp_condition(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mailchimp_condition__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mailchimp_condition__0(rest, acc, stack, context, line, offset) do
    mailchimp_condition__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_condition__1(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    mailchimp_condition__3(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp mailchimp_condition__1(rest, acc, stack, context, line, offset) do
    mailchimp_condition__2(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__3(rest, acc, stack, context, line, offset) do
    mailchimp_condition__1(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mailchimp_condition__4(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mailchimp_condition__4(rest, acc, stack, context, line, offset) do
    mailchimp_condition__5(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_condition__5(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_condition__6(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp mailchimp_condition__5(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\"",
     rest, context, line, offset}
  end

  defp mailchimp_condition__6(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_condition__8(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_condition__6(rest, acc, stack, context, line, offset) do
    mailchimp_condition__7(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__8(rest, acc, stack, context, line, offset) do
    mailchimp_condition__6(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__7(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mailchimp_condition__9(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mailchimp_condition__9(rest, acc, stack, context, line, offset) do
    mailchimp_condition__10(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_condition__10(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    mailchimp_condition__12(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp mailchimp_condition__10(rest, acc, stack, context, line, offset) do
    mailchimp_condition__11(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__12(rest, acc, stack, context, line, offset) do
    mailchimp_condition__10(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mailchimp_condition__13(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mailchimp_condition__13(
         <<">=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, [">="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp mailchimp_condition__13(
         <<"<=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, ["<="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp mailchimp_condition__13(
         <<"!=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, ["!="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp mailchimp_condition__13(
         <<"=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, ["="] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_condition__13(
         <<">", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, [">"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_condition__13(
         <<"<", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__14(rest, ["<"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_condition__13(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \">=\" or string \"<=\" or string \"!=\" or string \"=\" or string \">\" or string \"<\"",
     rest, context, line, offset}
  end

  defp mailchimp_condition__14(rest, acc, stack, context, line, offset) do
    mailchimp_condition__15(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_condition__15(
         <<x0, rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       )
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    mailchimp_condition__17(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp mailchimp_condition__15(rest, acc, stack, context, line, offset) do
    mailchimp_condition__16(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__17(rest, acc, stack, context, line, offset) do
    mailchimp_condition__15(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__16(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mailchimp_condition__18(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mailchimp_condition__18(rest, acc, stack, context, line, offset) do
    mailchimp_condition__19(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_condition__19(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_condition__21(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_condition__19(rest, acc, stack, context, line, offset) do
    mailchimp_condition__20(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__21(rest, acc, stack, context, line, offset) do
    mailchimp_condition__19(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_condition__20(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mailchimp_condition__22(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mailchimp_condition__22(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mailchimp_name.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mailchimp_name (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mailchimp_name(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mailchimp_name(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mailchimp_name__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mailchimp_name__0(rest, acc, stack, context, line, offset) do
    mailchimp_name__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_name__1(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_name__2(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp mailchimp_name__1(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\"",
     rest, context, line, offset}
  end

  defp mailchimp_name__2(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_name__4(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_name__2(rest, acc, stack, context, line, offset) do
    mailchimp_name__3(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__4(rest, acc, stack, context, line, offset) do
    mailchimp_name__2(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__3(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mailchimp_name__5(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mailchimp_name__5(rest, acc, stack, context, line, offset) do
    mailchimp_name__7(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mailchimp_name__7(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mailchimp_name__8(rest, [":"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_name__7(rest, acc, stack, context, line, offset) do
    mailchimp_name__6(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__8(rest, acc, stack, context, line, offset) do
    mailchimp_name__9(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_name__9(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_name__10(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp mailchimp_name__9(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mailchimp_name__6(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__10(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    mailchimp_name__12(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_name__10(rest, acc, stack, context, line, offset) do
    mailchimp_name__11(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__12(rest, acc, stack, context, line, offset) do
    mailchimp_name__10(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mailchimp_name__13(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mailchimp_name__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mailchimp_name__14(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_name__13(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mailchimp_name__7(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mailchimp_name__14(<<""::binary>>, acc, stack, context, comb__line, comb__offset) do
    mailchimp_name__15("", [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp mailchimp_name__14(rest, _acc, _stack, context, line, offset) do
    {:error, "expected end of string", rest, context, line, offset}
  end

  defp mailchimp_name__15(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustache_dynamic_delimiter.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustache_dynamic_delimiter (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustache_dynamic_delimiter(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustache_dynamic_delimiter(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustache_dynamic_delimiter__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustache_dynamic_delimiter__0(rest, acc, stack, context, line, offset) do
    case until_delimiter(rest, context, line, offset) do
      {:cont, context} -> mustache_dynamic_delimiter__2(rest, acc, stack, context, line, offset)
      {:halt, context} -> mustache_dynamic_delimiter__1(rest, acc, stack, context, line, offset)
    end
  end

  defp mustache_dynamic_delimiter__2(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustache_dynamic_delimiter__3(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_dynamic_delimiter__2(rest, acc, stack, context, line, offset) do
    mustache_dynamic_delimiter__1(rest, acc, stack, context, line, offset)
  end

  defp mustache_dynamic_delimiter__3(rest, acc, stack, context, line, offset) do
    mustache_dynamic_delimiter__0(rest, acc, stack, context, line, offset)
  end

  defp mustache_dynamic_delimiter__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustachio_prefix.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustachio_prefix (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustachio_prefix(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustachio_prefix(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustachio_prefix__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustachio_prefix__0(
         <<"#each ", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_prefix__1(rest, [:each] ++ acc, stack, context, comb__line, comb__offset + 6)
  end

  defp mustachio_prefix__0(<<"#", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_prefix__1(rest, [:section] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_prefix__0(<<"^", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_prefix__1(rest, [:inverted] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_prefix__0(<<"/", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_prefix__1(rest, [:close] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_prefix__0(<<"&", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_prefix__1(rest, [:unescaped] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_prefix__0(<<"!", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_prefix__1(rest, [:comment] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_prefix__0(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"#each \" or string \"#\" or string \"^\" or string \"/\" or string \"&\" or string \"!\"",
     rest, context, line, offset}
  end

  defp mustachio_prefix__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustache_prefix.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustache_prefix (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustache_prefix(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustache_prefix(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustache_prefix__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustache_prefix__0(<<"!", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:comment] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"#", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:section] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"^", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:inverted] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"/", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:close] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<">", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:partial] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"<", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:parent] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"$", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:block] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"&", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:unescaped] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(<<"=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_prefix__1(rest, [:delimiters] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_prefix__0(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"!\" or string \"#\" or string \"^\" or string \"/\" or string \">\" or string \"<\" or string \"$\" or string \"&\" or string \"=\"",
     rest, context, line, offset}
  end

  defp mustache_prefix__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_string.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_string (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_string(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_string(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_string__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_string__0(rest, acc, stack, context, line, offset) do
    jinja_string__18(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_string__2(rest, acc, stack, context, line, offset) do
    jinja_string__3(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_string__3(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_string__4(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__3(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"'\", followed by string \"\\\\\", followed by 1 bytes or string \"'\" or string \"\\\\\", followed by 1 bytes, followed by string \"'\" or string \"\\\"\", followed by string \"\\\\\", followed by 1 bytes or string \"\\\"\" or string \"\\\\\", followed by 1 bytes, followed by string \"\\\"\"",
     rest, context, line, offset}
  end

  defp jinja_string__4(rest, acc, stack, context, line, offset) do
    jinja_string__6(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp jinja_string__6(rest, acc, stack, context, line, offset) do
    jinja_string__12(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_string__8(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__8(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__8(rest, acc, stack, context, line, offset) do
    jinja_string__9(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__9(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_string__10(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__9(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__10(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__11(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_string__8(rest, [], stack, context, line, offset)
  end

  defp jinja_string__12(
         <<"\\", x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_string__13(rest, [x0, "\\"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_string__12(rest, acc, stack, context, line, offset) do
    jinja_string__11(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__13(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__5(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_string__14(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__7(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_string__6(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_string__14(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_string__15(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__14(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"'\", followed by string \"\\\\\", followed by 1 bytes or string \"'\" or string \"\\\\\", followed by 1 bytes, followed by string \"'\" or string \"\\\"\", followed by string \"\\\\\", followed by 1 bytes or string \"\\\"\" or string \"\\\\\", followed by 1 bytes, followed by string \"\\\"\"",
     rest, context, line, offset}
  end

  defp jinja_string__15(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_string__16(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_string__16(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__17(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_string__2(rest, [], stack, context, line, offset)
  end

  defp jinja_string__18(rest, acc, stack, context, line, offset) do
    jinja_string__19(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_string__19(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_string__20(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__19(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_string__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__20(rest, acc, stack, context, line, offset) do
    jinja_string__22(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_string__22(rest, acc, stack, context, line, offset) do
    jinja_string__28(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_string__24(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__24(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__24(rest, acc, stack, context, line, offset) do
    jinja_string__25(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__25(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_string__26(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__25(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_string__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__26(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__23(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__27(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_string__24(rest, [], stack, context, line, offset)
  end

  defp jinja_string__28(
         <<"\\", x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_string__29(rest, [x0, "\\"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_string__28(rest, acc, stack, context, line, offset) do
    jinja_string__27(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__29(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__23(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__21(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_string__30(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__23(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_string__22(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_string__30(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_string__31(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_string__30(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_string__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_string__31(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_string__32(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_string__32(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_string__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_string__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_statement_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_statement_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_statement_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_statement_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_statement_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_statement_close__0(rest, acc, stack, context, line, offset) do
    liquid_statement_close__2(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__2(rest, acc, stack, context, line, offset) do
    liquid_statement_close__16(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__4(rest, acc, stack, context, line, offset) do
    liquid_statement_close__5(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__5(rest, acc, stack, context, line, offset) do
    liquid_statement_close__11(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__8(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__9(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__8(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__9(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__8(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__6(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__9(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__10(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__8(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__11(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__12(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_statement_close__11(rest, acc, stack, context, line, offset) do
    liquid_statement_close__10(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__12(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__7(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    liquid_statement_close__1(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_statement_close__13(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__13(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__14(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__13(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__1(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__14(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__15(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__4(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__16(rest, acc, stack, context, line, offset) do
    liquid_statement_close__17(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_statement_close__17(rest, acc, stack, context, line, offset) do
    liquid_statement_close__35(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__19(rest, acc, stack, context, line, offset) do
    liquid_statement_close__20(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_statement_close__20(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__21(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__20(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_statement_close__15(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__21(rest, acc, stack, context, line, offset) do
    liquid_statement_close__23(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__23(rest, acc, stack, context, line, offset) do
    liquid_statement_close__29(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__25(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__25(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__25(rest, acc, stack, context, line, offset) do
    liquid_statement_close__26(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__26(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__27(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__26(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__27(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__28(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__25(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__29(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__30(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_statement_close__29(rest, acc, stack, context, line, offset) do
    liquid_statement_close__28(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__30(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__22(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_statement_close__31(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__24(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_statement_close__23(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_statement_close__31(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__32(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__31(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_statement_close__15(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__32(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_statement_close__33(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__33(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__34(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__19(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__35(rest, acc, stack, context, line, offset) do
    liquid_statement_close__36(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_statement_close__36(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__37(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__36(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_statement_close__34(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__37(rest, acc, stack, context, line, offset) do
    liquid_statement_close__39(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__39(rest, acc, stack, context, line, offset) do
    liquid_statement_close__45(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__41(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__41(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__41(rest, acc, stack, context, line, offset) do
    liquid_statement_close__42(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__42(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__43(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__42(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__43(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__44(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__41(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__45(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__46(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_statement_close__45(rest, acc, stack, context, line, offset) do
    liquid_statement_close__44(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__46(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__38(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_statement_close__47(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__40(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_statement_close__39(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_statement_close__47(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__48(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__47(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_statement_close__34(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__48(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_statement_close__49(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__49(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__18(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_statement_close__50(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_statement_close__50(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_statement_close__51(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_statement_close__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_statement_close__51(rest, acc, stack, context, line, offset) do
    liquid_statement_close__62(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_statement_close__53(<<"'", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_statement_close__54(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__53(<<"\"", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_statement_close__54(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__53(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"%}\" or string \"'\" or string \"\\\"\", followed by string \"%}\", followed by 1 bytes, followed by string \"%}\"",
     rest, context, line, offset}
  end

  defp liquid_statement_close__54(rest, acc, stack, context, line, offset) do
    liquid_statement_close__55(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_statement_close__55(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_statement_close__56(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__55(rest, acc, stack, context, line, offset) do
    liquid_statement_close__57(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__57(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__58(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_statement_close__57(rest, acc, stack, context, line, offset) do
    liquid_statement_close__56(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__58(rest, acc, stack, context, line, offset) do
    liquid_statement_close__55(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__56(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_statement_close__59(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_statement_close__59(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__60(
      rest,
      [{["%}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_statement_close__59(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"%}\" or string \"'\" or string \"\\\"\", followed by string \"%}\", followed by 1 bytes, followed by string \"%}\"",
     rest, context, line, offset}
  end

  defp liquid_statement_close__60(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__52(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__61(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_statement_close__53(rest, [], stack, context, line, offset)
  end

  defp liquid_statement_close__62(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_statement_close__63(
      rest,
      [{["%}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_statement_close__62(rest, acc, stack, context, line, offset) do
    liquid_statement_close__61(rest, acc, stack, context, line, offset)
  end

  defp liquid_statement_close__63(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_statement_close__52(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_statement_close__52(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_output_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_output_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_output_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_output_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_output_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_output_close__0(rest, acc, stack, context, line, offset) do
    liquid_output_close__2(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__2(rest, acc, stack, context, line, offset) do
    liquid_output_close__16(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__4(rest, acc, stack, context, line, offset) do
    liquid_output_close__5(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__5(rest, acc, stack, context, line, offset) do
    liquid_output_close__11(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__8(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__9(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__8(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__9(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__8(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__6(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__9(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__10(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__8(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__11(
         <<"}}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__12(rest, ["}}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_output_close__11(rest, acc, stack, context, line, offset) do
    liquid_output_close__10(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__12(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__7(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    liquid_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_output_close__13(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__13(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__14(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__13(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__14(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__15(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__4(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__16(rest, acc, stack, context, line, offset) do
    liquid_output_close__17(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_output_close__17(rest, acc, stack, context, line, offset) do
    liquid_output_close__35(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__19(rest, acc, stack, context, line, offset) do
    liquid_output_close__20(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_output_close__20(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__21(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__20(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_output_close__15(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__21(rest, acc, stack, context, line, offset) do
    liquid_output_close__23(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__23(rest, acc, stack, context, line, offset) do
    liquid_output_close__29(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__25(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__25(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__25(rest, acc, stack, context, line, offset) do
    liquid_output_close__26(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__26(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__27(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__26(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__22(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__27(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__28(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__25(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__29(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__30(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_output_close__29(rest, acc, stack, context, line, offset) do
    liquid_output_close__28(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__30(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__22(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_output_close__31(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__24(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_output_close__23(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_output_close__31(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__32(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__31(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_output_close__15(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__32(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_output_close__33(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__33(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__34(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__19(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__35(rest, acc, stack, context, line, offset) do
    liquid_output_close__36(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_output_close__36(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__37(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__36(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_output_close__34(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__37(rest, acc, stack, context, line, offset) do
    liquid_output_close__39(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__39(rest, acc, stack, context, line, offset) do
    liquid_output_close__45(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__41(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__41(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__41(rest, acc, stack, context, line, offset) do
    liquid_output_close__42(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__42(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__43(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__42(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_output_close__38(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__43(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__44(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__41(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__45(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__46(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_output_close__45(rest, acc, stack, context, line, offset) do
    liquid_output_close__44(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__46(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__38(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_output_close__47(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__40(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_output_close__39(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_output_close__47(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__48(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__47(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_output_close__34(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__48(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_output_close__49(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__49(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__18(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_output_close__50(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_output_close__50(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_output_close__51(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_output_close__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_output_close__51(rest, acc, stack, context, line, offset) do
    liquid_output_close__62(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_output_close__53(<<"'", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_output_close__54(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__53(<<"\"", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_output_close__54(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__53(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"}}\" or string \"'\" or string \"\\\"\", followed by string \"}}\", followed by 1 bytes, followed by string \"}}\"",
     rest, context, line, offset}
  end

  defp liquid_output_close__54(rest, acc, stack, context, line, offset) do
    liquid_output_close__55(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_output_close__55(<<"}}", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_output_close__56(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__55(rest, acc, stack, context, line, offset) do
    liquid_output_close__57(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__57(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__58(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_output_close__57(rest, acc, stack, context, line, offset) do
    liquid_output_close__56(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__58(rest, acc, stack, context, line, offset) do
    liquid_output_close__55(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__56(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_output_close__59(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_output_close__59(
         <<"}}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__60(
      rest,
      [{["}}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_output_close__59(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"}}\" or string \"'\" or string \"\\\"\", followed by string \"}}\", followed by 1 bytes, followed by string \"}}\"",
     rest, context, line, offset}
  end

  defp liquid_output_close__60(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__52(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__61(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_output_close__53(rest, [], stack, context, line, offset)
  end

  defp liquid_output_close__62(
         <<"}}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_output_close__63(
      rest,
      [{["}}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp liquid_output_close__62(rest, acc, stack, context, line, offset) do
    liquid_output_close__61(rest, acc, stack, context, line, offset)
  end

  defp liquid_output_close__63(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_output_close__52(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_output_close__52(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_statement_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_statement_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_statement_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_statement_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_statement_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_statement_close__0(rest, acc, stack, context, line, offset) do
    jinja_statement_close__2(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__2(rest, acc, stack, context, line, offset) do
    jinja_statement_close__16(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__4(rest, acc, stack, context, line, offset) do
    jinja_statement_close__5(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__5(rest, acc, stack, context, line, offset) do
    jinja_statement_close__11(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__8(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__9(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__8(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__9(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__8(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__9(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__10(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_statement_close__8(rest, [], stack, context, line, offset)
  end

  defp jinja_statement_close__11(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__12(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_statement_close__11(rest, acc, stack, context, line, offset) do
    jinja_statement_close__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__12(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__7(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__7(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    jinja_statement_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_statement_close__13(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__13(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__14(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__13(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__14(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__15(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_statement_close__4(rest, [], stack, context, line, offset)
  end

  defp jinja_statement_close__16(rest, acc, stack, context, line, offset) do
    jinja_statement_close__17(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_statement_close__17(rest, acc, stack, context, line, offset) do
    jinja_statement_close__35(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__19(rest, acc, stack, context, line, offset) do
    jinja_statement_close__20(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_statement_close__20(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__21(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__20(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_statement_close__15(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__21(rest, acc, stack, context, line, offset) do
    jinja_statement_close__23(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__23(rest, acc, stack, context, line, offset) do
    jinja_statement_close__29(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__25(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__25(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__25(rest, acc, stack, context, line, offset) do
    jinja_statement_close__26(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__26(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__27(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__26(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__22(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__27(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__28(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_statement_close__25(rest, [], stack, context, line, offset)
  end

  defp jinja_statement_close__29(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__30(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_statement_close__29(rest, acc, stack, context, line, offset) do
    jinja_statement_close__28(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__30(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__22(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_statement_close__31(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__24(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_statement_close__23(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_statement_close__31(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__32(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__31(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_statement_close__15(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__32(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_statement_close__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__33(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__34(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_statement_close__19(rest, [], stack, context, line, offset)
  end

  defp jinja_statement_close__35(rest, acc, stack, context, line, offset) do
    jinja_statement_close__36(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_statement_close__36(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__37(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__36(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_statement_close__34(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__37(rest, acc, stack, context, line, offset) do
    jinja_statement_close__39(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__39(rest, acc, stack, context, line, offset) do
    jinja_statement_close__45(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_statement_close__41(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__41(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__41(rest, acc, stack, context, line, offset) do
    jinja_statement_close__42(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__42(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__43(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__42(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_statement_close__38(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__43(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__44(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_statement_close__41(rest, [], stack, context, line, offset)
  end

  defp jinja_statement_close__45(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__46(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_statement_close__45(rest, acc, stack, context, line, offset) do
    jinja_statement_close__44(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__46(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__40(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__38(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_statement_close__47(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__40(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_statement_close__39(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_statement_close__47(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__48(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_statement_close__47(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_statement_close__34(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__48(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_statement_close__49(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__49(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__18(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__18(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_statement_close__50(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_statement_close__50(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_statement_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_statement_close__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_statement_close__51(rest, acc, stack, context, line, offset)
  end

  defp jinja_statement_close__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_statement_close__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_statement_close__51(
         <<"%}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_statement_close__52(
      rest,
      [{["%}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp jinja_statement_close__51(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp jinja_statement_close__52(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_output_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_output_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_output_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_output_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_output_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_output_close__0(rest, acc, stack, context, line, offset) do
    jinja_output_close__2(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__2(rest, acc, stack, context, line, offset) do
    jinja_output_close__11(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__4(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__4(<<"{", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__4(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__4(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__4(rest, acc, stack, context, line, offset) do
    jinja_output_close__5(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__5(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__6(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__5(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__6(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__7(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_output_close__4(rest, [], stack, context, line, offset)
  end

  defp jinja_output_close__8(rest, acc, stack, context, line, offset) do
    case jinja_map__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        jinja_output_close__9(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        jinja_output_close__7(rest, acc, stack, context, line, offset)
    end
  end

  defp jinja_output_close__9(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__10(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_output_close__8(rest, [], stack, context, line, offset)
  end

  defp jinja_output_close__11(rest, acc, stack, context, line, offset) do
    jinja_output_close__12(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_output_close__12(rest, acc, stack, context, line, offset) do
    jinja_output_close__30(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__14(rest, acc, stack, context, line, offset) do
    jinja_output_close__15(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_output_close__15(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__16(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__15(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_output_close__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__16(rest, acc, stack, context, line, offset) do
    jinja_output_close__18(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__18(rest, acc, stack, context, line, offset) do
    jinja_output_close__24(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__20(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__20(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__20(rest, acc, stack, context, line, offset) do
    jinja_output_close__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__21(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__22(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__21(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__17(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__22(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__23(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_output_close__20(rest, [], stack, context, line, offset)
  end

  defp jinja_output_close__24(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__25(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_output_close__24(rest, acc, stack, context, line, offset) do
    jinja_output_close__23(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__25(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__17(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_output_close__26(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__19(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_output_close__18(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_output_close__26(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__27(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__26(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_output_close__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__27(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_output_close__28(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__28(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__13(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__29(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_output_close__14(rest, [], stack, context, line, offset)
  end

  defp jinja_output_close__30(rest, acc, stack, context, line, offset) do
    jinja_output_close__31(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_output_close__31(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__32(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__31(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_output_close__29(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__32(rest, acc, stack, context, line, offset) do
    jinja_output_close__34(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__34(rest, acc, stack, context, line, offset) do
    jinja_output_close__40(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp jinja_output_close__36(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__36(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__36(rest, acc, stack, context, line, offset) do
    jinja_output_close__37(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__37(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__38(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__37(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_output_close__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__38(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__35(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__39(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_output_close__36(rest, [], stack, context, line, offset)
  end

  defp jinja_output_close__40(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__41(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_output_close__40(rest, acc, stack, context, line, offset) do
    jinja_output_close__39(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__41(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__35(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__33(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_output_close__42(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__35(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_output_close__34(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_output_close__42(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__43(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_output_close__42(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_output_close__29(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__43(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_output_close__44(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__44(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__13(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__13(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_output_close__45(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_output_close__45(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_output_close__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_output_close__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_output_close__46(rest, acc, stack, context, line, offset)
  end

  defp jinja_output_close__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_output_close__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_output_close__46(
         <<"}}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_output_close__47(
      rest,
      [{["}}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp jinja_output_close__46(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"}}\"", rest, context, line, offset}
  end

  defp jinja_output_close__47(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp jinja_map__0(<<"{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__1(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__0(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{\"", rest, context, line, offset}
  end

  defp jinja_map__1(rest, acc, stack, context, line, offset) do
    jinja_map__3(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp jinja_map__3(rest, acc, stack, context, line, offset) do
    jinja_map__12(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_map__5(<<"{", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__5(<<"}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__5(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__5(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__5(rest, acc, stack, context, line, offset) do
    jinja_map__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__6(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_map__7(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__6(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__7(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__4(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__8(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_map__5(rest, [], stack, context, line, offset)
  end

  defp jinja_map__9(rest, acc, stack, context, line, offset) do
    case jinja_map__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        jinja_map__10(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        jinja_map__8(rest, acc, stack, context, line, offset)
    end
  end

  defp jinja_map__10(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__4(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__11(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_map__9(rest, [], stack, context, line, offset)
  end

  defp jinja_map__12(rest, acc, stack, context, line, offset) do
    jinja_map__13(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_map__13(rest, acc, stack, context, line, offset) do
    jinja_map__31(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_map__15(rest, acc, stack, context, line, offset) do
    jinja_map__16(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_map__16(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__17(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__16(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_map__11(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__17(rest, acc, stack, context, line, offset) do
    jinja_map__19(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp jinja_map__19(rest, acc, stack, context, line, offset) do
    jinja_map__25(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_map__21(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__18(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__21(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__18(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__21(rest, acc, stack, context, line, offset) do
    jinja_map__22(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__22(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_map__23(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__22(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__18(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__23(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__20(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__24(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_map__21(rest, [], stack, context, line, offset)
  end

  defp jinja_map__25(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_map__26(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_map__25(rest, acc, stack, context, line, offset) do
    jinja_map__24(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__26(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__20(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__18(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_map__27(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__20(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_map__19(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_map__27(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__28(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__27(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_map__11(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__28(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_map__29(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__29(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__14(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__30(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_map__15(rest, [], stack, context, line, offset)
  end

  defp jinja_map__31(rest, acc, stack, context, line, offset) do
    jinja_map__32(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_map__32(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__33(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__32(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_map__30(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__33(rest, acc, stack, context, line, offset) do
    jinja_map__35(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp jinja_map__35(rest, acc, stack, context, line, offset) do
    jinja_map__41(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_map__37(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__34(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__37(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__34(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__37(rest, acc, stack, context, line, offset) do
    jinja_map__38(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__38(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_map__39(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__38(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_map__34(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__39(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__36(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__40(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_map__37(rest, [], stack, context, line, offset)
  end

  defp jinja_map__41(
         <<"\\", _x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_map__42(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_map__41(rest, acc, stack, context, line, offset) do
    jinja_map__40(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__42(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__36(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__34(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_map__43(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__36(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_map__35(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_map__43(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__44(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__43(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_map__30(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__44(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_map__45(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__45(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__14(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__14(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_map__46(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_map__46(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_map__4(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_map__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_map__47(rest, acc, stack, context, line, offset)
  end

  defp jinja_map__4(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_map__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_map__47(<<"}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_map__48(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_map__47(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"}\"", rest, context, line, offset}
  end

  defp jinja_map__48(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_token.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_token (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_token(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_token(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_token__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_token__0(rest, acc, stack, context, line, offset) do
    jinja_token__16(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_token__2(rest, acc, stack, context, line, offset) do
    jinja_token__3(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__3(<<"??", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["??"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"===", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["==="] ++ acc, stack, context, comb__line, comb__offset + 3)
  end

  defp jinja_token__3(<<"!==", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["!=="] ++ acc, stack, context, comb__line, comb__offset + 3)
  end

  defp jinja_token__3(<<"==", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["=="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"!=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["!="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"<=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["<="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<">=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [">="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"//", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["//"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"**", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["**"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"..", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [".."] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__3(<<"<", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["<"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<">", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [">"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["|"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [":"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["."] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [","] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"[", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["["] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"]", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["]"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["{"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["}"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"+", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["+"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"*", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["*"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"/", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["/"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["%"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"~", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["~"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["="] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"?", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["?"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<"(", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, ["("] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(<<")", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__4(rest, [")"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__3(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected ASCII character equal to \"0\", followed by ASCII character equal to \"x\" or equal to \"X\", followed by ASCII character in the range \"0\" to \"9\" or in the range \"a\" to \"f\" or in the range \"A\" to \"F\" or equal to \"_\", followed by ASCII character in the range \"0\" to \"9\" or in the range \"a\" to \"f\" or in the range \"A\" to \"F\" or equal to \"_\" or ASCII character equal to \"0\", followed by ASCII character equal to \"o\" or equal to \"O\", followed by ASCII character in the range \"0\" to \"7\" or equal to \"_\", followed by ASCII character in the range \"0\" to \"7\" or equal to \"_\" or ASCII character equal to \"0\", followed by ASCII character equal to \"b\" or equal to \"B\", followed by ASCII character in the range \"0\" to \"1\" or equal to \"_\", followed by ASCII character in the range \"0\" to \"1\" or equal to \"_\" or ASCII character in the range \"0\" to \"9\", followed by ASCII character in the range \"0\" to \"9\" or equal to \"_\", followed by string \".\", followed by ASCII character in the range \"0\" to \"9\", followed by ASCII character in the range \"0\" to \"9\" or equal to \"_\" or nothing, followed by ASCII character equal to \"e\" or equal to \"E\", followed by ASCII character equal to \"+\" or equal to \"-\" or nothing, followed by ASCII character in the range \"0\" to \"9\", followed by ASCII character in the range \"0\" to \"9\" or equal to \"_\" or nothing or ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or equal to \"_\" or equal to \"$\", followed by ASCII character equal to \"$\" or in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\" or string \"??\" or string \"===\" or string \"!==\" or string \"==\" or string \"!=\" or string \"<=\" or string \">=\" or string \"//\" or string \"**\" or string \"..\" or string \"<\" or string \">\" or string \"|\" or string \":\" or string \".\" or string \",\" or string \"[\" or string \"]\" or string \"{\" or string \"}\" or string \"+\" or string \"-\" or string \"*\" or string \"/\" or string \"%\" or string \"~\" or string \"=\" or string \"?\" or string \"(\" or string \")\"",
     rest, context, line, offset}
  end

  defp jinja_token__4(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__5(
      rest,
      [
        op:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__5(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__6(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__2(rest, [], stack, context, line, offset)
  end

  defp jinja_token__7(rest, acc, stack, context, line, offset) do
    jinja_token__8(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__8(rest, acc, stack, context, line, offset) do
    jinja_token__9(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__9(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 or x0 === 36 do
    jinja_token__10(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__9(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    jinja_token__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__10(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 36 or (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or
              (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    jinja_token__12(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__10(rest, acc, stack, context, line, offset) do
    jinja_token__11(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__12(rest, acc, stack, context, line, offset) do
    jinja_token__10(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__13(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__13(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__14(
      rest,
      [
        name:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__14(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__15(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__7(rest, [], stack, context, line, offset)
  end

  defp jinja_token__16(rest, acc, stack, context, line, offset) do
    jinja_token__17(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__17(rest, acc, stack, context, line, offset) do
    jinja_token__18(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__18(rest, acc, stack, context, line, offset) do
    jinja_token__57(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_token__20(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    jinja_token__21(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__20(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    jinja_token__15(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__21(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 57) or x0 === 95 do
    jinja_token__23(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__21(rest, acc, stack, context, line, offset) do
    jinja_token__22(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__23(rest, acc, stack, context, line, offset) do
    jinja_token__21(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__22(rest, acc, stack, context, line, offset) do
    jinja_token__27(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_token__25(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__26(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__25(rest, [], stack, context, line, offset)
  end

  defp jinja_token__27(<<".", x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    jinja_token__28(rest, [x0, "."] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__27(rest, acc, stack, context, line, offset) do
    jinja_token__26(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__28(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 57) or x0 === 95 do
    jinja_token__30(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__28(rest, acc, stack, context, line, offset) do
    jinja_token__29(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__30(rest, acc, stack, context, line, offset) do
    jinja_token__28(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__29(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__24(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__24(rest, acc, stack, context, line, offset) do
    jinja_token__34(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp jinja_token__32(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__31(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__33(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__32(rest, [], stack, context, line, offset)
  end

  defp jinja_token__34(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 101 or x0 === 69 do
    jinja_token__35(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__34(rest, acc, stack, context, line, offset) do
    jinja_token__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__35(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 43 or x0 === 45 do
    jinja_token__36(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__35(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_token__36(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp jinja_token__36(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    jinja_token__37(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__36(rest, acc, stack, context, line, offset) do
    jinja_token__33(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__37(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 57) or x0 === 95 do
    jinja_token__39(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__37(rest, acc, stack, context, line, offset) do
    jinja_token__38(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__39(rest, acc, stack, context, line, offset) do
    jinja_token__37(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__38(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__31(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__31(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__40(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__20(rest, [], stack, context, line, offset)
  end

  defp jinja_token__41(<<x0, x1, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 48 and (x1 === 98 or x1 === 66) do
    jinja_token__42(rest, [x1, x0] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__41(rest, acc, stack, context, line, offset) do
    jinja_token__40(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__42(rest, acc, stack, context, line, offset) do
    jinja_token__43(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__43(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 49) or x0 === 95 do
    jinja_token__44(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__43(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_token__40(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__44(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 49) or x0 === 95 do
    jinja_token__46(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__44(rest, acc, stack, context, line, offset) do
    jinja_token__45(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__46(rest, acc, stack, context, line, offset) do
    jinja_token__44(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__45(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__47(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__47(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__48(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__41(rest, [], stack, context, line, offset)
  end

  defp jinja_token__49(<<x0, x1, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 48 and (x1 === 111 or x1 === 79) do
    jinja_token__50(rest, [x1, x0] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__49(rest, acc, stack, context, line, offset) do
    jinja_token__48(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__50(rest, acc, stack, context, line, offset) do
    jinja_token__51(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__51(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 55) or x0 === 95 do
    jinja_token__52(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__51(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_token__48(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__52(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 55) or x0 === 95 do
    jinja_token__54(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__52(rest, acc, stack, context, line, offset) do
    jinja_token__53(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__54(rest, acc, stack, context, line, offset) do
    jinja_token__52(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__53(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__55(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__55(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__56(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    jinja_token__49(rest, [], stack, context, line, offset)
  end

  defp jinja_token__57(<<x0, x1, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 48 and (x1 === 120 or x1 === 88) do
    jinja_token__58(rest, [x1, x0] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_token__57(rest, acc, stack, context, line, offset) do
    jinja_token__56(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__58(rest, acc, stack, context, line, offset) do
    jinja_token__59(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_token__59(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 57) or (x0 >= 97 and x0 <= 102) or (x0 >= 65 and x0 <= 70) or
              x0 === 95 do
    jinja_token__60(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__59(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    jinja_token__56(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__60(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 48 and x0 <= 57) or (x0 >= 97 and x0 <= 102) or (x0 >= 65 and x0 <= 70) or
              x0 === 95 do
    jinja_token__62(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_token__60(rest, acc, stack, context, line, offset) do
    jinja_token__61(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__62(rest, acc, stack, context, line, offset) do
    jinja_token__60(rest, acc, stack, context, line, offset)
  end

  defp jinja_token__61(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__63(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__63(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__19(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__19(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__64(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__64(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_token__65(
      rest,
      [
        number:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_token__65(rest, acc, [_, previous_acc | stack], context, line, offset) do
    jinja_token__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp jinja_token__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_index.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_index (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_index(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_index(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_index__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_index__0(rest, acc, stack, context, line, offset) do
    jinja_index__1(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_index__1(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    jinja_index__2(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_index__1(rest, _acc, _stack, context, line, offset) do
    {:error, "expected ASCII character in the range \"0\" to \"9\"", rest, context, line, offset}
  end

  defp jinja_index__2(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    jinja_index__4(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_index__2(rest, acc, stack, context, line, offset) do
    jinja_index__3(rest, acc, stack, context, line, offset)
  end

  defp jinja_index__4(rest, acc, stack, context, line, offset) do
    jinja_index__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_index__3(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_index__5(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_index__5(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_expression.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_expression (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_expression(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_expression(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_expression__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_expression__0(rest, acc, stack, context, line, offset) do
    liquid_expression__2(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__2(rest, acc, stack, context, line, offset) do
    liquid_expression__128(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__4(rest, acc, stack, context, line, offset) do
    liquid_expression__5(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__5(rest, acc, stack, context, line, offset) do
    liquid_expression__6(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__6(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    liquid_expression__7(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__6(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_expression__1(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__7(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 or (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or
              (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_expression__9(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__7(rest, acc, stack, context, line, offset) do
    liquid_expression__8(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__9(rest, acc, stack, context, line, offset) do
    liquid_expression__7(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__8(<<"?", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__10(rest, ["?"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__8(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__10(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_expression__10(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__11(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__12(
      rest,
      [
        word:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__12(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__13(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__4(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__14(rest, acc, stack, context, line, offset) do
    liquid_expression__15(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__15(
         <<"..", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__16(rest, [".."] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__15(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, ["."] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<"[", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, ["["] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<"]", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, ["]"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<"|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, ["|"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, [":"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, [","] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<"(", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, ["("] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(<<")", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__16(rest, [")"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__15(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__13(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__16(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__17(
      rest,
      [
        punct:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__17(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__18(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__14(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__19(rest, acc, stack, context, line, offset) do
    liquid_expression__20(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__20(
         <<"==", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__21(rest, ["=="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__20(
         <<"!=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__21(rest, ["!="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__20(
         <<"<>", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__21(rest, ["<>"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__20(
         <<"<=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__21(rest, ["<="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__20(
         <<">=", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__21(rest, [">="] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_expression__20(<<"<", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__21(rest, ["<"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__20(<<">", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__21(rest, [">"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__20(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__18(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__21(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__22(
      rest,
      [
        op:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__22(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__23(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__19(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__24(rest, acc, stack, context, line, offset) do
    liquid_expression__25(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__25(rest, acc, stack, context, line, offset) do
    liquid_expression__26(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__26(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__27(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__26(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__27(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_expression__27(rest, acc, stack, context, line, offset) do
    liquid_expression__28(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__28(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__29(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp liquid_expression__28(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    liquid_expression__23(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__29(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__31(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__29(rest, acc, stack, context, line, offset) do
    liquid_expression__30(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__31(rest, acc, stack, context, line, offset) do
    liquid_expression__29(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__30(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__32(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__32(rest, acc, stack, context, line, offset) do
    liquid_expression__36(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__34(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__33(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__35(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__34(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__36(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__37(rest, ["."] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__36(rest, acc, stack, context, line, offset) do
    liquid_expression__35(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__37(rest, acc, stack, context, line, offset) do
    liquid_expression__38(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__38(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__39(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp liquid_expression__38(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__35(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__39(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__41(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__39(rest, acc, stack, context, line, offset) do
    liquid_expression__40(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__41(rest, acc, stack, context, line, offset) do
    liquid_expression__39(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__40(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__42(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__42(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__33(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__33(rest, acc, stack, context, line, offset) do
    liquid_expression__43(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__43(rest, acc, stack, context, line, offset) do
    liquid_expression__50(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__46(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__47(rest, ["."] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__46(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__44(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__47(<<".", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__44(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__47(rest, acc, stack, context, line, offset) do
    liquid_expression__48(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__48(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__49(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__46(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__50(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_expression__51(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__50(rest, acc, stack, context, line, offset) do
    liquid_expression__49(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__51(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__45(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    liquid_expression__23(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__44(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_expression__52(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__52(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__53(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__53(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__54(
      rest,
      [
        number:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__54(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__55(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__24(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__56(rest, acc, stack, context, line, offset) do
    liquid_expression__57(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__57(rest, acc, stack, context, line, offset) do
    liquid_expression__76(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__59(rest, acc, stack, context, line, offset) do
    liquid_expression__60(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__60(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__61(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__60(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__61(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_expression__61(rest, acc, stack, context, line, offset) do
    liquid_expression__62(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__62(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__63(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp liquid_expression__62(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    liquid_expression__55(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__63(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    liquid_expression__65(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__63(rest, acc, stack, context, line, offset) do
    liquid_expression__64(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__65(rest, acc, stack, context, line, offset) do
    liquid_expression__63(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__64(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__66(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__66(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__67(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__66(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_expression__55(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__67(rest, acc, stack, context, line, offset) do
    liquid_expression__68(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__68(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 or (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or
              (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_expression__69(
      rest,
      [<<x0::integer>>] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 1
    )
  end

  defp liquid_expression__68(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    liquid_expression__55(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__69(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 or (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or
              (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_expression__71(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__69(rest, acc, stack, context, line, offset) do
    liquid_expression__70(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__71(rest, acc, stack, context, line, offset) do
    liquid_expression__69(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__70(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__72(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__72(<<"?", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__73(rest, ["?"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__72(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__73(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_expression__73(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__74(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__74(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__58(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__75(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__59(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__76(rest, acc, stack, context, line, offset) do
    liquid_expression__77(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__77(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__78(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__77(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__75(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__78(rest, acc, stack, context, line, offset) do
    liquid_expression__79(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__79(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    liquid_expression__80(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__79(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__75(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__80(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 or (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or
              (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    liquid_expression__82(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__80(rest, acc, stack, context, line, offset) do
    liquid_expression__81(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__82(rest, acc, stack, context, line, offset) do
    liquid_expression__80(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__81(<<"?", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__83(rest, ["?"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__81(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_expression__83(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp liquid_expression__83(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__84(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__84(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__85(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__85(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__58(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__58(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__86(
      rest,
      [
        word:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__86(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__87(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__56(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__88(rest, acc, stack, context, line, offset) do
    liquid_expression__89(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__89(rest, acc, stack, context, line, offset) do
    liquid_expression__109(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__91(rest, acc, stack, context, line, offset) do
    liquid_expression__92(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__92(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__93(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__92(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_expression__87(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__93(rest, acc, stack, context, line, offset) do
    liquid_expression__95(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__95(rest, acc, stack, context, line, offset) do
    liquid_expression__101(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__97(<<"\"", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__94(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__97(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__94(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__97(rest, acc, stack, context, line, offset) do
    liquid_expression__98(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__98(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__99(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__98(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__94(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__99(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__96(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__100(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__97(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__101(
         <<"\\", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__102(rest, ["\\"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__101(rest, acc, stack, context, line, offset) do
    liquid_expression__100(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__102(<<"\n", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_expression__100(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__102(rest, acc, stack, context, line, offset) do
    liquid_expression__103(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__103(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__104(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__103(rest, acc, stack, context, line, offset) do
    liquid_expression__100(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__104(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__96(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__94(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_expression__105(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__96(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_expression__95(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_expression__105(
         <<"\"", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__106(rest, ["\""] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__105(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    liquid_expression__87(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__106(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__107(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__107(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__90(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__108(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__91(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__109(rest, acc, stack, context, line, offset) do
    liquid_expression__110(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__110(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__111(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__110(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__108(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__111(rest, acc, stack, context, line, offset) do
    liquid_expression__113(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__113(rest, acc, stack, context, line, offset) do
    liquid_expression__119(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp liquid_expression__115(<<"'", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__112(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__115(<<"\\", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__112(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__115(rest, acc, stack, context, line, offset) do
    liquid_expression__116(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__116(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__117(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__116(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__112(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__117(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__114(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__118(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__115(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__119(
         <<"\\", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__120(rest, ["\\"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__119(rest, acc, stack, context, line, offset) do
    liquid_expression__118(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__120(<<"\n", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_expression__118(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__120(rest, acc, stack, context, line, offset) do
    liquid_expression__121(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__121(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__122(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__121(rest, acc, stack, context, line, offset) do
    liquid_expression__118(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__122(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__114(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__112(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_expression__123(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__114(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_expression__113(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_expression__123(
         <<"'", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_expression__124(rest, ["'"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_expression__123(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    liquid_expression__108(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__124(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__125(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__125(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__90(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__90(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_expression__126(
      rest,
      [
        string:
          case :lists.reverse(user_acc) do
            [one] -> one
            many -> raise "unwrap_and_tag/3 expected a single token, got: #{inspect(many)}"
          end
      ] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_expression__126(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__127(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    liquid_expression__88(rest, [], stack, context, line, offset)
  end

  defp liquid_expression__128(rest, acc, stack, context, line, offset) do
    liquid_expression__129(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__129(rest, acc, stack, context, line, offset) do
    liquid_expression__130(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_expression__130(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    liquid_expression__131(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp liquid_expression__130(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    liquid_expression__127(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__131(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 13 or x0 === 10 or x0 === 12 or x0 === 11 do
    liquid_expression__133(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + 1}
          _ -> line
        end
      ),
      comb__offset + 1
    )
  end

  defp liquid_expression__131(rest, acc, stack, context, line, offset) do
    liquid_expression__132(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__133(rest, acc, stack, context, line, offset) do
    liquid_expression__131(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__132(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_expression__134(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__134(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_expression__135(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_expression__135(rest, acc, [_, previous_acc | stack], context, line, offset) do
    liquid_expression__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp liquid_expression__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_expression__136(rest, acc, stack, context, line, offset)
  end

  defp liquid_expression__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_expression__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_expression__136(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_comment_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_comment_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_comment_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_comment_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_comment_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_comment_close__0(rest, acc, stack, context, line, offset) do
    jinja_comment_close__1(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_comment_close__1(<<"#}", _::binary>> = rest, acc, stack, context, line, offset) do
    jinja_comment_close__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_comment_close__1(rest, acc, stack, context, line, offset) do
    jinja_comment_close__3(rest, acc, stack, context, line, offset)
  end

  defp jinja_comment_close__3(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_comment_close__4(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_comment_close__3(rest, acc, stack, context, line, offset) do
    jinja_comment_close__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_comment_close__4(rest, acc, stack, context, line, offset) do
    jinja_comment_close__1(rest, acc, stack, context, line, offset)
  end

  defp jinja_comment_close__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_comment_close__5(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_comment_close__5(
         <<"#}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_comment_close__6(
      rest,
      [{["#}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp jinja_comment_close__5(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"#}\"", rest, context, line, offset}
  end

  defp jinja_comment_close__6(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as jinja_open.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the jinja_open (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec jinja_open(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def jinja_open(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case jinja_open__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp jinja_open__0(rest, acc, stack, context, line, offset) do
    jinja_open__1(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_open__1(rest, acc, stack, context, line, offset) do
    jinja_open__3(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp jinja_open__3(<<"{{", _::binary>> = rest, acc, stack, context, line, offset) do
    jinja_open__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__3(<<"{%", _::binary>> = rest, acc, stack, context, line, offset) do
    jinja_open__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__3(<<"{#", _::binary>> = rest, acc, stack, context, line, offset) do
    jinja_open__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__3(rest, acc, stack, context, line, offset) do
    jinja_open__4(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__4(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    jinja_open__5(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp jinja_open__4(rest, acc, stack, context, line, offset) do
    jinja_open__2(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    jinja_open__6(rest, acc, stack, context, line, offset)
  end

  defp jinja_open__5(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    jinja_open__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp jinja_open__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    jinja_open__7(rest, [] ++ acc, stack, context, line, offset)
  end

  defp jinja_open__7(rest, acc, stack, context, line, offset) do
    jinja_open__8(rest, [], [acc | stack], context, line, offset)
  end

  defp jinja_open__8(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_open__9(rest, ["{{"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_open__8(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_open__9(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_open__8(<<"{#", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    jinja_open__9(rest, ["{#"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp jinja_open__8(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{{\" or string \"{%\" or string \"{#\"", rest, context, line,
     offset}
  end

  defp jinja_open__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    jinja_open__10(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp jinja_open__10(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as liquid_open.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the liquid_open (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec liquid_open(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def liquid_open(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case liquid_open__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp liquid_open__0(rest, acc, stack, context, line, offset) do
    liquid_open__1(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_open__1(rest, acc, stack, context, line, offset) do
    liquid_open__3(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp liquid_open__3(<<"{{", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_open__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_open__3(<<"{%", _::binary>> = rest, acc, stack, context, line, offset) do
    liquid_open__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_open__3(rest, acc, stack, context, line, offset) do
    liquid_open__4(rest, acc, stack, context, line, offset)
  end

  defp liquid_open__4(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    liquid_open__5(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp liquid_open__4(rest, acc, stack, context, line, offset) do
    liquid_open__2(rest, acc, stack, context, line, offset)
  end

  defp liquid_open__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    liquid_open__6(rest, acc, stack, context, line, offset)
  end

  defp liquid_open__5(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    liquid_open__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp liquid_open__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    liquid_open__7(rest, [] ++ acc, stack, context, line, offset)
  end

  defp liquid_open__7(rest, acc, stack, context, line, offset) do
    liquid_open__8(rest, [], [acc | stack], context, line, offset)
  end

  defp liquid_open__8(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_open__9(rest, ["{{"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_open__8(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    liquid_open__9(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp liquid_open__8(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{{\" or string \"{%\"", rest, context, line, offset}
  end

  defp liquid_open__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    liquid_open__10(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp liquid_open__10(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustache_triple_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustache_triple_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustache_triple_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustache_triple_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustache_triple_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustache_triple_close__0(rest, acc, stack, context, line, offset) do
    mustache_triple_close__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mustache_triple_close__1(<<"}}}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustache_triple_close__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_triple_close__1(rest, acc, stack, context, line, offset) do
    mustache_triple_close__3(rest, acc, stack, context, line, offset)
  end

  defp mustache_triple_close__3(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustache_triple_close__4(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_triple_close__3(rest, acc, stack, context, line, offset) do
    mustache_triple_close__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_triple_close__4(rest, acc, stack, context, line, offset) do
    mustache_triple_close__1(rest, acc, stack, context, line, offset)
  end

  defp mustache_triple_close__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustache_triple_close__5(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mustache_triple_close__5(
         <<"}}}", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustache_triple_close__6(
      rest,
      [{["}}}"], comb__offset + 3}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 3
    )
  end

  defp mustache_triple_close__5(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"}}}\"", rest, context, line, offset}
  end

  defp mustache_triple_close__6(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustache_close.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustache_close (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustache_close(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustache_close(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustache_close__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustache_close__0(rest, acc, stack, context, line, offset) do
    mustache_close__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mustache_close__1(<<"}}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustache_close__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_close__1(rest, acc, stack, context, line, offset) do
    mustache_close__3(rest, acc, stack, context, line, offset)
  end

  defp mustache_close__3(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustache_close__4(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_close__3(rest, acc, stack, context, line, offset) do
    mustache_close__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_close__4(rest, acc, stack, context, line, offset) do
    mustache_close__1(rest, acc, stack, context, line, offset)
  end

  defp mustache_close__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustache_close__5(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mustache_close__5(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_close__6(
      rest,
      [{["}}"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mustache_close__5(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"}}\"", rest, context, line, offset}
  end

  defp mustache_close__6(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustache_open.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustache_open (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustache_open(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustache_open(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustache_open__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustache_open__0(rest, acc, stack, context, line, offset) do
    mustache_open__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mustache_open__1(<<"{{", _::binary>> = rest, acc, stack, context, line, offset) do
    mustache_open__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_open__1(rest, acc, stack, context, line, offset) do
    mustache_open__3(rest, acc, stack, context, line, offset)
  end

  defp mustache_open__3(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustache_open__4(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustache_open__3(rest, acc, stack, context, line, offset) do
    mustache_open__2(rest, acc, stack, context, line, offset)
  end

  defp mustache_open__4(rest, acc, stack, context, line, offset) do
    mustache_open__1(rest, acc, stack, context, line, offset)
  end

  defp mustache_open__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustache_open__5(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mustache_open__5(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustache_open__6(
      rest,
      [{["{{"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mustache_open__5(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{{\"", rest, context, line, offset}
  end

  defp mustache_open__6(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mailchimp_tag.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mailchimp_tag (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mailchimp_tag(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mailchimp_tag(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mailchimp_tag__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mailchimp_tag__0(rest, acc, stack, context, line, offset) do
    mailchimp_tag__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_tag__1(<<"*|", _::binary>> = rest, acc, stack, context, line, offset) do
    mailchimp_tag__2(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__1(rest, acc, stack, context, line, offset) do
    mailchimp_tag__3(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__3(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_tag__4(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_tag__3(rest, acc, stack, context, line, offset) do
    mailchimp_tag__2(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__4(rest, acc, stack, context, line, offset) do
    mailchimp_tag__1(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__2(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mailchimp_tag__5(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mailchimp_tag__5(<<"*|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mailchimp_tag__6(
      rest,
      [{["*|"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mailchimp_tag__5(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"*|\"", rest, context, line, offset}
  end

  defp mailchimp_tag__6(rest, acc, stack, context, line, offset) do
    mailchimp_tag__7(rest, [], [acc | stack], context, line, offset)
  end

  defp mailchimp_tag__7(<<"|*", _::binary>> = rest, acc, stack, context, line, offset) do
    mailchimp_tag__8(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__7(rest, acc, stack, context, line, offset) do
    mailchimp_tag__9(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__9(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mailchimp_tag__10(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mailchimp_tag__9(rest, acc, stack, context, line, offset) do
    mailchimp_tag__8(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__10(rest, acc, stack, context, line, offset) do
    mailchimp_tag__7(rest, acc, stack, context, line, offset)
  end

  defp mailchimp_tag__8(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mailchimp_tag__11(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mailchimp_tag__11(<<"|*", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mailchimp_tag__12(
      rest,
      [{[], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mailchimp_tag__11(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"|*\", followed by nothing", rest, context, line, offset}
  end

  defp mailchimp_tag__12(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  @doc """
  Parses the given `binary` as mustachio_tag.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the mustachio_tag (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec mustachio_tag(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def mustachio_tag(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case mustachio_tag__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp mustachio_tag__0(rest, acc, stack, context, line, offset) do
    mustachio_tag__1(rest, [], [acc | stack], context, line, offset)
  end

  defp mustachio_tag__1(rest, acc, stack, context, line, offset) do
    mustachio_tag__3(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__3(rest, acc, stack, context, line, offset) do
    mustachio_tag__4(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__4(rest, acc, stack, context, line, offset) do
    mustachio_tag__20(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__7(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__8(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp mustachio_tag__7(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    mustachio_tag__5(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__8(rest, acc, stack, context, line, offset) do
    mustachio_tag__9(rest, [], [acc | stack], context, line, offset)
  end

  defp mustachio_tag__9(<<"{", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    mustachio_tag__5(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__9(<<"}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    mustachio_tag__5(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__9(rest, acc, stack, context, line, offset) do
    mustachio_tag__10(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__10(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__11(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__10(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    mustachio_tag__5(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__11(rest, acc, stack, context, line, offset) do
    mustachio_tag__13(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__13(<<"{", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__12(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__13(<<"}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__12(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__13(rest, acc, stack, context, line, offset) do
    mustachio_tag__14(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__14(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__15(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__14(rest, acc, stack, context, line, offset) do
    mustachio_tag__12(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__12(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__16(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__15(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mustachio_tag__13(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mustachio_tag__16(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustachio_tag__17(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__17(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__18(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp mustachio_tag__17(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    mustachio_tag__5(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__18(rest, acc, [_, previous_acc | stack], context, line, offset) do
    mustachio_tag__6(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp mustachio_tag__19(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    mustachio_tag__7(rest, [], stack, context, line, offset)
  end

  defp mustachio_tag__20(<<"{{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__21(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp mustachio_tag__20(rest, acc, stack, context, line, offset) do
    mustachio_tag__19(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__21(rest, acc, stack, context, line, offset) do
    mustachio_tag__22(rest, [], [acc | stack], context, line, offset)
  end

  defp mustachio_tag__22(<<"{", _::binary>> = rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__19(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__22(<<"}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__19(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__22(rest, acc, stack, context, line, offset) do
    mustachio_tag__23(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__23(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__24(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__23(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__19(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__24(rest, acc, stack, context, line, offset) do
    mustachio_tag__26(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__26(<<"{", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__25(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__26(<<"}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__25(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__26(rest, acc, stack, context, line, offset) do
    mustachio_tag__27(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__27(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__28(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__27(rest, acc, stack, context, line, offset) do
    mustachio_tag__25(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__25(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__29(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__28(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mustachio_tag__26(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mustachio_tag__29(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustachio_tag__30(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__30(<<"}}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__31(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp mustachio_tag__30(rest, acc, stack, context, line, offset) do
    mustachio_tag__19(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__31(rest, acc, [_, previous_acc | stack], context, line, offset) do
    mustachio_tag__6(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp mustachio_tag__6(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__2(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__5(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__32(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__32(
         <<_x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__33(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__32(rest, acc, stack, context, line, offset) do
    mustachio_tag__2(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__2(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__34(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__33(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mustachio_tag__3(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mustachio_tag__34(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    mustachio_tag__35(rest, [] ++ acc, stack, context, line, offset)
  end

  defp mustachio_tag__35(rest, acc, stack, context, line, offset) do
    mustachio_tag__50(
      rest,
      [],
      [{rest, context, line, offset}, acc | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__37(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__38(
      rest,
      [{["{{"], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mustachio_tag__37(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"{{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}}\", followed by nothing or string \"{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}\", followed by nothing",
     rest, context, line, offset}
  end

  defp mustachio_tag__38(rest, acc, stack, context, line, offset) do
    mustachio_tag__39(rest, [], [acc | stack], context, line, offset)
  end

  defp mustachio_tag__39(<<"{", _::binary>> = rest, _acc, _stack, context, line, offset) do
    {:error,
     "did not expect string \"{{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}}\", followed by nothing or string \"{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}\", followed by nothing",
     rest, context, line, offset}
  end

  defp mustachio_tag__39(<<"}", _::binary>> = rest, _acc, _stack, context, line, offset) do
    {:error,
     "did not expect string \"{{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}}\", followed by nothing or string \"{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}\", followed by nothing",
     rest, context, line, offset}
  end

  defp mustachio_tag__39(rest, acc, stack, context, line, offset) do
    mustachio_tag__40(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__40(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__41(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__40(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"{{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}}\", followed by nothing or string \"{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}\", followed by nothing",
     rest, context, line, offset}
  end

  defp mustachio_tag__41(rest, acc, stack, context, line, offset) do
    mustachio_tag__43(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__43(<<"{", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__42(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__43(<<"}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__42(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__43(rest, acc, stack, context, line, offset) do
    mustachio_tag__44(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__44(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__45(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__44(rest, acc, stack, context, line, offset) do
    mustachio_tag__42(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__42(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__46(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__45(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mustachio_tag__43(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mustachio_tag__46(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mustachio_tag__47(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__47(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__48(
      rest,
      [{[], comb__offset + 2}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 2
    )
  end

  defp mustachio_tag__47(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected string \"{{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}}\", followed by nothing or string \"{{\", followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"{\" or string \"}\", followed by 1 bytes, followed by string \"}}\", followed by nothing",
     rest, context, line, offset}
  end

  defp mustachio_tag__48(rest, acc, [_, previous_acc | stack], context, line, offset) do
    mustachio_tag__36(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp mustachio_tag__49(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    mustachio_tag__37(rest, [], stack, context, line, offset)
  end

  defp mustachio_tag__50(<<"{{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__51(
      rest,
      [{["{{{"], comb__offset + 3}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 3
    )
  end

  defp mustachio_tag__50(rest, acc, stack, context, line, offset) do
    mustachio_tag__49(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__51(rest, acc, stack, context, line, offset) do
    mustachio_tag__52(rest, [], [acc | stack], context, line, offset)
  end

  defp mustachio_tag__52(<<"{", _::binary>> = rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__49(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__52(<<"}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__49(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__52(rest, acc, stack, context, line, offset) do
    mustachio_tag__53(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__53(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__54(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__53(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    mustachio_tag__49(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__54(rest, acc, stack, context, line, offset) do
    mustachio_tag__56(
      rest,
      [],
      [{rest, acc, context, line, offset} | stack],
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__56(<<"{", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__55(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__56(<<"}", _::binary>> = rest, acc, stack, context, line, offset) do
    mustachio_tag__55(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__56(rest, acc, stack, context, line, offset) do
    mustachio_tag__57(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__57(
         <<x0::binary-size(1), rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    mustachio_tag__58(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp mustachio_tag__57(rest, acc, stack, context, line, offset) do
    mustachio_tag__55(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__55(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    mustachio_tag__59(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__58(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    mustachio_tag__56(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp mustachio_tag__59(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    mustachio_tag__60(
      rest,
      [IO.iodata_to_binary(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp mustachio_tag__60(<<"}}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    mustachio_tag__61(
      rest,
      [{[], comb__offset + 3}] ++ acc,
      stack,
      context,
      comb__line,
      comb__offset + 3
    )
  end

  defp mustachio_tag__60(rest, acc, stack, context, line, offset) do
    mustachio_tag__49(rest, acc, stack, context, line, offset)
  end

  defp mustachio_tag__61(rest, acc, [_, previous_acc | stack], context, line, offset) do
    mustachio_tag__36(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp mustachio_tag__36(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp until_delimiter(rest, %{delimiter: delimiter} = context, _line, _offset) do
    if String.starts_with?(rest, delimiter), do: {:halt, context}, else: {:cont, context}
  end
end
