# Generated from lib/handlebars/liquid/combinators.ex.exs, do not edit.
# Generated at 2026-12-02 22:49:55Z.

defmodule Handlebars.Liquid.Combinators do
  @moduledoc false

  @doc """
  Parses the given `binary` as template.

  Returns `{:ok, [token], rest, context, position, byte_offset}` or
  `{:error, reason, rest, context, line, byte_offset}` where `position`
  describes the location of the template (start position) as `{line, offset_to_start_of_line}`.

  To column where the error occurred can be inferred from `byte_offset - offset_to_start_of_line`.

  ## Options

    * `:byte_offset` - the byte offset for the whole binary, defaults to 0
    * `:line` - the line and the byte offset into that line, defaults to `{1, byte_offset}`
    * `:context` - the initial context value. It will be converted to a map

  """
  @spec template(binary, keyword) ::
          {:ok, [term], rest, context, line, byte_offset}
          | {:error, reason, rest, context, line, byte_offset}
        when line: {pos_integer, byte_offset},
             byte_offset: non_neg_integer,
             rest: binary,
             reason: String.t(),
             context: map
  def template(binary, opts \\ []) when is_binary(binary) do
    context = Map.new(Keyword.get(opts, :context, []))
    byte_offset = Keyword.get(opts, :byte_offset, 0)

    line =
      case Keyword.get(opts, :line, 1) do
        {_, _} = line -> line
        line -> {line, byte_offset}
      end

    case template__0(binary, [], [], context, line, byte_offset) do
      {:ok, acc, rest, context, line, offset} ->
        {:ok, :lists.reverse(acc), rest, context, line, offset}

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp template__0(rest, acc, stack, context, line, offset) do
    template__2(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__2(rest, acc, stack, context, line, offset) do
    template__1392(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__4(rest, acc, stack, context, line, offset) do
    template__5(rest, [], [acc | stack], context, line, offset)
  end

  defp template__5(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__6(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__5(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1(rest, acc, stack, context, line, offset)
  end

  defp template__6(rest, acc, stack, context, line, offset) do
    template__7(rest, [], [acc | stack], context, line, offset)
  end

  defp template__7(rest, acc, stack, context, line, offset) do
    template__8(rest, [], [acc | stack], context, line, offset)
  end

  defp template__8(rest, acc, stack, context, line, offset) do
    template__14(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__10(<<"{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__11(rest, ["{"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__10(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, _, _, acc | stack] = stack
    template__1(rest, acc, stack, context, line, offset)
  end

  defp template__11(<<x0, _::binary>> = rest, _acc, stack, context, line, offset)
       when x0 === 123 or x0 === 37 do
    [_, _, _, _, _, _, acc | stack] = stack
    template__1(rest, acc, stack, context, line, offset)
  end

  defp template__11(rest, acc, stack, context, line, offset) do
    template__12(rest, acc, stack, context, line, offset)
  end

  defp template__12(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__9(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__13(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__10(rest, [], stack, context, line, offset)
  end

  defp template__14(rest, acc, stack, context, line, offset) do
    template__15(rest, [], [acc | stack], context, line, offset)
  end

  defp template__15(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 123 do
    template__16(
      rest,
      [<<x0::utf8>>] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__15(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__13(rest, acc, stack, context, line, offset)
  end

  defp template__16(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 123 do
    template__18(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__16(rest, acc, stack, context, line, offset) do
    template__17(rest, acc, stack, context, line, offset)
  end

  defp template__18(rest, acc, stack, context, line, offset) do
    template__16(rest, acc, stack, context, line, offset)
  end

  defp template__17(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__19(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__19(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__9(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__9(rest, acc, stack, context, line, offset) do
    template__21(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__21(rest, acc, stack, context, line, offset) do
    template__27(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__23(<<"{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__24(rest, ["{"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__23(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__20(rest, acc, stack, context, line, offset)
  end

  defp template__24(<<x0, _::binary>> = rest, _acc, stack, context, line, offset)
       when x0 === 123 or x0 === 37 do
    [_, acc | stack] = stack
    template__20(rest, acc, stack, context, line, offset)
  end

  defp template__24(rest, acc, stack, context, line, offset) do
    template__25(rest, acc, stack, context, line, offset)
  end

  defp template__25(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__22(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__26(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__23(rest, [], stack, context, line, offset)
  end

  defp template__27(rest, acc, stack, context, line, offset) do
    template__28(rest, [], [acc | stack], context, line, offset)
  end

  defp template__28(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 123 do
    template__29(
      rest,
      [<<x0::utf8>>] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__28(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__26(rest, acc, stack, context, line, offset)
  end

  defp template__29(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 123 do
    template__31(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__29(rest, acc, stack, context, line, offset) do
    template__30(rest, acc, stack, context, line, offset)
  end

  defp template__31(rest, acc, stack, context, line, offset) do
    template__29(rest, acc, stack, context, line, offset)
  end

  defp template__30(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__32(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__32(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__22(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__20(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__33(rest, acc, stack, context, line, offset)
  end

  defp template__22(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__21(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__33(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__34(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp template__34(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__35(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__35(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__36(rest, [text: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__36(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__37(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__4(rest, [], stack, context, line, offset)
  end

  defp template__38(rest, acc, stack, context, line, offset) do
    template__39(rest, [], [acc | stack], context, line, offset)
  end

  defp template__39(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__40(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__39(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__37(rest, acc, stack, context, line, offset)
  end

  defp template__40(rest, acc, stack, context, line, offset) do
    template__41(rest, [], [acc | stack], context, line, offset)
  end

  defp template__41(rest, acc, stack, context, line, offset) do
    template__42(rest, [], [acc | stack], context, line, offset)
  end

  defp template__42(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__43(rest, ["{{"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__42(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__37(rest, acc, stack, context, line, offset)
  end

  defp template__43(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__44(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__43(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__44(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__44(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__45(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp template__45(rest, acc, stack, context, line, offset) do
    template__46(rest, [], [acc | stack], context, line, offset)
  end

  defp template__46(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__48(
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

  defp template__46(rest, acc, stack, context, line, offset) do
    template__47(rest, acc, stack, context, line, offset)
  end

  defp template__48(rest, acc, stack, context, line, offset) do
    template__46(rest, acc, stack, context, line, offset)
  end

  defp template__47(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__49(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__49(rest, acc, stack, context, line, offset) do
    template__50(rest, [], [acc | stack], context, line, offset)
  end

  defp template__50(rest, acc, stack, context, line, offset) do
    template__52(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__52(rest, acc, stack, context, line, offset) do
    template__53(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__53(rest, acc, stack, context, line, offset) do
    template__55(rest, [], [acc | stack], context, line, offset)
  end

  defp template__55(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__56(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__55(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__56(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp template__56(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__57(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__56(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__54(rest, acc, stack, context, line, offset)
  end

  defp template__57(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__58(rest, acc, stack, context, line, offset)
  end

  defp template__58(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__51(rest, acc, stack, context, line, offset)
  end

  defp template__54(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__59(rest, acc, stack, context, line, offset)
  end

  defp template__59(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__60(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__59(rest, acc, stack, context, line, offset) do
    template__51(rest, acc, stack, context, line, offset)
  end

  defp template__51(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__61(rest, acc, stack, context, line, offset)
  end

  defp template__60(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__52(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__61(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__62(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__62(rest, acc, stack, context, line, offset) do
    template__63(rest, [], [acc | stack], context, line, offset)
  end

  defp template__63(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__64(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__63(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__64(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__64(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__65(rest, ["}}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__64(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__37(rest, acc, stack, context, line, offset)
  end

  defp template__65(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__66(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp template__66(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__67(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__67(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__68(
      rest,
      [other_object: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__68(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__69(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__38(rest, [], stack, context, line, offset)
  end

  defp template__70(rest, acc, stack, context, line, offset) do
    template__71(rest, [], [acc | stack], context, line, offset)
  end

  defp template__71(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__72(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__71(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__69(rest, acc, stack, context, line, offset)
  end

  defp template__72(rest, acc, stack, context, line, offset) do
    template__73(rest, [], [acc | stack], context, line, offset)
  end

  defp template__73(rest, acc, stack, context, line, offset) do
    template__74(rest, [], [acc | stack], context, line, offset)
  end

  defp template__74(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__75(rest, ["{{"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__74(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__69(rest, acc, stack, context, line, offset)
  end

  defp template__75(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__76(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__75(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__76(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__76(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__77(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp template__77(rest, acc, stack, context, line, offset) do
    template__78(rest, [], [acc | stack], context, line, offset)
  end

  defp template__78(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__80(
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

  defp template__78(rest, acc, stack, context, line, offset) do
    template__79(rest, acc, stack, context, line, offset)
  end

  defp template__80(rest, acc, stack, context, line, offset) do
    template__78(rest, acc, stack, context, line, offset)
  end

  defp template__79(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__81(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__81(rest, acc, stack, context, line, offset) do
    template__82(rest, [], [acc | stack], context, line, offset)
  end

  defp template__82(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__83(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__82(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__69(rest, acc, stack, context, line, offset)
  end

  defp template__83(rest, acc, stack, context, line, offset) do
    template__84(rest, [], [acc | stack], context, line, offset)
  end

  defp template__84(rest, acc, stack, context, line, offset) do
    template__89(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__86(<<"-}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__87(rest, acc, stack, context, line, offset)
  end

  defp template__86(<<"}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__87(rest, acc, stack, context, line, offset)
  end

  defp template__86(<<"-%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__87(rest, acc, stack, context, line, offset)
  end

  defp template__86(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__87(rest, acc, stack, context, line, offset)
  end

  defp template__86(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, _, acc | stack] = stack
    template__69(rest, acc, stack, context, line, offset)
  end

  defp template__87(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__85(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__88(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__86(rest, [], stack, context, line, offset)
  end

  defp template__89(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__90(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__88(rest, acc, stack, context, line, offset)
    end
  end

  defp template__90(rest, acc, stack, context, line, offset) do
    template__92(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__92(rest, acc, stack, context, line, offset) do
    template__93(rest, [], [acc | stack], context, line, offset)
  end

  defp template__93(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__95(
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

  defp template__93(rest, acc, stack, context, line, offset) do
    template__94(rest, acc, stack, context, line, offset)
  end

  defp template__95(rest, acc, stack, context, line, offset) do
    template__93(rest, acc, stack, context, line, offset)
  end

  defp template__94(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__96(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__96(<<"|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__97(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__96(rest, acc, stack, context, line, offset) do
    template__91(rest, acc, stack, context, line, offset)
  end

  defp template__97(rest, acc, stack, context, line, offset) do
    template__98(rest, [], [acc | stack], context, line, offset)
  end

  defp template__98(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__100(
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

  defp template__98(rest, acc, stack, context, line, offset) do
    template__99(rest, acc, stack, context, line, offset)
  end

  defp template__100(rest, acc, stack, context, line, offset) do
    template__98(rest, acc, stack, context, line, offset)
  end

  defp template__99(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__101(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__101(rest, acc, stack, context, line, offset) do
    template__102(rest, [], [acc | stack], context, line, offset)
  end

  defp template__102(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__103(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__102(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__91(rest, acc, stack, context, line, offset)
  end

  defp template__103(rest, acc, stack, context, line, offset) do
    template__104(rest, [], [acc | stack], context, line, offset)
  end

  defp template__104(rest, acc, stack, context, line, offset) do
    template__105(rest, [], [acc | stack], context, line, offset)
  end

  defp template__105(rest, acc, stack, context, line, offset) do
    template__106(rest, [], [acc | stack], context, line, offset)
  end

  defp template__106(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__107(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__106(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__91(rest, acc, stack, context, line, offset)
  end

  defp template__107(rest, acc, stack, context, line, offset) do
    template__109(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__109(rest, acc, stack, context, line, offset) do
    template__115(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__111(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__112(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__111(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__108(rest, acc, stack, context, line, offset)
  end

  defp template__112(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__108(rest, acc, stack, context, line, offset)
  end

  defp template__112(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__108(rest, acc, stack, context, line, offset)
  end

  defp template__112(rest, acc, stack, context, line, offset) do
    template__113(rest, acc, stack, context, line, offset)
  end

  defp template__113(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__110(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__114(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__111(rest, [], stack, context, line, offset)
  end

  defp template__115(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__116(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__115(rest, acc, stack, context, line, offset) do
    template__114(rest, acc, stack, context, line, offset)
  end

  defp template__116(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__110(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__108(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__117(rest, acc, stack, context, line, offset)
  end

  defp template__110(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__109(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__117(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__118(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__117(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__118(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__118(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__119(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__119(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__120(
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

  defp template__120(rest, acc, stack, context, line, offset) do
    template__124(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__122(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__121(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__123(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__122(rest, [], stack, context, line, offset)
  end

  defp template__124(rest, acc, stack, context, line, offset) do
    template__125(rest, [], [acc | stack], context, line, offset)
  end

  defp template__125(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__127(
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

  defp template__125(rest, acc, stack, context, line, offset) do
    template__126(rest, acc, stack, context, line, offset)
  end

  defp template__127(rest, acc, stack, context, line, offset) do
    template__125(rest, acc, stack, context, line, offset)
  end

  defp template__126(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__128(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__128(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__129(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__128(rest, acc, stack, context, line, offset) do
    template__123(rest, acc, stack, context, line, offset)
  end

  defp template__129(rest, acc, stack, context, line, offset) do
    template__130(rest, [], [acc | stack], context, line, offset)
  end

  defp template__130(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__132(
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

  defp template__130(rest, acc, stack, context, line, offset) do
    template__131(rest, acc, stack, context, line, offset)
  end

  defp template__132(rest, acc, stack, context, line, offset) do
    template__130(rest, acc, stack, context, line, offset)
  end

  defp template__131(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__133(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__133(rest, acc, stack, context, line, offset) do
    template__138(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__135(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__136(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__123(rest, acc, stack, context, line, offset)
    end
  end

  defp template__136(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__134(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__137(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__135(rest, [], stack, context, line, offset)
  end

  defp template__138(rest, acc, stack, context, line, offset) do
    template__139(rest, [], [acc | stack], context, line, offset)
  end

  defp template__139(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__140(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__139(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__137(rest, acc, stack, context, line, offset)
  end

  defp template__140(rest, acc, stack, context, line, offset) do
    template__141(rest, [], [acc | stack], context, line, offset)
  end

  defp template__141(rest, acc, stack, context, line, offset) do
    template__142(rest, [], [acc | stack], context, line, offset)
  end

  defp template__142(rest, acc, stack, context, line, offset) do
    template__143(rest, [], [acc | stack], context, line, offset)
  end

  defp template__143(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__144(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__143(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__137(rest, acc, stack, context, line, offset)
  end

  defp template__144(rest, acc, stack, context, line, offset) do
    template__146(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__146(rest, acc, stack, context, line, offset) do
    template__152(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__148(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__149(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__148(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__145(rest, acc, stack, context, line, offset)
  end

  defp template__149(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__145(rest, acc, stack, context, line, offset)
  end

  defp template__149(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__145(rest, acc, stack, context, line, offset)
  end

  defp template__149(rest, acc, stack, context, line, offset) do
    template__150(rest, acc, stack, context, line, offset)
  end

  defp template__150(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__147(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__151(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__148(rest, [], stack, context, line, offset)
  end

  defp template__152(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__153(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__152(rest, acc, stack, context, line, offset) do
    template__151(rest, acc, stack, context, line, offset)
  end

  defp template__153(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__147(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__145(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__154(rest, acc, stack, context, line, offset)
  end

  defp template__147(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__146(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__154(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__155(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__154(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__155(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__155(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__156(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__156(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__157(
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

  defp template__157(rest, acc, stack, context, line, offset) do
    template__158(rest, [], [acc | stack], context, line, offset)
  end

  defp template__158(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__160(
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

  defp template__158(rest, acc, stack, context, line, offset) do
    template__159(rest, acc, stack, context, line, offset)
  end

  defp template__160(rest, acc, stack, context, line, offset) do
    template__158(rest, acc, stack, context, line, offset)
  end

  defp template__159(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__161(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__161(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__162(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__161(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__137(rest, acc, stack, context, line, offset)
  end

  defp template__162(rest, acc, stack, context, line, offset) do
    template__163(rest, [], [acc | stack], context, line, offset)
  end

  defp template__163(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__165(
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

  defp template__163(rest, acc, stack, context, line, offset) do
    template__164(rest, acc, stack, context, line, offset)
  end

  defp template__165(rest, acc, stack, context, line, offset) do
    template__163(rest, acc, stack, context, line, offset)
  end

  defp template__164(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__166(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__166(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__167(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__137(rest, acc, stack, context, line, offset)
    end
  end

  defp template__167(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__168(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__168(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__169(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__169(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__134(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__134(rest, acc, stack, context, line, offset) do
    template__171(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__171(rest, acc, stack, context, line, offset) do
    template__172(rest, [], [acc | stack], context, line, offset)
  end

  defp template__172(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__174(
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

  defp template__172(rest, acc, stack, context, line, offset) do
    template__173(rest, acc, stack, context, line, offset)
  end

  defp template__174(rest, acc, stack, context, line, offset) do
    template__172(rest, acc, stack, context, line, offset)
  end

  defp template__173(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__175(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__175(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__176(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__175(rest, acc, stack, context, line, offset) do
    template__170(rest, acc, stack, context, line, offset)
  end

  defp template__176(rest, acc, stack, context, line, offset) do
    template__177(rest, [], [acc | stack], context, line, offset)
  end

  defp template__177(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__179(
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

  defp template__177(rest, acc, stack, context, line, offset) do
    template__178(rest, acc, stack, context, line, offset)
  end

  defp template__179(rest, acc, stack, context, line, offset) do
    template__177(rest, acc, stack, context, line, offset)
  end

  defp template__178(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__180(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__180(rest, acc, stack, context, line, offset) do
    template__185(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__182(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__183(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__170(rest, acc, stack, context, line, offset)
    end
  end

  defp template__183(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__181(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__184(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__182(rest, [], stack, context, line, offset)
  end

  defp template__185(rest, acc, stack, context, line, offset) do
    template__186(rest, [], [acc | stack], context, line, offset)
  end

  defp template__186(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__187(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__186(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__184(rest, acc, stack, context, line, offset)
  end

  defp template__187(rest, acc, stack, context, line, offset) do
    template__188(rest, [], [acc | stack], context, line, offset)
  end

  defp template__188(rest, acc, stack, context, line, offset) do
    template__189(rest, [], [acc | stack], context, line, offset)
  end

  defp template__189(rest, acc, stack, context, line, offset) do
    template__190(rest, [], [acc | stack], context, line, offset)
  end

  defp template__190(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__191(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__190(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__184(rest, acc, stack, context, line, offset)
  end

  defp template__191(rest, acc, stack, context, line, offset) do
    template__193(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__193(rest, acc, stack, context, line, offset) do
    template__199(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__195(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__196(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__195(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__192(rest, acc, stack, context, line, offset)
  end

  defp template__196(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__192(rest, acc, stack, context, line, offset)
  end

  defp template__196(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__192(rest, acc, stack, context, line, offset)
  end

  defp template__196(rest, acc, stack, context, line, offset) do
    template__197(rest, acc, stack, context, line, offset)
  end

  defp template__197(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__194(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__198(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__195(rest, [], stack, context, line, offset)
  end

  defp template__199(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__200(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__199(rest, acc, stack, context, line, offset) do
    template__198(rest, acc, stack, context, line, offset)
  end

  defp template__200(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__194(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__192(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__201(rest, acc, stack, context, line, offset)
  end

  defp template__194(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__193(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__201(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__202(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__201(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__202(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__202(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__203(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__203(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__204(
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

  defp template__204(rest, acc, stack, context, line, offset) do
    template__205(rest, [], [acc | stack], context, line, offset)
  end

  defp template__205(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__207(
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

  defp template__205(rest, acc, stack, context, line, offset) do
    template__206(rest, acc, stack, context, line, offset)
  end

  defp template__207(rest, acc, stack, context, line, offset) do
    template__205(rest, acc, stack, context, line, offset)
  end

  defp template__206(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__208(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__208(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__209(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__208(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__184(rest, acc, stack, context, line, offset)
  end

  defp template__209(rest, acc, stack, context, line, offset) do
    template__210(rest, [], [acc | stack], context, line, offset)
  end

  defp template__210(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__212(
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

  defp template__210(rest, acc, stack, context, line, offset) do
    template__211(rest, acc, stack, context, line, offset)
  end

  defp template__212(rest, acc, stack, context, line, offset) do
    template__210(rest, acc, stack, context, line, offset)
  end

  defp template__211(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__213(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__213(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__214(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__184(rest, acc, stack, context, line, offset)
    end
  end

  defp template__214(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__215(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__215(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__216(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__216(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__181(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__170(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__217(rest, acc, stack, context, line, offset)
  end

  defp template__181(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__171(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__217(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__121(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__121(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__218(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__218(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__219(rest, [filter: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__91(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__220(rest, acc, stack, context, line, offset)
  end

  defp template__219(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__92(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__220(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__85(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__85(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__221(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__221(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__222(
      rest,
      [expression: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__222(rest, acc, stack, context, line, offset) do
    template__223(rest, [], [acc | stack], context, line, offset)
  end

  defp template__223(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__225(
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

  defp template__223(rest, acc, stack, context, line, offset) do
    template__224(rest, acc, stack, context, line, offset)
  end

  defp template__225(rest, acc, stack, context, line, offset) do
    template__223(rest, acc, stack, context, line, offset)
  end

  defp template__224(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__226(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__226(rest, acc, stack, context, line, offset) do
    template__227(rest, [], [acc | stack], context, line, offset)
  end

  defp template__227(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__228(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__227(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__228(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__228(<<"}}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__229(rest, ["}}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__228(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__69(rest, acc, stack, context, line, offset)
  end

  defp template__229(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__230(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__230(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__231(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__231(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__232(rest, [object: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__232(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__233(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__70(rest, [], stack, context, line, offset)
  end

  defp template__234(rest, acc, stack, context, line, offset) do
    template__235(rest, [], [acc | stack], context, line, offset)
  end

  defp template__235(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__236(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__235(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__233(rest, acc, stack, context, line, offset)
  end

  defp template__236(rest, acc, stack, context, line, offset) do
    template__237(rest, [], [acc | stack], context, line, offset)
  end

  defp template__237(rest, acc, stack, context, line, offset) do
    template__238(rest, [], [acc | stack], context, line, offset)
  end

  defp template__238(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__239(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__238(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__233(rest, acc, stack, context, line, offset)
  end

  defp template__239(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__240(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__239(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__240(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__240(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__241(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__241(rest, acc, stack, context, line, offset) do
    template__242(rest, [], [acc | stack], context, line, offset)
  end

  defp template__242(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__244(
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

  defp template__242(rest, acc, stack, context, line, offset) do
    template__243(rest, acc, stack, context, line, offset)
  end

  defp template__244(rest, acc, stack, context, line, offset) do
    template__242(rest, acc, stack, context, line, offset)
  end

  defp template__243(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__245(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__245(rest, acc, stack, context, line, offset) do
    template__246(rest, [], [acc | stack], context, line, offset)
  end

  defp template__246(rest, acc, stack, context, line, offset) do
    template__247(rest, [], [acc | stack], context, line, offset)
  end

  defp template__247(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__248(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__247(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__233(rest, acc, stack, context, line, offset)
  end

  defp template__248(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__250(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__248(rest, acc, stack, context, line, offset) do
    template__249(rest, acc, stack, context, line, offset)
  end

  defp template__250(rest, acc, stack, context, line, offset) do
    template__248(rest, acc, stack, context, line, offset)
  end

  defp template__249(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__251(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__251(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__252(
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

  defp template__252(rest, acc, stack, context, line, offset) do
    template__253(rest, [], [acc | stack], context, line, offset)
  end

  defp template__253(rest, acc, stack, context, line, offset) do
    template__255(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__255(rest, acc, stack, context, line, offset) do
    template__256(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__256(rest, acc, stack, context, line, offset) do
    template__258(rest, [], [acc | stack], context, line, offset)
  end

  defp template__258(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__259(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__258(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__259(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp template__259(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__260(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__259(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__257(rest, acc, stack, context, line, offset)
  end

  defp template__260(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__261(rest, acc, stack, context, line, offset)
  end

  defp template__261(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__254(rest, acc, stack, context, line, offset)
  end

  defp template__257(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__262(rest, acc, stack, context, line, offset)
  end

  defp template__262(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__263(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__262(rest, acc, stack, context, line, offset) do
    template__254(rest, acc, stack, context, line, offset)
  end

  defp template__254(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__264(rest, acc, stack, context, line, offset)
  end

  defp template__263(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__255(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__264(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__265(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__265(rest, acc, stack, context, line, offset) do
    template__266(rest, [], [acc | stack], context, line, offset)
  end

  defp template__266(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__267(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__266(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__267(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__267(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__268(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__267(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__233(rest, acc, stack, context, line, offset)
  end

  defp template__268(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__269(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__269(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__270(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__270(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__271(
      rest,
      [other_tag: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__271(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__272(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__234(rest, [], stack, context, line, offset)
  end

  defp template__273(rest, acc, stack, context, line, offset) do
    template__274(rest, [], [acc | stack], context, line, offset)
  end

  defp template__274(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__275(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__274(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__275(rest, acc, stack, context, line, offset) do
    template__276(rest, [], [acc | stack], context, line, offset)
  end

  defp template__276(rest, acc, stack, context, line, offset) do
    template__277(rest, [], [acc | stack], context, line, offset)
  end

  defp template__277(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__278(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__277(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__278(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__279(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__278(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__279(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__279(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__280(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__280(rest, acc, stack, context, line, offset) do
    template__281(rest, [], [acc | stack], context, line, offset)
  end

  defp template__281(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__283(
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

  defp template__281(rest, acc, stack, context, line, offset) do
    template__282(rest, acc, stack, context, line, offset)
  end

  defp template__283(rest, acc, stack, context, line, offset) do
    template__281(rest, acc, stack, context, line, offset)
  end

  defp template__282(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__284(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__284(rest, acc, stack, context, line, offset) do
    template__1188(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__286(rest, acc, stack, context, line, offset) do
    template__287(rest, [], [acc | stack], context, line, offset)
  end

  defp template__287(rest, acc, stack, context, line, offset) do
    template__419(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__289(<<"continue", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__290(rest, ["continue"] ++ acc, stack, context, comb__line, comb__offset + 8)
  end

  defp template__289(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, _, _, acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__290(rest, acc, stack, context, line, offset) do
    template__291(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__291(rest, acc, stack, context, line, offset) do
    template__298(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__294(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__295(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__294(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__292(rest, acc, stack, context, line, offset)
  end

  defp template__295(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__292(rest, acc, stack, context, line, offset)
  end

  defp template__295(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__292(rest, acc, stack, context, line, offset)
  end

  defp template__295(rest, acc, stack, context, line, offset) do
    template__296(rest, acc, stack, context, line, offset)
  end

  defp template__296(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__293(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__297(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__294(rest, [], stack, context, line, offset)
  end

  defp template__298(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__299(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__298(rest, acc, stack, context, line, offset) do
    template__297(rest, acc, stack, context, line, offset)
  end

  defp template__299(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__293(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__293(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, _, _, _, _, acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__292(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__300(rest, acc, stack, context, line, offset)
  end

  defp template__300(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__301(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__289(rest, [], stack, context, line, offset)
  end

  defp template__302(<<"break", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__303(rest, ["break"] ++ acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__302(rest, acc, stack, context, line, offset) do
    template__301(rest, acc, stack, context, line, offset)
  end

  defp template__303(rest, acc, stack, context, line, offset) do
    template__304(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__304(rest, acc, stack, context, line, offset) do
    template__311(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__307(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__308(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__307(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__305(rest, acc, stack, context, line, offset)
  end

  defp template__308(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__305(rest, acc, stack, context, line, offset)
  end

  defp template__308(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__305(rest, acc, stack, context, line, offset)
  end

  defp template__308(rest, acc, stack, context, line, offset) do
    template__309(rest, acc, stack, context, line, offset)
  end

  defp template__309(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__306(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__310(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__307(rest, [], stack, context, line, offset)
  end

  defp template__311(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__312(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__311(rest, acc, stack, context, line, offset) do
    template__310(rest, acc, stack, context, line, offset)
  end

  defp template__312(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__306(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__306(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__301(rest, acc, stack, context, line, offset)
  end

  defp template__305(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__313(rest, acc, stack, context, line, offset)
  end

  defp template__313(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__314(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__302(rest, [], stack, context, line, offset)
  end

  defp template__315(
         <<"endifchanged", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    template__316(rest, ["endifchanged"] ++ acc, stack, context, comb__line, comb__offset + 12)
  end

  defp template__315(rest, acc, stack, context, line, offset) do
    template__314(rest, acc, stack, context, line, offset)
  end

  defp template__316(rest, acc, stack, context, line, offset) do
    template__317(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__317(rest, acc, stack, context, line, offset) do
    template__324(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__320(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__321(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__320(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__318(rest, acc, stack, context, line, offset)
  end

  defp template__321(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__318(rest, acc, stack, context, line, offset)
  end

  defp template__321(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__318(rest, acc, stack, context, line, offset)
  end

  defp template__321(rest, acc, stack, context, line, offset) do
    template__322(rest, acc, stack, context, line, offset)
  end

  defp template__322(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__319(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__323(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__320(rest, [], stack, context, line, offset)
  end

  defp template__324(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__325(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__324(rest, acc, stack, context, line, offset) do
    template__323(rest, acc, stack, context, line, offset)
  end

  defp template__325(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__319(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__319(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__314(rest, acc, stack, context, line, offset)
  end

  defp template__318(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__326(rest, acc, stack, context, line, offset)
  end

  defp template__326(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__327(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__315(rest, [], stack, context, line, offset)
  end

  defp template__328(<<"ifchanged", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__329(rest, ["ifchanged"] ++ acc, stack, context, comb__line, comb__offset + 9)
  end

  defp template__328(rest, acc, stack, context, line, offset) do
    template__327(rest, acc, stack, context, line, offset)
  end

  defp template__329(rest, acc, stack, context, line, offset) do
    template__330(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__330(rest, acc, stack, context, line, offset) do
    template__337(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__333(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__334(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__333(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__331(rest, acc, stack, context, line, offset)
  end

  defp template__334(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__331(rest, acc, stack, context, line, offset)
  end

  defp template__334(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__331(rest, acc, stack, context, line, offset)
  end

  defp template__334(rest, acc, stack, context, line, offset) do
    template__335(rest, acc, stack, context, line, offset)
  end

  defp template__335(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__332(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__336(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__333(rest, [], stack, context, line, offset)
  end

  defp template__337(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__338(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__337(rest, acc, stack, context, line, offset) do
    template__336(rest, acc, stack, context, line, offset)
  end

  defp template__338(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__332(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__332(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__327(rest, acc, stack, context, line, offset)
  end

  defp template__331(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__339(rest, acc, stack, context, line, offset)
  end

  defp template__339(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__340(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__328(rest, [], stack, context, line, offset)
  end

  defp template__341(
         <<"endcapture", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    template__342(rest, ["endcapture"] ++ acc, stack, context, comb__line, comb__offset + 10)
  end

  defp template__341(rest, acc, stack, context, line, offset) do
    template__340(rest, acc, stack, context, line, offset)
  end

  defp template__342(rest, acc, stack, context, line, offset) do
    template__343(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__343(rest, acc, stack, context, line, offset) do
    template__350(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__346(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__347(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__346(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__344(rest, acc, stack, context, line, offset)
  end

  defp template__347(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__344(rest, acc, stack, context, line, offset)
  end

  defp template__347(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__344(rest, acc, stack, context, line, offset)
  end

  defp template__347(rest, acc, stack, context, line, offset) do
    template__348(rest, acc, stack, context, line, offset)
  end

  defp template__348(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__345(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__349(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__346(rest, [], stack, context, line, offset)
  end

  defp template__350(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__351(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__350(rest, acc, stack, context, line, offset) do
    template__349(rest, acc, stack, context, line, offset)
  end

  defp template__351(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__345(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__345(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__340(rest, acc, stack, context, line, offset)
  end

  defp template__344(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__352(rest, acc, stack, context, line, offset)
  end

  defp template__352(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__353(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__341(rest, [], stack, context, line, offset)
  end

  defp template__354(
         <<"endtablerow", rest::binary>>,
         acc,
         stack,
         context,
         comb__line,
         comb__offset
       ) do
    template__355(rest, ["endtablerow"] ++ acc, stack, context, comb__line, comb__offset + 11)
  end

  defp template__354(rest, acc, stack, context, line, offset) do
    template__353(rest, acc, stack, context, line, offset)
  end

  defp template__355(rest, acc, stack, context, line, offset) do
    template__356(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__356(rest, acc, stack, context, line, offset) do
    template__363(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__359(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__360(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__359(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__357(rest, acc, stack, context, line, offset)
  end

  defp template__360(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__357(rest, acc, stack, context, line, offset)
  end

  defp template__360(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__357(rest, acc, stack, context, line, offset)
  end

  defp template__360(rest, acc, stack, context, line, offset) do
    template__361(rest, acc, stack, context, line, offset)
  end

  defp template__361(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__358(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__362(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__359(rest, [], stack, context, line, offset)
  end

  defp template__363(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__364(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__363(rest, acc, stack, context, line, offset) do
    template__362(rest, acc, stack, context, line, offset)
  end

  defp template__364(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__358(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__358(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__353(rest, acc, stack, context, line, offset)
  end

  defp template__357(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__365(rest, acc, stack, context, line, offset)
  end

  defp template__365(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__366(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__354(rest, [], stack, context, line, offset)
  end

  defp template__367(<<"endfor", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__368(rest, ["endfor"] ++ acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__367(rest, acc, stack, context, line, offset) do
    template__366(rest, acc, stack, context, line, offset)
  end

  defp template__368(rest, acc, stack, context, line, offset) do
    template__369(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__369(rest, acc, stack, context, line, offset) do
    template__376(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__372(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__373(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__372(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__370(rest, acc, stack, context, line, offset)
  end

  defp template__373(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__370(rest, acc, stack, context, line, offset)
  end

  defp template__373(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__370(rest, acc, stack, context, line, offset)
  end

  defp template__373(rest, acc, stack, context, line, offset) do
    template__374(rest, acc, stack, context, line, offset)
  end

  defp template__374(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__371(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__375(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__372(rest, [], stack, context, line, offset)
  end

  defp template__376(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__377(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__376(rest, acc, stack, context, line, offset) do
    template__375(rest, acc, stack, context, line, offset)
  end

  defp template__377(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__371(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__371(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__366(rest, acc, stack, context, line, offset)
  end

  defp template__370(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__378(rest, acc, stack, context, line, offset)
  end

  defp template__378(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__379(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__367(rest, [], stack, context, line, offset)
  end

  defp template__380(<<"endcase", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__381(rest, ["endcase"] ++ acc, stack, context, comb__line, comb__offset + 7)
  end

  defp template__380(rest, acc, stack, context, line, offset) do
    template__379(rest, acc, stack, context, line, offset)
  end

  defp template__381(rest, acc, stack, context, line, offset) do
    template__382(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__382(rest, acc, stack, context, line, offset) do
    template__389(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__385(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__386(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__385(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__383(rest, acc, stack, context, line, offset)
  end

  defp template__386(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__383(rest, acc, stack, context, line, offset)
  end

  defp template__386(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__383(rest, acc, stack, context, line, offset)
  end

  defp template__386(rest, acc, stack, context, line, offset) do
    template__387(rest, acc, stack, context, line, offset)
  end

  defp template__387(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__384(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__388(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__385(rest, [], stack, context, line, offset)
  end

  defp template__389(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__390(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__389(rest, acc, stack, context, line, offset) do
    template__388(rest, acc, stack, context, line, offset)
  end

  defp template__390(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__384(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__384(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__379(rest, acc, stack, context, line, offset)
  end

  defp template__383(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__391(rest, acc, stack, context, line, offset)
  end

  defp template__391(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__392(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__380(rest, [], stack, context, line, offset)
  end

  defp template__393(<<"endunless", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__394(rest, ["endunless"] ++ acc, stack, context, comb__line, comb__offset + 9)
  end

  defp template__393(rest, acc, stack, context, line, offset) do
    template__392(rest, acc, stack, context, line, offset)
  end

  defp template__394(rest, acc, stack, context, line, offset) do
    template__395(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__395(rest, acc, stack, context, line, offset) do
    template__402(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__398(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__399(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__398(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__396(rest, acc, stack, context, line, offset)
  end

  defp template__399(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__396(rest, acc, stack, context, line, offset)
  end

  defp template__399(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__396(rest, acc, stack, context, line, offset)
  end

  defp template__399(rest, acc, stack, context, line, offset) do
    template__400(rest, acc, stack, context, line, offset)
  end

  defp template__400(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__397(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__401(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__398(rest, [], stack, context, line, offset)
  end

  defp template__402(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__403(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__402(rest, acc, stack, context, line, offset) do
    template__401(rest, acc, stack, context, line, offset)
  end

  defp template__403(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__397(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__397(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__392(rest, acc, stack, context, line, offset)
  end

  defp template__396(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__404(rest, acc, stack, context, line, offset)
  end

  defp template__404(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__405(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__393(rest, [], stack, context, line, offset)
  end

  defp template__406(<<"endif", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__407(rest, ["endif"] ++ acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__406(rest, acc, stack, context, line, offset) do
    template__405(rest, acc, stack, context, line, offset)
  end

  defp template__407(rest, acc, stack, context, line, offset) do
    template__408(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__408(rest, acc, stack, context, line, offset) do
    template__415(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__411(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__412(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__411(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__409(rest, acc, stack, context, line, offset)
  end

  defp template__412(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__409(rest, acc, stack, context, line, offset)
  end

  defp template__412(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__409(rest, acc, stack, context, line, offset)
  end

  defp template__412(rest, acc, stack, context, line, offset) do
    template__413(rest, acc, stack, context, line, offset)
  end

  defp template__413(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__410(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__414(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__411(rest, [], stack, context, line, offset)
  end

  defp template__415(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__416(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__415(rest, acc, stack, context, line, offset) do
    template__414(rest, acc, stack, context, line, offset)
  end

  defp template__416(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__410(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__410(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__405(rest, acc, stack, context, line, offset)
  end

  defp template__409(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__417(rest, acc, stack, context, line, offset)
  end

  defp template__417(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__418(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__406(rest, [], stack, context, line, offset)
  end

  defp template__419(<<"else", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__420(rest, ["else"] ++ acc, stack, context, comb__line, comb__offset + 4)
  end

  defp template__419(rest, acc, stack, context, line, offset) do
    template__418(rest, acc, stack, context, line, offset)
  end

  defp template__420(rest, acc, stack, context, line, offset) do
    template__421(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__421(rest, acc, stack, context, line, offset) do
    template__428(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__424(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__425(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__424(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__422(rest, acc, stack, context, line, offset)
  end

  defp template__425(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__422(rest, acc, stack, context, line, offset)
  end

  defp template__425(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__422(rest, acc, stack, context, line, offset)
  end

  defp template__425(rest, acc, stack, context, line, offset) do
    template__426(rest, acc, stack, context, line, offset)
  end

  defp template__426(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__423(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__427(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__424(rest, [], stack, context, line, offset)
  end

  defp template__428(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__429(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__428(rest, acc, stack, context, line, offset) do
    template__427(rest, acc, stack, context, line, offset)
  end

  defp template__429(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__423(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__423(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__418(rest, acc, stack, context, line, offset)
  end

  defp template__422(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__430(rest, acc, stack, context, line, offset)
  end

  defp template__430(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__288(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__288(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__431(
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

  defp template__431(rest, acc, stack, context, line, offset) do
    template__432(rest, [], [acc | stack], context, line, offset)
  end

  defp template__432(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__434(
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

  defp template__432(rest, acc, stack, context, line, offset) do
    template__433(rest, acc, stack, context, line, offset)
  end

  defp template__434(rest, acc, stack, context, line, offset) do
    template__432(rest, acc, stack, context, line, offset)
  end

  defp template__433(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__435(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__435(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__436(rest, [markup: []] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__435(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__436(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__437(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__286(rest, [], stack, context, line, offset)
  end

  defp template__438(rest, acc, stack, context, line, offset) do
    template__439(rest, [], [acc | stack], context, line, offset)
  end

  defp template__439(<<"cycle", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__440(rest, ["cycle"] ++ acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__439(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__437(rest, acc, stack, context, line, offset)
  end

  defp template__440(rest, acc, stack, context, line, offset) do
    template__441(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__441(rest, acc, stack, context, line, offset) do
    template__448(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__444(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__445(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__444(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__442(rest, acc, stack, context, line, offset)
  end

  defp template__445(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__442(rest, acc, stack, context, line, offset)
  end

  defp template__445(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__442(rest, acc, stack, context, line, offset)
  end

  defp template__445(rest, acc, stack, context, line, offset) do
    template__446(rest, acc, stack, context, line, offset)
  end

  defp template__446(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__443(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__447(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__444(rest, [], stack, context, line, offset)
  end

  defp template__448(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__449(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__448(rest, acc, stack, context, line, offset) do
    template__447(rest, acc, stack, context, line, offset)
  end

  defp template__449(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__443(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__443(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__437(rest, acc, stack, context, line, offset)
  end

  defp template__442(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__450(rest, acc, stack, context, line, offset)
  end

  defp template__450(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__451(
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

  defp template__451(rest, acc, stack, context, line, offset) do
    template__452(rest, [], [acc | stack], context, line, offset)
  end

  defp template__452(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__454(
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

  defp template__452(rest, acc, stack, context, line, offset) do
    template__453(rest, acc, stack, context, line, offset)
  end

  defp template__454(rest, acc, stack, context, line, offset) do
    template__452(rest, acc, stack, context, line, offset)
  end

  defp template__453(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__455(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__455(rest, acc, stack, context, line, offset) do
    template__456(rest, [], [acc | stack], context, line, offset)
  end

  defp template__456(rest, acc, stack, context, line, offset) do
    template__460(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__458(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__457(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__459(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__458(rest, [], stack, context, line, offset)
  end

  defp template__460(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__461(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__459(rest, acc, stack, context, line, offset)
    end
  end

  defp template__461(rest, acc, stack, context, line, offset) do
    template__462(rest, [], [acc | stack], context, line, offset)
  end

  defp template__462(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__464(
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

  defp template__462(rest, acc, stack, context, line, offset) do
    template__463(rest, acc, stack, context, line, offset)
  end

  defp template__464(rest, acc, stack, context, line, offset) do
    template__462(rest, acc, stack, context, line, offset)
  end

  defp template__463(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__465(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__465(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__466(rest, [":"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__465(rest, acc, stack, context, line, offset) do
    template__459(rest, acc, stack, context, line, offset)
  end

  defp template__466(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__457(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__457(rest, acc, stack, context, line, offset) do
    template__467(rest, [], [acc | stack], context, line, offset)
  end

  defp template__467(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__469(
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

  defp template__467(rest, acc, stack, context, line, offset) do
    template__468(rest, acc, stack, context, line, offset)
  end

  defp template__469(rest, acc, stack, context, line, offset) do
    template__467(rest, acc, stack, context, line, offset)
  end

  defp template__468(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__470(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__470(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__471(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__437(rest, acc, stack, context, line, offset)
    end
  end

  defp template__471(rest, acc, stack, context, line, offset) do
    template__473(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__473(rest, acc, stack, context, line, offset) do
    template__474(rest, [], [acc | stack], context, line, offset)
  end

  defp template__474(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__476(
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

  defp template__474(rest, acc, stack, context, line, offset) do
    template__475(rest, acc, stack, context, line, offset)
  end

  defp template__476(rest, acc, stack, context, line, offset) do
    template__474(rest, acc, stack, context, line, offset)
  end

  defp template__475(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__477(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__477(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__478(rest, [","] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__477(rest, acc, stack, context, line, offset) do
    template__472(rest, acc, stack, context, line, offset)
  end

  defp template__478(rest, acc, stack, context, line, offset) do
    template__479(rest, [], [acc | stack], context, line, offset)
  end

  defp template__479(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__481(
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

  defp template__479(rest, acc, stack, context, line, offset) do
    template__480(rest, acc, stack, context, line, offset)
  end

  defp template__481(rest, acc, stack, context, line, offset) do
    template__479(rest, acc, stack, context, line, offset)
  end

  defp template__480(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__482(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__482(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__483(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__472(rest, acc, stack, context, line, offset)
    end
  end

  defp template__472(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__484(rest, acc, stack, context, line, offset)
  end

  defp template__483(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__473(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__484(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__485(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__485(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__486(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__438(rest, [], stack, context, line, offset)
  end

  defp template__487(rest, acc, stack, context, line, offset) do
    template__488(rest, [], [acc | stack], context, line, offset)
  end

  defp template__488(<<"echo", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__489(rest, ["echo"] ++ acc, stack, context, comb__line, comb__offset + 4)
  end

  defp template__488(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__486(rest, acc, stack, context, line, offset)
  end

  defp template__489(rest, acc, stack, context, line, offset) do
    template__490(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__490(rest, acc, stack, context, line, offset) do
    template__497(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__493(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__494(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__493(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__491(rest, acc, stack, context, line, offset)
  end

  defp template__494(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__491(rest, acc, stack, context, line, offset)
  end

  defp template__494(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__491(rest, acc, stack, context, line, offset)
  end

  defp template__494(rest, acc, stack, context, line, offset) do
    template__495(rest, acc, stack, context, line, offset)
  end

  defp template__495(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__492(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__496(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__493(rest, [], stack, context, line, offset)
  end

  defp template__497(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__498(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__497(rest, acc, stack, context, line, offset) do
    template__496(rest, acc, stack, context, line, offset)
  end

  defp template__498(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__492(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__492(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__486(rest, acc, stack, context, line, offset)
  end

  defp template__491(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__499(rest, acc, stack, context, line, offset)
  end

  defp template__499(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__500(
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

  defp template__500(rest, acc, stack, context, line, offset) do
    template__501(rest, [], [acc | stack], context, line, offset)
  end

  defp template__501(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__503(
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

  defp template__501(rest, acc, stack, context, line, offset) do
    template__502(rest, acc, stack, context, line, offset)
  end

  defp template__503(rest, acc, stack, context, line, offset) do
    template__501(rest, acc, stack, context, line, offset)
  end

  defp template__502(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__504(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__504(rest, acc, stack, context, line, offset) do
    template__505(rest, [], [acc | stack], context, line, offset)
  end

  defp template__505(rest, acc, stack, context, line, offset) do
    template__506(rest, [], [acc | stack], context, line, offset)
  end

  defp template__506(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__507(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__506(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__486(rest, acc, stack, context, line, offset)
  end

  defp template__507(rest, acc, stack, context, line, offset) do
    template__508(rest, [], [acc | stack], context, line, offset)
  end

  defp template__508(rest, acc, stack, context, line, offset) do
    template__513(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__510(<<"-}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__511(rest, acc, stack, context, line, offset)
  end

  defp template__510(<<"}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__511(rest, acc, stack, context, line, offset)
  end

  defp template__510(<<"-%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__511(rest, acc, stack, context, line, offset)
  end

  defp template__510(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__511(rest, acc, stack, context, line, offset)
  end

  defp template__510(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    template__486(rest, acc, stack, context, line, offset)
  end

  defp template__511(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__509(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__512(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__510(rest, [], stack, context, line, offset)
  end

  defp template__513(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__514(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__512(rest, acc, stack, context, line, offset)
    end
  end

  defp template__514(rest, acc, stack, context, line, offset) do
    template__516(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__516(rest, acc, stack, context, line, offset) do
    template__517(rest, [], [acc | stack], context, line, offset)
  end

  defp template__517(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__519(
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

  defp template__517(rest, acc, stack, context, line, offset) do
    template__518(rest, acc, stack, context, line, offset)
  end

  defp template__519(rest, acc, stack, context, line, offset) do
    template__517(rest, acc, stack, context, line, offset)
  end

  defp template__518(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__520(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__520(<<"|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__521(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__520(rest, acc, stack, context, line, offset) do
    template__515(rest, acc, stack, context, line, offset)
  end

  defp template__521(rest, acc, stack, context, line, offset) do
    template__522(rest, [], [acc | stack], context, line, offset)
  end

  defp template__522(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__524(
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

  defp template__522(rest, acc, stack, context, line, offset) do
    template__523(rest, acc, stack, context, line, offset)
  end

  defp template__524(rest, acc, stack, context, line, offset) do
    template__522(rest, acc, stack, context, line, offset)
  end

  defp template__523(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__525(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__525(rest, acc, stack, context, line, offset) do
    template__526(rest, [], [acc | stack], context, line, offset)
  end

  defp template__526(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__527(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__526(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__515(rest, acc, stack, context, line, offset)
  end

  defp template__527(rest, acc, stack, context, line, offset) do
    template__528(rest, [], [acc | stack], context, line, offset)
  end

  defp template__528(rest, acc, stack, context, line, offset) do
    template__529(rest, [], [acc | stack], context, line, offset)
  end

  defp template__529(rest, acc, stack, context, line, offset) do
    template__530(rest, [], [acc | stack], context, line, offset)
  end

  defp template__530(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__531(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__530(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__515(rest, acc, stack, context, line, offset)
  end

  defp template__531(rest, acc, stack, context, line, offset) do
    template__533(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__533(rest, acc, stack, context, line, offset) do
    template__539(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__535(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__536(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__535(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__532(rest, acc, stack, context, line, offset)
  end

  defp template__536(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__532(rest, acc, stack, context, line, offset)
  end

  defp template__536(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__532(rest, acc, stack, context, line, offset)
  end

  defp template__536(rest, acc, stack, context, line, offset) do
    template__537(rest, acc, stack, context, line, offset)
  end

  defp template__537(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__534(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__538(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__535(rest, [], stack, context, line, offset)
  end

  defp template__539(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__540(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__539(rest, acc, stack, context, line, offset) do
    template__538(rest, acc, stack, context, line, offset)
  end

  defp template__540(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__534(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__532(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__541(rest, acc, stack, context, line, offset)
  end

  defp template__534(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__533(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__541(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__542(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__541(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__542(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__542(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__543(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__543(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__544(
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

  defp template__544(rest, acc, stack, context, line, offset) do
    template__548(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__546(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__545(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__547(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__546(rest, [], stack, context, line, offset)
  end

  defp template__548(rest, acc, stack, context, line, offset) do
    template__549(rest, [], [acc | stack], context, line, offset)
  end

  defp template__549(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__551(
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

  defp template__549(rest, acc, stack, context, line, offset) do
    template__550(rest, acc, stack, context, line, offset)
  end

  defp template__551(rest, acc, stack, context, line, offset) do
    template__549(rest, acc, stack, context, line, offset)
  end

  defp template__550(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__552(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__552(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__553(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__552(rest, acc, stack, context, line, offset) do
    template__547(rest, acc, stack, context, line, offset)
  end

  defp template__553(rest, acc, stack, context, line, offset) do
    template__554(rest, [], [acc | stack], context, line, offset)
  end

  defp template__554(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__556(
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

  defp template__554(rest, acc, stack, context, line, offset) do
    template__555(rest, acc, stack, context, line, offset)
  end

  defp template__556(rest, acc, stack, context, line, offset) do
    template__554(rest, acc, stack, context, line, offset)
  end

  defp template__555(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__557(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__557(rest, acc, stack, context, line, offset) do
    template__562(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__559(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__560(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__547(rest, acc, stack, context, line, offset)
    end
  end

  defp template__560(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__558(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__561(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__559(rest, [], stack, context, line, offset)
  end

  defp template__562(rest, acc, stack, context, line, offset) do
    template__563(rest, [], [acc | stack], context, line, offset)
  end

  defp template__563(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__564(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__563(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__561(rest, acc, stack, context, line, offset)
  end

  defp template__564(rest, acc, stack, context, line, offset) do
    template__565(rest, [], [acc | stack], context, line, offset)
  end

  defp template__565(rest, acc, stack, context, line, offset) do
    template__566(rest, [], [acc | stack], context, line, offset)
  end

  defp template__566(rest, acc, stack, context, line, offset) do
    template__567(rest, [], [acc | stack], context, line, offset)
  end

  defp template__567(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__568(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__567(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__561(rest, acc, stack, context, line, offset)
  end

  defp template__568(rest, acc, stack, context, line, offset) do
    template__570(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__570(rest, acc, stack, context, line, offset) do
    template__576(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__572(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__573(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__572(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__569(rest, acc, stack, context, line, offset)
  end

  defp template__573(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__569(rest, acc, stack, context, line, offset)
  end

  defp template__573(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__569(rest, acc, stack, context, line, offset)
  end

  defp template__573(rest, acc, stack, context, line, offset) do
    template__574(rest, acc, stack, context, line, offset)
  end

  defp template__574(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__571(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__575(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__572(rest, [], stack, context, line, offset)
  end

  defp template__576(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__577(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__576(rest, acc, stack, context, line, offset) do
    template__575(rest, acc, stack, context, line, offset)
  end

  defp template__577(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__571(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__569(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__578(rest, acc, stack, context, line, offset)
  end

  defp template__571(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__570(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__578(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__579(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__578(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__579(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__579(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__580(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__580(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__581(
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

  defp template__581(rest, acc, stack, context, line, offset) do
    template__582(rest, [], [acc | stack], context, line, offset)
  end

  defp template__582(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__584(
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

  defp template__582(rest, acc, stack, context, line, offset) do
    template__583(rest, acc, stack, context, line, offset)
  end

  defp template__584(rest, acc, stack, context, line, offset) do
    template__582(rest, acc, stack, context, line, offset)
  end

  defp template__583(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__585(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__585(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__586(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__585(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__561(rest, acc, stack, context, line, offset)
  end

  defp template__586(rest, acc, stack, context, line, offset) do
    template__587(rest, [], [acc | stack], context, line, offset)
  end

  defp template__587(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__589(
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

  defp template__587(rest, acc, stack, context, line, offset) do
    template__588(rest, acc, stack, context, line, offset)
  end

  defp template__589(rest, acc, stack, context, line, offset) do
    template__587(rest, acc, stack, context, line, offset)
  end

  defp template__588(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__590(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__590(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__591(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__561(rest, acc, stack, context, line, offset)
    end
  end

  defp template__591(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__592(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__592(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__593(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__593(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__558(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__558(rest, acc, stack, context, line, offset) do
    template__595(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__595(rest, acc, stack, context, line, offset) do
    template__596(rest, [], [acc | stack], context, line, offset)
  end

  defp template__596(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__598(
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

  defp template__596(rest, acc, stack, context, line, offset) do
    template__597(rest, acc, stack, context, line, offset)
  end

  defp template__598(rest, acc, stack, context, line, offset) do
    template__596(rest, acc, stack, context, line, offset)
  end

  defp template__597(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__599(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__599(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__600(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__599(rest, acc, stack, context, line, offset) do
    template__594(rest, acc, stack, context, line, offset)
  end

  defp template__600(rest, acc, stack, context, line, offset) do
    template__601(rest, [], [acc | stack], context, line, offset)
  end

  defp template__601(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__603(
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

  defp template__601(rest, acc, stack, context, line, offset) do
    template__602(rest, acc, stack, context, line, offset)
  end

  defp template__603(rest, acc, stack, context, line, offset) do
    template__601(rest, acc, stack, context, line, offset)
  end

  defp template__602(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__604(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__604(rest, acc, stack, context, line, offset) do
    template__609(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__606(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__607(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__594(rest, acc, stack, context, line, offset)
    end
  end

  defp template__607(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__605(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__608(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__606(rest, [], stack, context, line, offset)
  end

  defp template__609(rest, acc, stack, context, line, offset) do
    template__610(rest, [], [acc | stack], context, line, offset)
  end

  defp template__610(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__611(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__610(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__608(rest, acc, stack, context, line, offset)
  end

  defp template__611(rest, acc, stack, context, line, offset) do
    template__612(rest, [], [acc | stack], context, line, offset)
  end

  defp template__612(rest, acc, stack, context, line, offset) do
    template__613(rest, [], [acc | stack], context, line, offset)
  end

  defp template__613(rest, acc, stack, context, line, offset) do
    template__614(rest, [], [acc | stack], context, line, offset)
  end

  defp template__614(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__615(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__614(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__608(rest, acc, stack, context, line, offset)
  end

  defp template__615(rest, acc, stack, context, line, offset) do
    template__617(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__617(rest, acc, stack, context, line, offset) do
    template__623(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__619(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__620(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__619(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__616(rest, acc, stack, context, line, offset)
  end

  defp template__620(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__616(rest, acc, stack, context, line, offset)
  end

  defp template__620(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__616(rest, acc, stack, context, line, offset)
  end

  defp template__620(rest, acc, stack, context, line, offset) do
    template__621(rest, acc, stack, context, line, offset)
  end

  defp template__621(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__618(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__622(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__619(rest, [], stack, context, line, offset)
  end

  defp template__623(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__624(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__623(rest, acc, stack, context, line, offset) do
    template__622(rest, acc, stack, context, line, offset)
  end

  defp template__624(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__618(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__616(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__625(rest, acc, stack, context, line, offset)
  end

  defp template__618(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__617(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__625(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__626(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__625(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__626(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__626(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__627(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__627(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__628(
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

  defp template__628(rest, acc, stack, context, line, offset) do
    template__629(rest, [], [acc | stack], context, line, offset)
  end

  defp template__629(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__631(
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

  defp template__629(rest, acc, stack, context, line, offset) do
    template__630(rest, acc, stack, context, line, offset)
  end

  defp template__631(rest, acc, stack, context, line, offset) do
    template__629(rest, acc, stack, context, line, offset)
  end

  defp template__630(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__632(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__632(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__633(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__632(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__608(rest, acc, stack, context, line, offset)
  end

  defp template__633(rest, acc, stack, context, line, offset) do
    template__634(rest, [], [acc | stack], context, line, offset)
  end

  defp template__634(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__636(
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

  defp template__634(rest, acc, stack, context, line, offset) do
    template__635(rest, acc, stack, context, line, offset)
  end

  defp template__636(rest, acc, stack, context, line, offset) do
    template__634(rest, acc, stack, context, line, offset)
  end

  defp template__635(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__637(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__637(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__638(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__608(rest, acc, stack, context, line, offset)
    end
  end

  defp template__638(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__639(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__639(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__640(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__640(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__605(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__594(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__641(rest, acc, stack, context, line, offset)
  end

  defp template__605(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__595(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__641(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__545(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__545(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__642(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__642(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__643(rest, [filter: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__515(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__644(rest, acc, stack, context, line, offset)
  end

  defp template__643(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__516(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__644(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__509(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__509(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__645(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__645(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__646(
      rest,
      [expression: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__646(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__647(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__647(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__648(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__487(rest, [], stack, context, line, offset)
  end

  defp template__649(rest, acc, stack, context, line, offset) do
    template__650(rest, [], [acc | stack], context, line, offset)
  end

  defp template__650(rest, acc, stack, context, line, offset) do
    template__678(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__652(<<"decrement", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__653(rest, ["decrement"] ++ acc, stack, context, comb__line, comb__offset + 9)
  end

  defp template__652(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__648(rest, acc, stack, context, line, offset)
  end

  defp template__653(rest, acc, stack, context, line, offset) do
    template__654(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__654(rest, acc, stack, context, line, offset) do
    template__661(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__657(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__658(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__657(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__655(rest, acc, stack, context, line, offset)
  end

  defp template__658(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__655(rest, acc, stack, context, line, offset)
  end

  defp template__658(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__655(rest, acc, stack, context, line, offset)
  end

  defp template__658(rest, acc, stack, context, line, offset) do
    template__659(rest, acc, stack, context, line, offset)
  end

  defp template__659(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__656(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__660(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__657(rest, [], stack, context, line, offset)
  end

  defp template__661(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__662(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__661(rest, acc, stack, context, line, offset) do
    template__660(rest, acc, stack, context, line, offset)
  end

  defp template__662(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__656(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__656(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__648(rest, acc, stack, context, line, offset)
  end

  defp template__655(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__663(rest, acc, stack, context, line, offset)
  end

  defp template__663(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__651(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__664(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__652(rest, [], stack, context, line, offset)
  end

  defp template__665(<<"increment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__666(rest, ["increment"] ++ acc, stack, context, comb__line, comb__offset + 9)
  end

  defp template__665(rest, acc, stack, context, line, offset) do
    template__664(rest, acc, stack, context, line, offset)
  end

  defp template__666(rest, acc, stack, context, line, offset) do
    template__667(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__667(rest, acc, stack, context, line, offset) do
    template__674(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__670(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__671(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__670(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__668(rest, acc, stack, context, line, offset)
  end

  defp template__671(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__668(rest, acc, stack, context, line, offset)
  end

  defp template__671(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__668(rest, acc, stack, context, line, offset)
  end

  defp template__671(rest, acc, stack, context, line, offset) do
    template__672(rest, acc, stack, context, line, offset)
  end

  defp template__672(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__669(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__673(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__670(rest, [], stack, context, line, offset)
  end

  defp template__674(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__675(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__674(rest, acc, stack, context, line, offset) do
    template__673(rest, acc, stack, context, line, offset)
  end

  defp template__675(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__669(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__669(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__664(rest, acc, stack, context, line, offset)
  end

  defp template__668(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__676(rest, acc, stack, context, line, offset)
  end

  defp template__676(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__651(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__677(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__665(rest, [], stack, context, line, offset)
  end

  defp template__678(<<"capture", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__679(rest, ["capture"] ++ acc, stack, context, comb__line, comb__offset + 7)
  end

  defp template__678(rest, acc, stack, context, line, offset) do
    template__677(rest, acc, stack, context, line, offset)
  end

  defp template__679(rest, acc, stack, context, line, offset) do
    template__680(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__680(rest, acc, stack, context, line, offset) do
    template__687(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__683(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__684(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__683(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__681(rest, acc, stack, context, line, offset)
  end

  defp template__684(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__681(rest, acc, stack, context, line, offset)
  end

  defp template__684(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__681(rest, acc, stack, context, line, offset)
  end

  defp template__684(rest, acc, stack, context, line, offset) do
    template__685(rest, acc, stack, context, line, offset)
  end

  defp template__685(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__682(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__686(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__683(rest, [], stack, context, line, offset)
  end

  defp template__687(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__688(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__687(rest, acc, stack, context, line, offset) do
    template__686(rest, acc, stack, context, line, offset)
  end

  defp template__688(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__682(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__682(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__677(rest, acc, stack, context, line, offset)
  end

  defp template__681(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__689(rest, acc, stack, context, line, offset)
  end

  defp template__689(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__651(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__651(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__690(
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

  defp template__690(rest, acc, stack, context, line, offset) do
    template__691(rest, [], [acc | stack], context, line, offset)
  end

  defp template__691(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__693(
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

  defp template__691(rest, acc, stack, context, line, offset) do
    template__692(rest, acc, stack, context, line, offset)
  end

  defp template__693(rest, acc, stack, context, line, offset) do
    template__691(rest, acc, stack, context, line, offset)
  end

  defp template__692(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__694(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__694(rest, acc, stack, context, line, offset) do
    template__695(rest, [], [acc | stack], context, line, offset)
  end

  defp template__695(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__696(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__648(rest, acc, stack, context, line, offset)
    end
  end

  defp template__696(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__697(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__697(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__698(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__649(rest, [], stack, context, line, offset)
  end

  defp template__699(rest, acc, stack, context, line, offset) do
    template__700(rest, [], [acc | stack], context, line, offset)
  end

  defp template__700(<<"assign", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__701(rest, ["assign"] ++ acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__700(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__698(rest, acc, stack, context, line, offset)
  end

  defp template__701(rest, acc, stack, context, line, offset) do
    template__702(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__702(rest, acc, stack, context, line, offset) do
    template__709(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__705(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__706(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__705(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__703(rest, acc, stack, context, line, offset)
  end

  defp template__706(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__703(rest, acc, stack, context, line, offset)
  end

  defp template__706(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__703(rest, acc, stack, context, line, offset)
  end

  defp template__706(rest, acc, stack, context, line, offset) do
    template__707(rest, acc, stack, context, line, offset)
  end

  defp template__707(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__704(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__708(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__705(rest, [], stack, context, line, offset)
  end

  defp template__709(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__710(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__709(rest, acc, stack, context, line, offset) do
    template__708(rest, acc, stack, context, line, offset)
  end

  defp template__710(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__704(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__704(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__698(rest, acc, stack, context, line, offset)
  end

  defp template__703(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__711(rest, acc, stack, context, line, offset)
  end

  defp template__711(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__712(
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

  defp template__712(rest, acc, stack, context, line, offset) do
    template__713(rest, [], [acc | stack], context, line, offset)
  end

  defp template__713(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__715(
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

  defp template__713(rest, acc, stack, context, line, offset) do
    template__714(rest, acc, stack, context, line, offset)
  end

  defp template__715(rest, acc, stack, context, line, offset) do
    template__713(rest, acc, stack, context, line, offset)
  end

  defp template__714(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__716(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__716(rest, acc, stack, context, line, offset) do
    template__717(rest, [], [acc | stack], context, line, offset)
  end

  defp template__717(rest, acc, stack, context, line, offset) do
    case variable__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__718(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__698(rest, acc, stack, context, line, offset)
    end
  end

  defp template__718(rest, acc, stack, context, line, offset) do
    template__719(rest, [], [acc | stack], context, line, offset)
  end

  defp template__719(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__721(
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

  defp template__719(rest, acc, stack, context, line, offset) do
    template__720(rest, acc, stack, context, line, offset)
  end

  defp template__721(rest, acc, stack, context, line, offset) do
    template__719(rest, acc, stack, context, line, offset)
  end

  defp template__720(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__722(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__722(<<"=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__723(rest, ["="] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__722(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__698(rest, acc, stack, context, line, offset)
  end

  defp template__723(rest, acc, stack, context, line, offset) do
    template__724(rest, [], [acc | stack], context, line, offset)
  end

  defp template__724(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__726(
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

  defp template__724(rest, acc, stack, context, line, offset) do
    template__725(rest, acc, stack, context, line, offset)
  end

  defp template__726(rest, acc, stack, context, line, offset) do
    template__724(rest, acc, stack, context, line, offset)
  end

  defp template__725(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__727(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__727(rest, acc, stack, context, line, offset) do
    template__728(rest, [], [acc | stack], context, line, offset)
  end

  defp template__728(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__729(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__728(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__698(rest, acc, stack, context, line, offset)
  end

  defp template__729(rest, acc, stack, context, line, offset) do
    template__730(rest, [], [acc | stack], context, line, offset)
  end

  defp template__730(rest, acc, stack, context, line, offset) do
    template__735(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__732(<<"-}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__733(rest, acc, stack, context, line, offset)
  end

  defp template__732(<<"}}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__733(rest, acc, stack, context, line, offset)
  end

  defp template__732(<<"-%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__733(rest, acc, stack, context, line, offset)
  end

  defp template__732(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    template__733(rest, acc, stack, context, line, offset)
  end

  defp template__732(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    template__698(rest, acc, stack, context, line, offset)
  end

  defp template__733(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__731(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__734(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__732(rest, [], stack, context, line, offset)
  end

  defp template__735(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__736(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__734(rest, acc, stack, context, line, offset)
    end
  end

  defp template__736(rest, acc, stack, context, line, offset) do
    template__738(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__738(rest, acc, stack, context, line, offset) do
    template__739(rest, [], [acc | stack], context, line, offset)
  end

  defp template__739(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__741(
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

  defp template__739(rest, acc, stack, context, line, offset) do
    template__740(rest, acc, stack, context, line, offset)
  end

  defp template__741(rest, acc, stack, context, line, offset) do
    template__739(rest, acc, stack, context, line, offset)
  end

  defp template__740(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__742(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__742(<<"|", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__743(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__742(rest, acc, stack, context, line, offset) do
    template__737(rest, acc, stack, context, line, offset)
  end

  defp template__743(rest, acc, stack, context, line, offset) do
    template__744(rest, [], [acc | stack], context, line, offset)
  end

  defp template__744(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__746(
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

  defp template__744(rest, acc, stack, context, line, offset) do
    template__745(rest, acc, stack, context, line, offset)
  end

  defp template__746(rest, acc, stack, context, line, offset) do
    template__744(rest, acc, stack, context, line, offset)
  end

  defp template__745(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__747(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__747(rest, acc, stack, context, line, offset) do
    template__748(rest, [], [acc | stack], context, line, offset)
  end

  defp template__748(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__749(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__748(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__737(rest, acc, stack, context, line, offset)
  end

  defp template__749(rest, acc, stack, context, line, offset) do
    template__750(rest, [], [acc | stack], context, line, offset)
  end

  defp template__750(rest, acc, stack, context, line, offset) do
    template__751(rest, [], [acc | stack], context, line, offset)
  end

  defp template__751(rest, acc, stack, context, line, offset) do
    template__752(rest, [], [acc | stack], context, line, offset)
  end

  defp template__752(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__753(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__752(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__737(rest, acc, stack, context, line, offset)
  end

  defp template__753(rest, acc, stack, context, line, offset) do
    template__755(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__755(rest, acc, stack, context, line, offset) do
    template__761(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__757(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__758(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__757(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__754(rest, acc, stack, context, line, offset)
  end

  defp template__758(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__754(rest, acc, stack, context, line, offset)
  end

  defp template__758(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__754(rest, acc, stack, context, line, offset)
  end

  defp template__758(rest, acc, stack, context, line, offset) do
    template__759(rest, acc, stack, context, line, offset)
  end

  defp template__759(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__756(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__760(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__757(rest, [], stack, context, line, offset)
  end

  defp template__761(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__762(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__761(rest, acc, stack, context, line, offset) do
    template__760(rest, acc, stack, context, line, offset)
  end

  defp template__762(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__756(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__754(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__763(rest, acc, stack, context, line, offset)
  end

  defp template__756(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__755(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__763(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__764(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__763(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__764(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__764(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__765(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__765(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__766(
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

  defp template__766(rest, acc, stack, context, line, offset) do
    template__770(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__768(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__767(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__769(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__768(rest, [], stack, context, line, offset)
  end

  defp template__770(rest, acc, stack, context, line, offset) do
    template__771(rest, [], [acc | stack], context, line, offset)
  end

  defp template__771(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__773(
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

  defp template__771(rest, acc, stack, context, line, offset) do
    template__772(rest, acc, stack, context, line, offset)
  end

  defp template__773(rest, acc, stack, context, line, offset) do
    template__771(rest, acc, stack, context, line, offset)
  end

  defp template__772(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__774(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__774(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__775(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__774(rest, acc, stack, context, line, offset) do
    template__769(rest, acc, stack, context, line, offset)
  end

  defp template__775(rest, acc, stack, context, line, offset) do
    template__776(rest, [], [acc | stack], context, line, offset)
  end

  defp template__776(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__778(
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

  defp template__776(rest, acc, stack, context, line, offset) do
    template__777(rest, acc, stack, context, line, offset)
  end

  defp template__778(rest, acc, stack, context, line, offset) do
    template__776(rest, acc, stack, context, line, offset)
  end

  defp template__777(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__779(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__779(rest, acc, stack, context, line, offset) do
    template__784(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__781(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__782(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__769(rest, acc, stack, context, line, offset)
    end
  end

  defp template__782(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__780(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__783(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__781(rest, [], stack, context, line, offset)
  end

  defp template__784(rest, acc, stack, context, line, offset) do
    template__785(rest, [], [acc | stack], context, line, offset)
  end

  defp template__785(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__786(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__785(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__783(rest, acc, stack, context, line, offset)
  end

  defp template__786(rest, acc, stack, context, line, offset) do
    template__787(rest, [], [acc | stack], context, line, offset)
  end

  defp template__787(rest, acc, stack, context, line, offset) do
    template__788(rest, [], [acc | stack], context, line, offset)
  end

  defp template__788(rest, acc, stack, context, line, offset) do
    template__789(rest, [], [acc | stack], context, line, offset)
  end

  defp template__789(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__790(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__789(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__783(rest, acc, stack, context, line, offset)
  end

  defp template__790(rest, acc, stack, context, line, offset) do
    template__792(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__792(rest, acc, stack, context, line, offset) do
    template__798(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__794(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__795(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__794(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__791(rest, acc, stack, context, line, offset)
  end

  defp template__795(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__791(rest, acc, stack, context, line, offset)
  end

  defp template__795(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__791(rest, acc, stack, context, line, offset)
  end

  defp template__795(rest, acc, stack, context, line, offset) do
    template__796(rest, acc, stack, context, line, offset)
  end

  defp template__796(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__793(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__797(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__794(rest, [], stack, context, line, offset)
  end

  defp template__798(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__799(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__798(rest, acc, stack, context, line, offset) do
    template__797(rest, acc, stack, context, line, offset)
  end

  defp template__799(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__793(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__791(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__800(rest, acc, stack, context, line, offset)
  end

  defp template__793(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__792(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__800(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__801(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__800(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__801(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__801(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__802(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__802(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__803(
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

  defp template__803(rest, acc, stack, context, line, offset) do
    template__804(rest, [], [acc | stack], context, line, offset)
  end

  defp template__804(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__806(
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

  defp template__804(rest, acc, stack, context, line, offset) do
    template__805(rest, acc, stack, context, line, offset)
  end

  defp template__806(rest, acc, stack, context, line, offset) do
    template__804(rest, acc, stack, context, line, offset)
  end

  defp template__805(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__807(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__807(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__808(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__807(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__783(rest, acc, stack, context, line, offset)
  end

  defp template__808(rest, acc, stack, context, line, offset) do
    template__809(rest, [], [acc | stack], context, line, offset)
  end

  defp template__809(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__811(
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

  defp template__809(rest, acc, stack, context, line, offset) do
    template__810(rest, acc, stack, context, line, offset)
  end

  defp template__811(rest, acc, stack, context, line, offset) do
    template__809(rest, acc, stack, context, line, offset)
  end

  defp template__810(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__812(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__812(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__813(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__783(rest, acc, stack, context, line, offset)
    end
  end

  defp template__813(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__814(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__814(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__815(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__815(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__780(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__780(rest, acc, stack, context, line, offset) do
    template__817(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__817(rest, acc, stack, context, line, offset) do
    template__818(rest, [], [acc | stack], context, line, offset)
  end

  defp template__818(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__820(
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

  defp template__818(rest, acc, stack, context, line, offset) do
    template__819(rest, acc, stack, context, line, offset)
  end

  defp template__820(rest, acc, stack, context, line, offset) do
    template__818(rest, acc, stack, context, line, offset)
  end

  defp template__819(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__821(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__821(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__822(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__821(rest, acc, stack, context, line, offset) do
    template__816(rest, acc, stack, context, line, offset)
  end

  defp template__822(rest, acc, stack, context, line, offset) do
    template__823(rest, [], [acc | stack], context, line, offset)
  end

  defp template__823(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__825(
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

  defp template__823(rest, acc, stack, context, line, offset) do
    template__824(rest, acc, stack, context, line, offset)
  end

  defp template__825(rest, acc, stack, context, line, offset) do
    template__823(rest, acc, stack, context, line, offset)
  end

  defp template__824(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__826(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__826(rest, acc, stack, context, line, offset) do
    template__831(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__828(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__829(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__816(rest, acc, stack, context, line, offset)
    end
  end

  defp template__829(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__827(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__830(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__828(rest, [], stack, context, line, offset)
  end

  defp template__831(rest, acc, stack, context, line, offset) do
    template__832(rest, [], [acc | stack], context, line, offset)
  end

  defp template__832(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__833(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__832(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__830(rest, acc, stack, context, line, offset)
  end

  defp template__833(rest, acc, stack, context, line, offset) do
    template__834(rest, [], [acc | stack], context, line, offset)
  end

  defp template__834(rest, acc, stack, context, line, offset) do
    template__835(rest, [], [acc | stack], context, line, offset)
  end

  defp template__835(rest, acc, stack, context, line, offset) do
    template__836(rest, [], [acc | stack], context, line, offset)
  end

  defp template__836(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    template__837(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__836(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    template__830(rest, acc, stack, context, line, offset)
  end

  defp template__837(rest, acc, stack, context, line, offset) do
    template__839(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__839(rest, acc, stack, context, line, offset) do
    template__845(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__841(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__842(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__841(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__838(rest, acc, stack, context, line, offset)
  end

  defp template__842(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__838(rest, acc, stack, context, line, offset)
  end

  defp template__842(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__838(rest, acc, stack, context, line, offset)
  end

  defp template__842(rest, acc, stack, context, line, offset) do
    template__843(rest, acc, stack, context, line, offset)
  end

  defp template__843(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__840(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__844(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__841(rest, [], stack, context, line, offset)
  end

  defp template__845(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__846(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__845(rest, acc, stack, context, line, offset) do
    template__844(rest, acc, stack, context, line, offset)
  end

  defp template__846(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__840(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__838(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__847(rest, acc, stack, context, line, offset)
  end

  defp template__840(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__839(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__847(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    template__848(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__847(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__848(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__848(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__849(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__849(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__850(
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

  defp template__850(rest, acc, stack, context, line, offset) do
    template__851(rest, [], [acc | stack], context, line, offset)
  end

  defp template__851(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__853(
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

  defp template__851(rest, acc, stack, context, line, offset) do
    template__852(rest, acc, stack, context, line, offset)
  end

  defp template__853(rest, acc, stack, context, line, offset) do
    template__851(rest, acc, stack, context, line, offset)
  end

  defp template__852(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__854(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__854(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__855(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__854(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__830(rest, acc, stack, context, line, offset)
  end

  defp template__855(rest, acc, stack, context, line, offset) do
    template__856(rest, [], [acc | stack], context, line, offset)
  end

  defp template__856(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__858(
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

  defp template__856(rest, acc, stack, context, line, offset) do
    template__857(rest, acc, stack, context, line, offset)
  end

  defp template__858(rest, acc, stack, context, line, offset) do
    template__856(rest, acc, stack, context, line, offset)
  end

  defp template__857(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__859(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__859(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__860(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        template__830(rest, acc, stack, context, line, offset)
    end
  end

  defp template__860(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__861(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__861(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__862(rest, [named: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__862(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__827(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__816(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__863(rest, acc, stack, context, line, offset)
  end

  defp template__827(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__817(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__863(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__767(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__767(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__864(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__864(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__865(rest, [filter: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__737(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__866(rest, acc, stack, context, line, offset)
  end

  defp template__865(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__738(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__866(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__731(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__731(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__867(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp template__867(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__868(
      rest,
      [expression: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__868(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__869(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__869(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__870(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__699(rest, [], stack, context, line, offset)
  end

  defp template__871(rest, acc, stack, context, line, offset) do
    template__872(rest, [], [acc | stack], context, line, offset)
  end

  defp template__872(<<"tablerow", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__873(rest, ["tablerow"] ++ acc, stack, context, comb__line, comb__offset + 8)
  end

  defp template__872(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__870(rest, acc, stack, context, line, offset)
  end

  defp template__873(rest, acc, stack, context, line, offset) do
    template__874(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__874(rest, acc, stack, context, line, offset) do
    template__881(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__877(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__878(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__877(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__875(rest, acc, stack, context, line, offset)
  end

  defp template__878(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__875(rest, acc, stack, context, line, offset)
  end

  defp template__878(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__875(rest, acc, stack, context, line, offset)
  end

  defp template__878(rest, acc, stack, context, line, offset) do
    template__879(rest, acc, stack, context, line, offset)
  end

  defp template__879(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__876(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__880(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__877(rest, [], stack, context, line, offset)
  end

  defp template__881(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__882(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__881(rest, acc, stack, context, line, offset) do
    template__880(rest, acc, stack, context, line, offset)
  end

  defp template__882(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__876(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__876(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__870(rest, acc, stack, context, line, offset)
  end

  defp template__875(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__883(rest, acc, stack, context, line, offset)
  end

  defp template__883(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__884(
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

  defp template__884(rest, acc, stack, context, line, offset) do
    template__885(rest, [], [acc | stack], context, line, offset)
  end

  defp template__885(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__887(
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

  defp template__885(rest, acc, stack, context, line, offset) do
    template__886(rest, acc, stack, context, line, offset)
  end

  defp template__887(rest, acc, stack, context, line, offset) do
    template__885(rest, acc, stack, context, line, offset)
  end

  defp template__886(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__888(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__888(rest, acc, stack, context, line, offset) do
    template__889(rest, [], [acc | stack], context, line, offset)
  end

  defp template__889(rest, acc, stack, context, line, offset) do
    case variable__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__890(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__870(rest, acc, stack, context, line, offset)
    end
  end

  defp template__890(rest, acc, stack, context, line, offset) do
    template__891(rest, [], [acc | stack], context, line, offset)
  end

  defp template__891(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__893(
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

  defp template__891(rest, acc, stack, context, line, offset) do
    template__892(rest, acc, stack, context, line, offset)
  end

  defp template__893(rest, acc, stack, context, line, offset) do
    template__891(rest, acc, stack, context, line, offset)
  end

  defp template__892(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__894(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__894(rest, acc, stack, context, line, offset) do
    template__895(rest, [], [acc | stack], context, line, offset)
  end

  defp template__895(<<"in", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__896(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__895(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__870(rest, acc, stack, context, line, offset)
  end

  defp template__896(rest, acc, stack, context, line, offset) do
    template__897(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__897(rest, acc, stack, context, line, offset) do
    template__904(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__900(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__901(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__900(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__898(rest, acc, stack, context, line, offset)
  end

  defp template__901(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__898(rest, acc, stack, context, line, offset)
  end

  defp template__901(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__898(rest, acc, stack, context, line, offset)
  end

  defp template__901(rest, acc, stack, context, line, offset) do
    template__902(rest, acc, stack, context, line, offset)
  end

  defp template__902(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__899(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__903(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__900(rest, [], stack, context, line, offset)
  end

  defp template__904(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__905(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__904(rest, acc, stack, context, line, offset) do
    template__903(rest, acc, stack, context, line, offset)
  end

  defp template__905(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__899(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__899(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    template__870(rest, acc, stack, context, line, offset)
  end

  defp template__898(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__906(rest, acc, stack, context, line, offset)
  end

  defp template__906(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__907(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__907(rest, acc, stack, context, line, offset) do
    template__908(rest, [], [acc | stack], context, line, offset)
  end

  defp template__908(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__910(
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

  defp template__908(rest, acc, stack, context, line, offset) do
    template__909(rest, acc, stack, context, line, offset)
  end

  defp template__910(rest, acc, stack, context, line, offset) do
    template__908(rest, acc, stack, context, line, offset)
  end

  defp template__909(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__911(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__911(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__912(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__870(rest, acc, stack, context, line, offset)
    end
  end

  defp template__912(rest, acc, stack, context, line, offset) do
    template__916(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__914(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__913(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__915(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__914(rest, [], stack, context, line, offset)
  end

  defp template__916(rest, acc, stack, context, line, offset) do
    template__917(rest, [], [acc | stack], context, line, offset)
  end

  defp template__917(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__919(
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

  defp template__917(rest, acc, stack, context, line, offset) do
    template__918(rest, acc, stack, context, line, offset)
  end

  defp template__919(rest, acc, stack, context, line, offset) do
    template__917(rest, acc, stack, context, line, offset)
  end

  defp template__918(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__920(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__920(rest, acc, stack, context, line, offset) do
    template__921(rest, [], [acc | stack], context, line, offset)
  end

  defp template__921(<<"reversed", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__922(rest, acc, stack, context, comb__line, comb__offset + 8)
  end

  defp template__921(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__915(rest, acc, stack, context, line, offset)
  end

  defp template__922(rest, acc, stack, context, line, offset) do
    template__923(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__923(rest, acc, stack, context, line, offset) do
    template__930(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__926(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__927(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__926(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__924(rest, acc, stack, context, line, offset)
  end

  defp template__927(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__924(rest, acc, stack, context, line, offset)
  end

  defp template__927(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__924(rest, acc, stack, context, line, offset)
  end

  defp template__927(rest, acc, stack, context, line, offset) do
    template__928(rest, acc, stack, context, line, offset)
  end

  defp template__928(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__925(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__929(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__926(rest, [], stack, context, line, offset)
  end

  defp template__930(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__931(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__930(rest, acc, stack, context, line, offset) do
    template__929(rest, acc, stack, context, line, offset)
  end

  defp template__931(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__925(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__925(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__915(rest, acc, stack, context, line, offset)
  end

  defp template__924(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__932(rest, acc, stack, context, line, offset)
  end

  defp template__932(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__933(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__933(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__913(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__913(rest, acc, stack, context, line, offset) do
    template__935(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__935(rest, acc, stack, context, line, offset) do
    template__936(rest, [], [acc | stack], context, line, offset)
  end

  defp template__936(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__938(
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

  defp template__936(rest, acc, stack, context, line, offset) do
    template__937(rest, acc, stack, context, line, offset)
  end

  defp template__938(rest, acc, stack, context, line, offset) do
    template__936(rest, acc, stack, context, line, offset)
  end

  defp template__937(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__939(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__939(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__940(rest, [","] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__939(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__940(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__940(rest, acc, stack, context, line, offset) do
    template__941(rest, [], [acc | stack], context, line, offset)
  end

  defp template__941(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__943(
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

  defp template__941(rest, acc, stack, context, line, offset) do
    template__942(rest, acc, stack, context, line, offset)
  end

  defp template__943(rest, acc, stack, context, line, offset) do
    template__941(rest, acc, stack, context, line, offset)
  end

  defp template__942(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__944(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__944(rest, acc, stack, context, line, offset) do
    template__945(rest, [], [acc | stack], context, line, offset)
  end

  defp template__945(rest, acc, stack, context, line, offset) do
    template__973(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__947(<<"cols", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__948(rest, acc, stack, context, comb__line, comb__offset + 4)
  end

  defp template__947(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__934(rest, acc, stack, context, line, offset)
  end

  defp template__948(rest, acc, stack, context, line, offset) do
    template__949(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__949(rest, acc, stack, context, line, offset) do
    template__956(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__952(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__953(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__952(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__950(rest, acc, stack, context, line, offset)
  end

  defp template__953(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__950(rest, acc, stack, context, line, offset)
  end

  defp template__953(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__950(rest, acc, stack, context, line, offset)
  end

  defp template__953(rest, acc, stack, context, line, offset) do
    template__954(rest, acc, stack, context, line, offset)
  end

  defp template__954(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__951(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__955(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__952(rest, [], stack, context, line, offset)
  end

  defp template__956(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__957(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__956(rest, acc, stack, context, line, offset) do
    template__955(rest, acc, stack, context, line, offset)
  end

  defp template__957(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__951(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__951(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__934(rest, acc, stack, context, line, offset)
  end

  defp template__950(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__958(rest, acc, stack, context, line, offset)
  end

  defp template__958(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__946(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__959(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__947(rest, [], stack, context, line, offset)
  end

  defp template__960(<<"offset", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__961(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__960(rest, acc, stack, context, line, offset) do
    template__959(rest, acc, stack, context, line, offset)
  end

  defp template__961(rest, acc, stack, context, line, offset) do
    template__962(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__962(rest, acc, stack, context, line, offset) do
    template__969(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__965(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__966(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__965(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__963(rest, acc, stack, context, line, offset)
  end

  defp template__966(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__963(rest, acc, stack, context, line, offset)
  end

  defp template__966(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__963(rest, acc, stack, context, line, offset)
  end

  defp template__966(rest, acc, stack, context, line, offset) do
    template__967(rest, acc, stack, context, line, offset)
  end

  defp template__967(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__964(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__968(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__965(rest, [], stack, context, line, offset)
  end

  defp template__969(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__970(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__969(rest, acc, stack, context, line, offset) do
    template__968(rest, acc, stack, context, line, offset)
  end

  defp template__970(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__964(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__964(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__959(rest, acc, stack, context, line, offset)
  end

  defp template__963(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__971(rest, acc, stack, context, line, offset)
  end

  defp template__971(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__946(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__972(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__960(rest, [], stack, context, line, offset)
  end

  defp template__973(<<"limit", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__974(rest, acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__973(rest, acc, stack, context, line, offset) do
    template__972(rest, acc, stack, context, line, offset)
  end

  defp template__974(rest, acc, stack, context, line, offset) do
    template__975(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__975(rest, acc, stack, context, line, offset) do
    template__982(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__978(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__979(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__978(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__976(rest, acc, stack, context, line, offset)
  end

  defp template__979(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__976(rest, acc, stack, context, line, offset)
  end

  defp template__979(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__976(rest, acc, stack, context, line, offset)
  end

  defp template__979(rest, acc, stack, context, line, offset) do
    template__980(rest, acc, stack, context, line, offset)
  end

  defp template__980(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__977(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__981(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__978(rest, [], stack, context, line, offset)
  end

  defp template__982(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__983(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__982(rest, acc, stack, context, line, offset) do
    template__981(rest, acc, stack, context, line, offset)
  end

  defp template__983(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__977(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__977(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__972(rest, acc, stack, context, line, offset)
  end

  defp template__976(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__984(rest, acc, stack, context, line, offset)
  end

  defp template__984(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__946(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__946(rest, acc, stack, context, line, offset) do
    template__985(rest, [], [acc | stack], context, line, offset)
  end

  defp template__985(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__987(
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

  defp template__985(rest, acc, stack, context, line, offset) do
    template__986(rest, acc, stack, context, line, offset)
  end

  defp template__987(rest, acc, stack, context, line, offset) do
    template__985(rest, acc, stack, context, line, offset)
  end

  defp template__986(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__988(rest, acc, stack, context, line, offset)
  end

  defp template__988(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__989(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__988(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__934(rest, acc, stack, context, line, offset)
  end

  defp template__989(rest, acc, stack, context, line, offset) do
    template__990(rest, [], [acc | stack], context, line, offset)
  end

  defp template__990(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__992(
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

  defp template__990(rest, acc, stack, context, line, offset) do
    template__991(rest, acc, stack, context, line, offset)
  end

  defp template__992(rest, acc, stack, context, line, offset) do
    template__990(rest, acc, stack, context, line, offset)
  end

  defp template__991(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__993(rest, acc, stack, context, line, offset)
  end

  defp template__993(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__994(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__934(rest, acc, stack, context, line, offset)
    end
  end

  defp template__994(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__995(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__934(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__996(rest, acc, stack, context, line, offset)
  end

  defp template__995(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__935(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__996(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__997(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__997(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__998(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__871(rest, [], stack, context, line, offset)
  end

  defp template__999(rest, acc, stack, context, line, offset) do
    template__1000(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1000(<<"for", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1001(rest, ["for"] ++ acc, stack, context, comb__line, comb__offset + 3)
  end

  defp template__1000(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__998(rest, acc, stack, context, line, offset)
  end

  defp template__1001(rest, acc, stack, context, line, offset) do
    template__1002(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1002(rest, acc, stack, context, line, offset) do
    template__1009(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1005(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1006(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1005(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1003(rest, acc, stack, context, line, offset)
  end

  defp template__1006(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1003(rest, acc, stack, context, line, offset)
  end

  defp template__1006(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1003(rest, acc, stack, context, line, offset)
  end

  defp template__1006(rest, acc, stack, context, line, offset) do
    template__1007(rest, acc, stack, context, line, offset)
  end

  defp template__1007(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1004(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1008(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1005(rest, [], stack, context, line, offset)
  end

  defp template__1009(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1010(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1009(rest, acc, stack, context, line, offset) do
    template__1008(rest, acc, stack, context, line, offset)
  end

  defp template__1010(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1004(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1004(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__998(rest, acc, stack, context, line, offset)
  end

  defp template__1003(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1011(rest, acc, stack, context, line, offset)
  end

  defp template__1011(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1012(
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

  defp template__1012(rest, acc, stack, context, line, offset) do
    template__1013(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1013(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1015(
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

  defp template__1013(rest, acc, stack, context, line, offset) do
    template__1014(rest, acc, stack, context, line, offset)
  end

  defp template__1015(rest, acc, stack, context, line, offset) do
    template__1013(rest, acc, stack, context, line, offset)
  end

  defp template__1014(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1016(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1016(rest, acc, stack, context, line, offset) do
    template__1017(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1017(rest, acc, stack, context, line, offset) do
    case variable__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1018(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__998(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1018(rest, acc, stack, context, line, offset) do
    template__1019(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1019(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1021(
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

  defp template__1019(rest, acc, stack, context, line, offset) do
    template__1020(rest, acc, stack, context, line, offset)
  end

  defp template__1021(rest, acc, stack, context, line, offset) do
    template__1019(rest, acc, stack, context, line, offset)
  end

  defp template__1020(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1022(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1022(rest, acc, stack, context, line, offset) do
    template__1023(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1023(<<"in", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1024(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1023(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__998(rest, acc, stack, context, line, offset)
  end

  defp template__1024(rest, acc, stack, context, line, offset) do
    template__1025(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1025(rest, acc, stack, context, line, offset) do
    template__1032(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1028(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1029(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1028(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1026(rest, acc, stack, context, line, offset)
  end

  defp template__1029(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1026(rest, acc, stack, context, line, offset)
  end

  defp template__1029(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1026(rest, acc, stack, context, line, offset)
  end

  defp template__1029(rest, acc, stack, context, line, offset) do
    template__1030(rest, acc, stack, context, line, offset)
  end

  defp template__1030(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1027(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1031(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1028(rest, [], stack, context, line, offset)
  end

  defp template__1032(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1033(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1032(rest, acc, stack, context, line, offset) do
    template__1031(rest, acc, stack, context, line, offset)
  end

  defp template__1033(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1027(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1027(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    template__998(rest, acc, stack, context, line, offset)
  end

  defp template__1026(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1034(rest, acc, stack, context, line, offset)
  end

  defp template__1034(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1035(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1035(rest, acc, stack, context, line, offset) do
    template__1036(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1036(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1038(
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

  defp template__1036(rest, acc, stack, context, line, offset) do
    template__1037(rest, acc, stack, context, line, offset)
  end

  defp template__1038(rest, acc, stack, context, line, offset) do
    template__1036(rest, acc, stack, context, line, offset)
  end

  defp template__1037(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1039(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1039(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1040(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__998(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1040(rest, acc, stack, context, line, offset) do
    template__1044(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1042(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1041(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1043(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1042(rest, [], stack, context, line, offset)
  end

  defp template__1044(rest, acc, stack, context, line, offset) do
    template__1045(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1045(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1047(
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

  defp template__1045(rest, acc, stack, context, line, offset) do
    template__1046(rest, acc, stack, context, line, offset)
  end

  defp template__1047(rest, acc, stack, context, line, offset) do
    template__1045(rest, acc, stack, context, line, offset)
  end

  defp template__1046(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1048(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1048(rest, acc, stack, context, line, offset) do
    template__1049(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1049(<<"reversed", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1050(rest, acc, stack, context, comb__line, comb__offset + 8)
  end

  defp template__1049(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1043(rest, acc, stack, context, line, offset)
  end

  defp template__1050(rest, acc, stack, context, line, offset) do
    template__1051(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1051(rest, acc, stack, context, line, offset) do
    template__1058(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1054(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1055(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1054(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1052(rest, acc, stack, context, line, offset)
  end

  defp template__1055(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1052(rest, acc, stack, context, line, offset)
  end

  defp template__1055(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1052(rest, acc, stack, context, line, offset)
  end

  defp template__1055(rest, acc, stack, context, line, offset) do
    template__1056(rest, acc, stack, context, line, offset)
  end

  defp template__1056(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1053(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1057(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1054(rest, [], stack, context, line, offset)
  end

  defp template__1058(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1059(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1058(rest, acc, stack, context, line, offset) do
    template__1057(rest, acc, stack, context, line, offset)
  end

  defp template__1059(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1053(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1053(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__1043(rest, acc, stack, context, line, offset)
  end

  defp template__1052(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1060(rest, acc, stack, context, line, offset)
  end

  defp template__1060(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1061(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1061(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1041(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1041(rest, acc, stack, context, line, offset) do
    template__1063(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1063(rest, acc, stack, context, line, offset) do
    template__1064(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1064(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1066(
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

  defp template__1064(rest, acc, stack, context, line, offset) do
    template__1065(rest, acc, stack, context, line, offset)
  end

  defp template__1066(rest, acc, stack, context, line, offset) do
    template__1064(rest, acc, stack, context, line, offset)
  end

  defp template__1065(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1067(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1067(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1068(rest, [","] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1067(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1068(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1068(rest, acc, stack, context, line, offset) do
    template__1069(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1069(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1071(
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

  defp template__1069(rest, acc, stack, context, line, offset) do
    template__1070(rest, acc, stack, context, line, offset)
  end

  defp template__1071(rest, acc, stack, context, line, offset) do
    template__1069(rest, acc, stack, context, line, offset)
  end

  defp template__1070(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1072(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1072(rest, acc, stack, context, line, offset) do
    template__1073(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1073(rest, acc, stack, context, line, offset) do
    template__1088(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1075(<<"offset", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1076(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1075(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1062(rest, acc, stack, context, line, offset)
  end

  defp template__1076(rest, acc, stack, context, line, offset) do
    template__1077(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1077(rest, acc, stack, context, line, offset) do
    template__1084(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1080(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1081(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1080(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1078(rest, acc, stack, context, line, offset)
  end

  defp template__1081(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1078(rest, acc, stack, context, line, offset)
  end

  defp template__1081(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1078(rest, acc, stack, context, line, offset)
  end

  defp template__1081(rest, acc, stack, context, line, offset) do
    template__1082(rest, acc, stack, context, line, offset)
  end

  defp template__1082(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1079(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1083(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1080(rest, [], stack, context, line, offset)
  end

  defp template__1084(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1085(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1084(rest, acc, stack, context, line, offset) do
    template__1083(rest, acc, stack, context, line, offset)
  end

  defp template__1085(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1079(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1079(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1062(rest, acc, stack, context, line, offset)
  end

  defp template__1078(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1086(rest, acc, stack, context, line, offset)
  end

  defp template__1086(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1074(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1087(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1075(rest, [], stack, context, line, offset)
  end

  defp template__1088(<<"limit", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1089(rest, acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__1088(rest, acc, stack, context, line, offset) do
    template__1087(rest, acc, stack, context, line, offset)
  end

  defp template__1089(rest, acc, stack, context, line, offset) do
    template__1090(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1090(rest, acc, stack, context, line, offset) do
    template__1097(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1093(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1094(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1093(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1091(rest, acc, stack, context, line, offset)
  end

  defp template__1094(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1091(rest, acc, stack, context, line, offset)
  end

  defp template__1094(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1091(rest, acc, stack, context, line, offset)
  end

  defp template__1094(rest, acc, stack, context, line, offset) do
    template__1095(rest, acc, stack, context, line, offset)
  end

  defp template__1095(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1092(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1096(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1093(rest, [], stack, context, line, offset)
  end

  defp template__1097(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1098(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1097(rest, acc, stack, context, line, offset) do
    template__1096(rest, acc, stack, context, line, offset)
  end

  defp template__1098(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1092(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1092(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1087(rest, acc, stack, context, line, offset)
  end

  defp template__1091(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1099(rest, acc, stack, context, line, offset)
  end

  defp template__1099(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1074(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1074(rest, acc, stack, context, line, offset) do
    template__1100(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1100(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1102(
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

  defp template__1100(rest, acc, stack, context, line, offset) do
    template__1101(rest, acc, stack, context, line, offset)
  end

  defp template__1102(rest, acc, stack, context, line, offset) do
    template__1100(rest, acc, stack, context, line, offset)
  end

  defp template__1101(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1103(rest, acc, stack, context, line, offset)
  end

  defp template__1103(<<":", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1104(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1103(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1062(rest, acc, stack, context, line, offset)
  end

  defp template__1104(rest, acc, stack, context, line, offset) do
    template__1105(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1105(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1107(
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

  defp template__1105(rest, acc, stack, context, line, offset) do
    template__1106(rest, acc, stack, context, line, offset)
  end

  defp template__1107(rest, acc, stack, context, line, offset) do
    template__1105(rest, acc, stack, context, line, offset)
  end

  defp template__1106(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1108(rest, acc, stack, context, line, offset)
  end

  defp template__1108(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1109(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__1062(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1109(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1110(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1062(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1111(rest, acc, stack, context, line, offset)
  end

  defp template__1110(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__1063(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1111(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1112(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1112(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1113(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__999(rest, [], stack, context, line, offset)
  end

  defp template__1114(rest, acc, stack, context, line, offset) do
    template__1115(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1115(<<"when", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1116(rest, ["when"] ++ acc, stack, context, comb__line, comb__offset + 4)
  end

  defp template__1115(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1113(rest, acc, stack, context, line, offset)
  end

  defp template__1116(rest, acc, stack, context, line, offset) do
    template__1117(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1117(rest, acc, stack, context, line, offset) do
    template__1124(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1120(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1121(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1120(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1118(rest, acc, stack, context, line, offset)
  end

  defp template__1121(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1118(rest, acc, stack, context, line, offset)
  end

  defp template__1121(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1118(rest, acc, stack, context, line, offset)
  end

  defp template__1121(rest, acc, stack, context, line, offset) do
    template__1122(rest, acc, stack, context, line, offset)
  end

  defp template__1122(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1119(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1123(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1120(rest, [], stack, context, line, offset)
  end

  defp template__1124(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1125(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1124(rest, acc, stack, context, line, offset) do
    template__1123(rest, acc, stack, context, line, offset)
  end

  defp template__1125(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1119(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1119(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__1113(rest, acc, stack, context, line, offset)
  end

  defp template__1118(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1126(rest, acc, stack, context, line, offset)
  end

  defp template__1126(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1127(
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

  defp template__1127(rest, acc, stack, context, line, offset) do
    template__1128(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1128(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1130(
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

  defp template__1128(rest, acc, stack, context, line, offset) do
    template__1129(rest, acc, stack, context, line, offset)
  end

  defp template__1130(rest, acc, stack, context, line, offset) do
    template__1128(rest, acc, stack, context, line, offset)
  end

  defp template__1129(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1131(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1131(rest, acc, stack, context, line, offset) do
    template__1132(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1132(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1133(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__1113(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1133(rest, acc, stack, context, line, offset) do
    template__1135(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1135(rest, acc, stack, context, line, offset) do
    template__1136(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1136(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1138(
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

  defp template__1136(rest, acc, stack, context, line, offset) do
    template__1137(rest, acc, stack, context, line, offset)
  end

  defp template__1138(rest, acc, stack, context, line, offset) do
    template__1136(rest, acc, stack, context, line, offset)
  end

  defp template__1137(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1139(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1139(rest, acc, stack, context, line, offset) do
    template__1140(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1140(rest, acc, stack, context, line, offset) do
    template__1155(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1142(<<"or", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1143(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1142(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1134(rest, acc, stack, context, line, offset)
  end

  defp template__1143(rest, acc, stack, context, line, offset) do
    template__1144(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1144(rest, acc, stack, context, line, offset) do
    template__1151(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1147(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1148(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1147(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1145(rest, acc, stack, context, line, offset)
  end

  defp template__1148(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1145(rest, acc, stack, context, line, offset)
  end

  defp template__1148(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1145(rest, acc, stack, context, line, offset)
  end

  defp template__1148(rest, acc, stack, context, line, offset) do
    template__1149(rest, acc, stack, context, line, offset)
  end

  defp template__1149(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1146(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1150(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1147(rest, [], stack, context, line, offset)
  end

  defp template__1151(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1152(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1151(rest, acc, stack, context, line, offset) do
    template__1150(rest, acc, stack, context, line, offset)
  end

  defp template__1152(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1146(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1146(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1134(rest, acc, stack, context, line, offset)
  end

  defp template__1145(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1153(rest, acc, stack, context, line, offset)
  end

  defp template__1153(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1141(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1154(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1142(rest, [], stack, context, line, offset)
  end

  defp template__1155(<<",", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1156(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1155(rest, acc, stack, context, line, offset) do
    template__1154(rest, acc, stack, context, line, offset)
  end

  defp template__1156(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1141(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1141(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1157(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1157(rest, acc, stack, context, line, offset) do
    template__1158(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1158(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1160(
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

  defp template__1158(rest, acc, stack, context, line, offset) do
    template__1159(rest, acc, stack, context, line, offset)
  end

  defp template__1160(rest, acc, stack, context, line, offset) do
    template__1158(rest, acc, stack, context, line, offset)
  end

  defp template__1159(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1161(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1161(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1162(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__1134(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1134(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1163(rest, acc, stack, context, line, offset)
  end

  defp template__1162(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__1135(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1163(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1164(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1164(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1165(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1114(rest, [], stack, context, line, offset)
  end

  defp template__1166(rest, acc, stack, context, line, offset) do
    template__1167(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1167(<<"case", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1168(rest, ["case"] ++ acc, stack, context, comb__line, comb__offset + 4)
  end

  defp template__1167(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1165(rest, acc, stack, context, line, offset)
  end

  defp template__1168(rest, acc, stack, context, line, offset) do
    template__1169(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1169(rest, acc, stack, context, line, offset) do
    template__1176(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1172(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1173(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1172(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1170(rest, acc, stack, context, line, offset)
  end

  defp template__1173(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1170(rest, acc, stack, context, line, offset)
  end

  defp template__1173(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1170(rest, acc, stack, context, line, offset)
  end

  defp template__1173(rest, acc, stack, context, line, offset) do
    template__1174(rest, acc, stack, context, line, offset)
  end

  defp template__1174(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1171(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1175(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1172(rest, [], stack, context, line, offset)
  end

  defp template__1176(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1177(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1176(rest, acc, stack, context, line, offset) do
    template__1175(rest, acc, stack, context, line, offset)
  end

  defp template__1177(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1171(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1171(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__1165(rest, acc, stack, context, line, offset)
  end

  defp template__1170(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1178(rest, acc, stack, context, line, offset)
  end

  defp template__1178(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1179(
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

  defp template__1179(rest, acc, stack, context, line, offset) do
    template__1180(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1180(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1182(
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

  defp template__1180(rest, acc, stack, context, line, offset) do
    template__1181(rest, acc, stack, context, line, offset)
  end

  defp template__1182(rest, acc, stack, context, line, offset) do
    template__1180(rest, acc, stack, context, line, offset)
  end

  defp template__1181(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1183(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1183(rest, acc, stack, context, line, offset) do
    template__1184(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1184(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1185(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__1165(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1185(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1186(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1186(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1187(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1166(rest, [], stack, context, line, offset)
  end

  defp template__1188(rest, acc, stack, context, line, offset) do
    template__1189(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1189(rest, acc, stack, context, line, offset) do
    template__1217(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1191(<<"unless", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1192(rest, ["unless"] ++ acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1191(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1187(rest, acc, stack, context, line, offset)
  end

  defp template__1192(rest, acc, stack, context, line, offset) do
    template__1193(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1193(rest, acc, stack, context, line, offset) do
    template__1200(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1196(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1197(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1196(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1194(rest, acc, stack, context, line, offset)
  end

  defp template__1197(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1194(rest, acc, stack, context, line, offset)
  end

  defp template__1197(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1194(rest, acc, stack, context, line, offset)
  end

  defp template__1197(rest, acc, stack, context, line, offset) do
    template__1198(rest, acc, stack, context, line, offset)
  end

  defp template__1198(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1195(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1199(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1196(rest, [], stack, context, line, offset)
  end

  defp template__1200(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1201(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1200(rest, acc, stack, context, line, offset) do
    template__1199(rest, acc, stack, context, line, offset)
  end

  defp template__1201(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1195(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1195(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1187(rest, acc, stack, context, line, offset)
  end

  defp template__1194(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1202(rest, acc, stack, context, line, offset)
  end

  defp template__1202(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1190(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1203(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1191(rest, [], stack, context, line, offset)
  end

  defp template__1204(<<"elsif", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1205(rest, ["elsif"] ++ acc, stack, context, comb__line, comb__offset + 5)
  end

  defp template__1204(rest, acc, stack, context, line, offset) do
    template__1203(rest, acc, stack, context, line, offset)
  end

  defp template__1205(rest, acc, stack, context, line, offset) do
    template__1206(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1206(rest, acc, stack, context, line, offset) do
    template__1213(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1209(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1210(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1209(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1207(rest, acc, stack, context, line, offset)
  end

  defp template__1210(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1207(rest, acc, stack, context, line, offset)
  end

  defp template__1210(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1207(rest, acc, stack, context, line, offset)
  end

  defp template__1210(rest, acc, stack, context, line, offset) do
    template__1211(rest, acc, stack, context, line, offset)
  end

  defp template__1211(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1208(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1212(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1209(rest, [], stack, context, line, offset)
  end

  defp template__1213(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1214(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1213(rest, acc, stack, context, line, offset) do
    template__1212(rest, acc, stack, context, line, offset)
  end

  defp template__1214(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1208(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1208(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1203(rest, acc, stack, context, line, offset)
  end

  defp template__1207(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1215(rest, acc, stack, context, line, offset)
  end

  defp template__1215(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1190(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1216(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1204(rest, [], stack, context, line, offset)
  end

  defp template__1217(<<"if", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1218(rest, ["if"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1217(rest, acc, stack, context, line, offset) do
    template__1216(rest, acc, stack, context, line, offset)
  end

  defp template__1218(rest, acc, stack, context, line, offset) do
    template__1219(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1219(rest, acc, stack, context, line, offset) do
    template__1226(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1222(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1223(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1222(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1220(rest, acc, stack, context, line, offset)
  end

  defp template__1223(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1220(rest, acc, stack, context, line, offset)
  end

  defp template__1223(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1220(rest, acc, stack, context, line, offset)
  end

  defp template__1223(rest, acc, stack, context, line, offset) do
    template__1224(rest, acc, stack, context, line, offset)
  end

  defp template__1224(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1221(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1225(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1222(rest, [], stack, context, line, offset)
  end

  defp template__1226(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1227(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1226(rest, acc, stack, context, line, offset) do
    template__1225(rest, acc, stack, context, line, offset)
  end

  defp template__1227(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1221(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1221(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1216(rest, acc, stack, context, line, offset)
  end

  defp template__1220(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1228(rest, acc, stack, context, line, offset)
  end

  defp template__1228(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1190(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1190(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1229(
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

  defp template__1229(rest, acc, stack, context, line, offset) do
    template__1230(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1230(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1232(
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

  defp template__1230(rest, acc, stack, context, line, offset) do
    template__1231(rest, acc, stack, context, line, offset)
  end

  defp template__1232(rest, acc, stack, context, line, offset) do
    template__1230(rest, acc, stack, context, line, offset)
  end

  defp template__1231(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1233(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1233(rest, acc, stack, context, line, offset) do
    template__1234(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1234(rest, acc, stack, context, line, offset) do
    case condition__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1235(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        template__1187(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1235(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1236(rest, [markup: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1236(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__285(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__285(rest, acc, stack, context, line, offset) do
    template__1237(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1237(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1239(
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

  defp template__1237(rest, acc, stack, context, line, offset) do
    template__1238(rest, acc, stack, context, line, offset)
  end

  defp template__1239(rest, acc, stack, context, line, offset) do
    template__1237(rest, acc, stack, context, line, offset)
  end

  defp template__1238(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1240(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1240(rest, acc, stack, context, line, offset) do
    template__1241(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1241(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1242(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1241(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1242(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1242(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1243(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1242(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__272(rest, acc, stack, context, line, offset)
  end

  defp template__1243(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1244(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1244(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1245(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1245(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1246(rest, [tag: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1246(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1247(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__273(rest, [], stack, context, line, offset)
  end

  defp template__1248(rest, acc, stack, context, line, offset) do
    template__1249(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1249(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1250(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1249(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1247(rest, acc, stack, context, line, offset)
  end

  defp template__1250(rest, acc, stack, context, line, offset) do
    template__1251(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1251(rest, acc, stack, context, line, offset) do
    template__1252(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1252(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1253(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1252(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1247(rest, acc, stack, context, line, offset)
  end

  defp template__1253(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1254(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1253(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1254(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1254(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1255(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1255(rest, acc, stack, context, line, offset) do
    template__1256(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1256(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1258(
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

  defp template__1256(rest, acc, stack, context, line, offset) do
    template__1257(rest, acc, stack, context, line, offset)
  end

  defp template__1258(rest, acc, stack, context, line, offset) do
    template__1256(rest, acc, stack, context, line, offset)
  end

  defp template__1257(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1259(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1259(<<"#", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1260(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1259(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1247(rest, acc, stack, context, line, offset)
  end

  defp template__1260(rest, acc, stack, context, line, offset) do
    template__1261(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1261(rest, acc, stack, context, line, offset) do
    template__1263(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1263(rest, acc, stack, context, line, offset) do
    template__1264(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1264(rest, acc, stack, context, line, offset) do
    template__1266(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1266(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1267(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1266(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1267(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp template__1267(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1268(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1267(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1265(rest, acc, stack, context, line, offset)
  end

  defp template__1268(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1269(rest, acc, stack, context, line, offset)
  end

  defp template__1269(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1262(rest, acc, stack, context, line, offset)
  end

  defp template__1265(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1270(rest, acc, stack, context, line, offset)
  end

  defp template__1270(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1271(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__1270(rest, acc, stack, context, line, offset) do
    template__1262(rest, acc, stack, context, line, offset)
  end

  defp template__1262(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1272(rest, acc, stack, context, line, offset)
  end

  defp template__1271(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__1263(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1272(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1273(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1273(rest, acc, stack, context, line, offset) do
    template__1274(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1274(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1275(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1274(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1275(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1275(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1276(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1275(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1247(rest, acc, stack, context, line, offset)
  end

  defp template__1276(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1277(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1277(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1278(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1278(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1279(
      rest,
      [inline_comment: :lists.reverse(user_acc)] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1279(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1280(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1248(rest, [], stack, context, line, offset)
  end

  defp template__1281(rest, acc, stack, context, line, offset) do
    case comment__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        template__1282(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        template__1280(rest, acc, stack, context, line, offset)
    end
  end

  defp template__1282(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1283(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1281(rest, [], stack, context, line, offset)
  end

  defp template__1284(rest, acc, stack, context, line, offset) do
    template__1285(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1285(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1286(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1285(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1286(rest, acc, stack, context, line, offset) do
    template__1287(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1287(rest, acc, stack, context, line, offset) do
    template__1288(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1288(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1289(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1288(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1289(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1290(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1289(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1290(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1290(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1291(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1291(rest, acc, stack, context, line, offset) do
    template__1292(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1292(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1294(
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

  defp template__1292(rest, acc, stack, context, line, offset) do
    template__1293(rest, acc, stack, context, line, offset)
  end

  defp template__1294(rest, acc, stack, context, line, offset) do
    template__1292(rest, acc, stack, context, line, offset)
  end

  defp template__1293(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1295(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1295(rest, acc, stack, context, line, offset) do
    template__1296(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1296(<<"doc", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1297(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp template__1296(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1297(rest, acc, stack, context, line, offset) do
    template__1298(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1298(rest, acc, stack, context, line, offset) do
    template__1305(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1301(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1302(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1301(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1299(rest, acc, stack, context, line, offset)
  end

  defp template__1302(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1299(rest, acc, stack, context, line, offset)
  end

  defp template__1302(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1299(rest, acc, stack, context, line, offset)
  end

  defp template__1302(rest, acc, stack, context, line, offset) do
    template__1303(rest, acc, stack, context, line, offset)
  end

  defp template__1303(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1300(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1304(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1301(rest, [], stack, context, line, offset)
  end

  defp template__1305(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1306(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1305(rest, acc, stack, context, line, offset) do
    template__1304(rest, acc, stack, context, line, offset)
  end

  defp template__1306(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1300(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1300(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1299(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1307(rest, acc, stack, context, line, offset)
  end

  defp template__1307(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1308(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1308(rest, acc, stack, context, line, offset) do
    template__1309(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1309(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1311(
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

  defp template__1309(rest, acc, stack, context, line, offset) do
    template__1310(rest, acc, stack, context, line, offset)
  end

  defp template__1311(rest, acc, stack, context, line, offset) do
    template__1309(rest, acc, stack, context, line, offset)
  end

  defp template__1310(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1312(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1312(rest, acc, stack, context, line, offset) do
    template__1313(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1313(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1314(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1313(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1314(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1314(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1315(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1314(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1315(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1316(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1316(rest, acc, stack, context, line, offset) do
    template__1317(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1317(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1318(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1317(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1318(rest, acc, stack, context, line, offset) do
    template__1319(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1319(rest, acc, stack, context, line, offset) do
    template__1320(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1320(rest, acc, stack, context, line, offset) do
    template__1322(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1322(rest, acc, stack, context, line, offset) do
    template__1323(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1323(rest, acc, stack, context, line, offset) do
    template__1325(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1325(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1326(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1325(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1324(rest, acc, stack, context, line, offset)
  end

  defp template__1326(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1327(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1326(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1327(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1327(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1328(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1328(rest, acc, stack, context, line, offset) do
    template__1329(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1329(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1331(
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

  defp template__1329(rest, acc, stack, context, line, offset) do
    template__1330(rest, acc, stack, context, line, offset)
  end

  defp template__1331(rest, acc, stack, context, line, offset) do
    template__1329(rest, acc, stack, context, line, offset)
  end

  defp template__1330(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1332(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1332(rest, acc, stack, context, line, offset) do
    template__1333(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1333(<<"enddoc", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1334(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1333(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1324(rest, acc, stack, context, line, offset)
  end

  defp template__1334(rest, acc, stack, context, line, offset) do
    template__1335(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1335(rest, acc, stack, context, line, offset) do
    template__1342(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1338(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1339(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1338(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1336(rest, acc, stack, context, line, offset)
  end

  defp template__1339(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1336(rest, acc, stack, context, line, offset)
  end

  defp template__1339(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1336(rest, acc, stack, context, line, offset)
  end

  defp template__1339(rest, acc, stack, context, line, offset) do
    template__1340(rest, acc, stack, context, line, offset)
  end

  defp template__1340(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1337(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1341(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1338(rest, [], stack, context, line, offset)
  end

  defp template__1342(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1343(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1342(rest, acc, stack, context, line, offset) do
    template__1341(rest, acc, stack, context, line, offset)
  end

  defp template__1343(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1337(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1337(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__1324(rest, acc, stack, context, line, offset)
  end

  defp template__1336(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1344(rest, acc, stack, context, line, offset)
  end

  defp template__1344(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1345(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1345(rest, acc, stack, context, line, offset) do
    template__1346(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1346(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1348(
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

  defp template__1346(rest, acc, stack, context, line, offset) do
    template__1347(rest, acc, stack, context, line, offset)
  end

  defp template__1348(rest, acc, stack, context, line, offset) do
    template__1346(rest, acc, stack, context, line, offset)
  end

  defp template__1347(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1349(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1349(rest, acc, stack, context, line, offset) do
    template__1350(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1350(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1351(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1350(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1351(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1351(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1352(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1351(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1324(rest, acc, stack, context, line, offset)
  end

  defp template__1352(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1353(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1353(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1321(rest, acc, stack, context, line, offset)
  end

  defp template__1324(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1354(rest, acc, stack, context, line, offset)
  end

  defp template__1354(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1355(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__1354(rest, acc, stack, context, line, offset) do
    template__1321(rest, acc, stack, context, line, offset)
  end

  defp template__1321(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1356(rest, acc, stack, context, line, offset)
  end

  defp template__1355(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__1322(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1356(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1357(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1357(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1358(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1358(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1359(rest, [body: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1359(rest, acc, stack, context, line, offset) do
    template__1360(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1360(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1361(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1360(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1361(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1362(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1361(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1362(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1362(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1363(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1363(rest, acc, stack, context, line, offset) do
    template__1364(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1364(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1366(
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

  defp template__1364(rest, acc, stack, context, line, offset) do
    template__1365(rest, acc, stack, context, line, offset)
  end

  defp template__1366(rest, acc, stack, context, line, offset) do
    template__1364(rest, acc, stack, context, line, offset)
  end

  defp template__1365(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1367(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1367(rest, acc, stack, context, line, offset) do
    template__1368(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1368(<<"enddoc", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1369(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1368(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1369(rest, acc, stack, context, line, offset) do
    template__1370(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1370(rest, acc, stack, context, line, offset) do
    template__1377(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1373(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1374(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1373(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1371(rest, acc, stack, context, line, offset)
  end

  defp template__1374(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1371(rest, acc, stack, context, line, offset)
  end

  defp template__1374(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1371(rest, acc, stack, context, line, offset)
  end

  defp template__1374(rest, acc, stack, context, line, offset) do
    template__1375(rest, acc, stack, context, line, offset)
  end

  defp template__1375(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1372(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1376(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1373(rest, [], stack, context, line, offset)
  end

  defp template__1377(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1378(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1377(rest, acc, stack, context, line, offset) do
    template__1376(rest, acc, stack, context, line, offset)
  end

  defp template__1378(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1372(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1372(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1371(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1379(rest, acc, stack, context, line, offset)
  end

  defp template__1379(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1380(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1380(rest, acc, stack, context, line, offset) do
    template__1381(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1381(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1383(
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

  defp template__1381(rest, acc, stack, context, line, offset) do
    template__1382(rest, acc, stack, context, line, offset)
  end

  defp template__1383(rest, acc, stack, context, line, offset) do
    template__1381(rest, acc, stack, context, line, offset)
  end

  defp template__1382(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1384(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1384(rest, acc, stack, context, line, offset) do
    template__1385(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1385(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1386(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1385(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1386(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1386(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1387(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1386(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1283(rest, acc, stack, context, line, offset)
  end

  defp template__1387(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1388(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1388(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1389(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1389(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1390(rest, [doc: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1390(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1391(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1284(rest, [], stack, context, line, offset)
  end

  defp template__1392(rest, acc, stack, context, line, offset) do
    template__1393(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1393(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1394(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1393(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1394(rest, acc, stack, context, line, offset) do
    template__1395(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1395(rest, acc, stack, context, line, offset) do
    template__1396(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1396(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1397(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1396(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1397(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1398(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1397(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1398(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1398(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1399(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1399(rest, acc, stack, context, line, offset) do
    template__1400(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1400(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1402(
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

  defp template__1400(rest, acc, stack, context, line, offset) do
    template__1401(rest, acc, stack, context, line, offset)
  end

  defp template__1402(rest, acc, stack, context, line, offset) do
    template__1400(rest, acc, stack, context, line, offset)
  end

  defp template__1401(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1403(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1403(rest, acc, stack, context, line, offset) do
    template__1404(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1404(<<"raw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1405(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp template__1404(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1405(rest, acc, stack, context, line, offset) do
    template__1406(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1406(rest, acc, stack, context, line, offset) do
    template__1413(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1409(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1410(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1409(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1407(rest, acc, stack, context, line, offset)
  end

  defp template__1410(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1407(rest, acc, stack, context, line, offset)
  end

  defp template__1410(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1407(rest, acc, stack, context, line, offset)
  end

  defp template__1410(rest, acc, stack, context, line, offset) do
    template__1411(rest, acc, stack, context, line, offset)
  end

  defp template__1411(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1408(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1412(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1409(rest, [], stack, context, line, offset)
  end

  defp template__1413(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1414(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1413(rest, acc, stack, context, line, offset) do
    template__1412(rest, acc, stack, context, line, offset)
  end

  defp template__1414(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1408(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1408(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1407(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1415(rest, acc, stack, context, line, offset)
  end

  defp template__1415(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1416(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1416(rest, acc, stack, context, line, offset) do
    template__1417(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1417(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1419(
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

  defp template__1417(rest, acc, stack, context, line, offset) do
    template__1418(rest, acc, stack, context, line, offset)
  end

  defp template__1419(rest, acc, stack, context, line, offset) do
    template__1417(rest, acc, stack, context, line, offset)
  end

  defp template__1418(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1420(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1420(rest, acc, stack, context, line, offset) do
    template__1421(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1421(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1422(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1421(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1422(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1422(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1423(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1422(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1423(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1424(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1424(rest, acc, stack, context, line, offset) do
    template__1425(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1425(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1426(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1425(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1426(rest, acc, stack, context, line, offset) do
    template__1427(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1427(rest, acc, stack, context, line, offset) do
    template__1428(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1428(rest, acc, stack, context, line, offset) do
    template__1430(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1430(rest, acc, stack, context, line, offset) do
    template__1431(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1431(rest, acc, stack, context, line, offset) do
    template__1433(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1433(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1434(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1433(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1432(rest, acc, stack, context, line, offset)
  end

  defp template__1434(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1435(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1434(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1435(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1435(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1436(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1436(rest, acc, stack, context, line, offset) do
    template__1437(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1437(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1439(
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

  defp template__1437(rest, acc, stack, context, line, offset) do
    template__1438(rest, acc, stack, context, line, offset)
  end

  defp template__1439(rest, acc, stack, context, line, offset) do
    template__1437(rest, acc, stack, context, line, offset)
  end

  defp template__1438(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1440(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1440(rest, acc, stack, context, line, offset) do
    template__1441(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1441(<<"endraw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1442(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1441(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1432(rest, acc, stack, context, line, offset)
  end

  defp template__1442(rest, acc, stack, context, line, offset) do
    template__1443(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1443(rest, acc, stack, context, line, offset) do
    template__1450(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1446(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1447(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1446(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1444(rest, acc, stack, context, line, offset)
  end

  defp template__1447(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1444(rest, acc, stack, context, line, offset)
  end

  defp template__1447(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1444(rest, acc, stack, context, line, offset)
  end

  defp template__1447(rest, acc, stack, context, line, offset) do
    template__1448(rest, acc, stack, context, line, offset)
  end

  defp template__1448(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1445(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1449(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1446(rest, [], stack, context, line, offset)
  end

  defp template__1450(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1451(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1450(rest, acc, stack, context, line, offset) do
    template__1449(rest, acc, stack, context, line, offset)
  end

  defp template__1451(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1445(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1445(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    template__1432(rest, acc, stack, context, line, offset)
  end

  defp template__1444(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1452(rest, acc, stack, context, line, offset)
  end

  defp template__1452(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1453(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1453(rest, acc, stack, context, line, offset) do
    template__1454(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1454(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1456(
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

  defp template__1454(rest, acc, stack, context, line, offset) do
    template__1455(rest, acc, stack, context, line, offset)
  end

  defp template__1456(rest, acc, stack, context, line, offset) do
    template__1454(rest, acc, stack, context, line, offset)
  end

  defp template__1455(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1457(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1457(rest, acc, stack, context, line, offset) do
    template__1458(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1458(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1459(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1458(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1459(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1459(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1460(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1459(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    template__1432(rest, acc, stack, context, line, offset)
  end

  defp template__1460(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1461(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1461(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1429(rest, acc, stack, context, line, offset)
  end

  defp template__1432(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1462(rest, acc, stack, context, line, offset)
  end

  defp template__1462(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1463(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp template__1462(rest, acc, stack, context, line, offset) do
    template__1429(rest, acc, stack, context, line, offset)
  end

  defp template__1429(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1464(rest, acc, stack, context, line, offset)
  end

  defp template__1463(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__1430(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1464(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1465(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1465(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1466(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1466(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1467(rest, [body: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1467(rest, acc, stack, context, line, offset) do
    template__1468(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1468(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1469(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1468(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1469(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1470(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1469(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1470(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1470(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1471(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1471(rest, acc, stack, context, line, offset) do
    template__1472(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1472(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1474(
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

  defp template__1472(rest, acc, stack, context, line, offset) do
    template__1473(rest, acc, stack, context, line, offset)
  end

  defp template__1474(rest, acc, stack, context, line, offset) do
    template__1472(rest, acc, stack, context, line, offset)
  end

  defp template__1473(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1475(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1475(rest, acc, stack, context, line, offset) do
    template__1476(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1476(<<"endraw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1477(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp template__1476(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1477(rest, acc, stack, context, line, offset) do
    template__1478(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp template__1478(rest, acc, stack, context, line, offset) do
    template__1485(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp template__1481(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    template__1482(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1481(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1479(rest, acc, stack, context, line, offset)
  end

  defp template__1482(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1479(rest, acc, stack, context, line, offset)
  end

  defp template__1482(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    template__1479(rest, acc, stack, context, line, offset)
  end

  defp template__1482(rest, acc, stack, context, line, offset) do
    template__1483(rest, acc, stack, context, line, offset)
  end

  defp template__1483(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1480(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1484(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    template__1481(rest, [], stack, context, line, offset)
  end

  defp template__1485(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    template__1486(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1485(rest, acc, stack, context, line, offset) do
    template__1484(rest, acc, stack, context, line, offset)
  end

  defp template__1486(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__1480(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1480(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1479(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1487(rest, acc, stack, context, line, offset)
  end

  defp template__1487(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1488(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1488(rest, acc, stack, context, line, offset) do
    template__1489(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1489(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    template__1491(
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

  defp template__1489(rest, acc, stack, context, line, offset) do
    template__1490(rest, acc, stack, context, line, offset)
  end

  defp template__1491(rest, acc, stack, context, line, offset) do
    template__1489(rest, acc, stack, context, line, offset)
  end

  defp template__1490(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1492(rest, [] ++ acc, stack, context, line, offset)
  end

  defp template__1492(rest, acc, stack, context, line, offset) do
    template__1493(rest, [], [acc | stack], context, line, offset)
  end

  defp template__1493(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1494(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp template__1493(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1494(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1494(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1495(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp template__1494(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    template__1391(rest, acc, stack, context, line, offset)
  end

  defp template__1495(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1496(
      rest,
      [Enum.join(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1496(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    template__1497(
      rest,
      [{:lists.reverse(user_acc), offset}] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp template__1497(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    template__1498(rest, [raw: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp template__1498(rest, acc, [_, previous_acc | stack], context, line, offset) do
    template__3(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp template__1(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    template__1499(rest, acc, stack, context, line, offset)
  end

  defp template__3(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    template__2(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp template__1499(<<""::binary>>, acc, stack, context, comb__line, comb__offset) do
    template__1500("", [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp template__1499(rest, _acc, _stack, context, line, offset) do
    {:error, "expected end of string", rest, context, line, offset}
  end

  defp template__1500(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp comment__0(rest, acc, stack, context, line, offset) do
    comment__1(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__1(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__2(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp comment__1(rest, _acc, _stack, context, line, offset) do
    {:error, "expected nothing", rest, context, line, offset}
  end

  defp comment__2(rest, acc, stack, context, line, offset) do
    comment__3(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__3(rest, acc, stack, context, line, offset) do
    comment__4(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__4(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__5(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__4(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{%\"", rest, context, line, offset}
  end

  defp comment__5(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__6(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__5(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__6(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp comment__6(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__7(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp comment__7(rest, acc, stack, context, line, offset) do
    comment__8(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__8(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__10(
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

  defp comment__8(rest, acc, stack, context, line, offset) do
    comment__9(rest, acc, stack, context, line, offset)
  end

  defp comment__10(rest, acc, stack, context, line, offset) do
    comment__8(rest, acc, stack, context, line, offset)
  end

  defp comment__9(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__11(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__11(rest, acc, stack, context, line, offset) do
    comment__12(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__12(<<"comment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__13(rest, acc, stack, context, comb__line, comb__offset + 7)
  end

  defp comment__12(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"comment\"", rest, context, line, offset}
  end

  defp comment__13(rest, acc, stack, context, line, offset) do
    comment__14(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__14(rest, acc, stack, context, line, offset) do
    comment__21(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__17(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__18(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__17(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__15(rest, acc, stack, context, line, offset)
  end

  defp comment__18(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__15(rest, acc, stack, context, line, offset)
  end

  defp comment__18(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__15(rest, acc, stack, context, line, offset)
  end

  defp comment__18(rest, acc, stack, context, line, offset) do
    comment__19(rest, acc, stack, context, line, offset)
  end

  defp comment__19(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__16(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__20(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__17(rest, [], stack, context, line, offset)
  end

  defp comment__21(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__22(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__21(rest, acc, stack, context, line, offset) do
    comment__20(rest, acc, stack, context, line, offset)
  end

  defp comment__22(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__16(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__16(_, _, [{rest, _acc, context, line, offset} | _stack], _, _, _) do
    {:error,
     "did not expect ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\" or ASCII character equal to \"-\", followed by string \"}}\" or string \"%}\"",
     rest, context, line, offset}
  end

  defp comment__15(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__23(rest, acc, stack, context, line, offset)
  end

  defp comment__23(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__24(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__24(rest, acc, stack, context, line, offset) do
    comment__25(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__25(rest, acc, stack, context, line, offset) do
    comment__27(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__27(rest, acc, stack, context, line, offset) do
    comment__28(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__28(rest, acc, stack, context, line, offset) do
    comment__30(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__30(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__31(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__30(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__31(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__31(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__32(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__31(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__29(rest, acc, stack, context, line, offset)
  end

  defp comment__32(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__33(rest, acc, stack, context, line, offset)
  end

  defp comment__33(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__26(rest, acc, stack, context, line, offset)
  end

  defp comment__29(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__34(rest, acc, stack, context, line, offset)
  end

  defp comment__34(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__35(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__34(rest, acc, stack, context, line, offset) do
    comment__26(rest, acc, stack, context, line, offset)
  end

  defp comment__26(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__36(rest, acc, stack, context, line, offset)
  end

  defp comment__35(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__27(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__36(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__37(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__37(rest, acc, stack, context, line, offset) do
    comment__38(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__38(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__39(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__38(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__39(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp comment__39(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__40(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__39(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp comment__40(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__41(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp comment__41(rest, acc, stack, context, line, offset) do
    comment__42(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__42(rest, acc, stack, context, line, offset) do
    comment__44(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__44(rest, acc, stack, context, line, offset) do
    comment__173(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__46(rest, acc, stack, context, line, offset) do
    comment__47(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__47(rest, acc, stack, context, line, offset) do
    comment__149(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__49(rest, acc, stack, context, line, offset) do
    comment__50(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__50(rest, acc, stack, context, line, offset) do
    comment__52(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__52(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__53(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__52(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__51(rest, acc, stack, context, line, offset)
  end

  defp comment__53(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__54(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__53(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__54(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__54(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__55(rest, acc, stack, context, line, offset)
  end

  defp comment__55(rest, acc, stack, context, line, offset) do
    comment__56(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__56(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__58(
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

  defp comment__56(rest, acc, stack, context, line, offset) do
    comment__57(rest, acc, stack, context, line, offset)
  end

  defp comment__58(rest, acc, stack, context, line, offset) do
    comment__56(rest, acc, stack, context, line, offset)
  end

  defp comment__57(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__59(rest, acc, stack, context, line, offset)
  end

  defp comment__59(rest, acc, stack, context, line, offset) do
    comment__60(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__60(<<"endcomment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__61(rest, acc, stack, context, comb__line, comb__offset + 10)
  end

  defp comment__60(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__51(rest, acc, stack, context, line, offset)
  end

  defp comment__61(rest, acc, stack, context, line, offset) do
    comment__62(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__62(rest, acc, stack, context, line, offset) do
    comment__69(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__65(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__66(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__65(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__63(rest, acc, stack, context, line, offset)
  end

  defp comment__66(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__63(rest, acc, stack, context, line, offset)
  end

  defp comment__66(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__63(rest, acc, stack, context, line, offset)
  end

  defp comment__66(rest, acc, stack, context, line, offset) do
    comment__67(rest, acc, stack, context, line, offset)
  end

  defp comment__67(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__64(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__68(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__65(rest, [], stack, context, line, offset)
  end

  defp comment__69(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__70(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__69(rest, acc, stack, context, line, offset) do
    comment__68(rest, acc, stack, context, line, offset)
  end

  defp comment__70(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__64(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__64(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    comment__51(rest, acc, stack, context, line, offset)
  end

  defp comment__63(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__71(rest, acc, stack, context, line, offset)
  end

  defp comment__71(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__72(rest, acc, stack, context, line, offset)
  end

  defp comment__72(rest, acc, stack, context, line, offset) do
    comment__73(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__73(rest, acc, stack, context, line, offset) do
    comment__75(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__75(rest, acc, stack, context, line, offset) do
    comment__76(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__76(rest, acc, stack, context, line, offset) do
    comment__78(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__78(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__79(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__78(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__79(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__79(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__80(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__79(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__77(rest, acc, stack, context, line, offset)
  end

  defp comment__80(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__81(rest, acc, stack, context, line, offset)
  end

  defp comment__81(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__74(rest, acc, stack, context, line, offset)
  end

  defp comment__77(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__82(rest, acc, stack, context, line, offset)
  end

  defp comment__82(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__83(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__82(rest, acc, stack, context, line, offset) do
    comment__74(rest, acc, stack, context, line, offset)
  end

  defp comment__74(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__84(rest, acc, stack, context, line, offset)
  end

  defp comment__83(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__75(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__84(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__85(rest, acc, stack, context, line, offset)
  end

  defp comment__85(rest, acc, stack, context, line, offset) do
    comment__86(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__86(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__87(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__86(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__87(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__87(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__88(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__87(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__51(rest, acc, stack, context, line, offset)
  end

  defp comment__88(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__89(rest, acc, stack, context, line, offset)
  end

  defp comment__89(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, _, _, acc | stack] = stack
    comment__43(rest, acc, stack, context, line, offset)
  end

  defp comment__51(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__90(rest, acc, stack, context, line, offset)
  end

  defp comment__90(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__91(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__90(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    comment__43(rest, acc, stack, context, line, offset)
  end

  defp comment__91(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__48(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__92(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__49(rest, [], stack, context, line, offset)
  end

  defp comment__93(rest, acc, stack, context, line, offset) do
    comment__94(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__94(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__95(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__94(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__92(rest, acc, stack, context, line, offset)
  end

  defp comment__95(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__96(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__95(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__96(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__96(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__97(rest, acc, stack, context, line, offset)
  end

  defp comment__97(rest, acc, stack, context, line, offset) do
    comment__98(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__98(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__100(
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

  defp comment__98(rest, acc, stack, context, line, offset) do
    comment__99(rest, acc, stack, context, line, offset)
  end

  defp comment__100(rest, acc, stack, context, line, offset) do
    comment__98(rest, acc, stack, context, line, offset)
  end

  defp comment__99(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__101(rest, acc, stack, context, line, offset)
  end

  defp comment__101(rest, acc, stack, context, line, offset) do
    comment__102(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__102(rest, acc, stack, context, line, offset) do
    comment__131(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__105(<<"raw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__106(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp comment__105(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__103(rest, acc, stack, context, line, offset)
  end

  defp comment__106(rest, acc, stack, context, line, offset) do
    comment__107(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__107(rest, acc, stack, context, line, offset) do
    comment__114(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__110(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__111(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__110(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__108(rest, acc, stack, context, line, offset)
  end

  defp comment__111(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__108(rest, acc, stack, context, line, offset)
  end

  defp comment__111(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__108(rest, acc, stack, context, line, offset)
  end

  defp comment__111(rest, acc, stack, context, line, offset) do
    comment__112(rest, acc, stack, context, line, offset)
  end

  defp comment__112(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__109(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__113(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__110(rest, [], stack, context, line, offset)
  end

  defp comment__114(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__115(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__114(rest, acc, stack, context, line, offset) do
    comment__113(rest, acc, stack, context, line, offset)
  end

  defp comment__115(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__109(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__109(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, acc | stack] = stack
    comment__103(rest, acc, stack, context, line, offset)
  end

  defp comment__108(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__116(rest, acc, stack, context, line, offset)
  end

  defp comment__116(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__104(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__117(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__105(rest, [], stack, context, line, offset)
  end

  defp comment__118(<<"comment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__119(rest, acc, stack, context, comb__line, comb__offset + 7)
  end

  defp comment__118(rest, acc, stack, context, line, offset) do
    comment__117(rest, acc, stack, context, line, offset)
  end

  defp comment__119(rest, acc, stack, context, line, offset) do
    comment__120(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__120(rest, acc, stack, context, line, offset) do
    comment__127(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__123(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__124(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__123(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__121(rest, acc, stack, context, line, offset)
  end

  defp comment__124(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__121(rest, acc, stack, context, line, offset)
  end

  defp comment__124(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__121(rest, acc, stack, context, line, offset)
  end

  defp comment__124(rest, acc, stack, context, line, offset) do
    comment__125(rest, acc, stack, context, line, offset)
  end

  defp comment__125(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__122(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__126(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__123(rest, [], stack, context, line, offset)
  end

  defp comment__127(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__128(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__127(rest, acc, stack, context, line, offset) do
    comment__126(rest, acc, stack, context, line, offset)
  end

  defp comment__128(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__122(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__122(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__117(rest, acc, stack, context, line, offset)
  end

  defp comment__121(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__129(rest, acc, stack, context, line, offset)
  end

  defp comment__129(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__104(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__130(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__118(rest, [], stack, context, line, offset)
  end

  defp comment__131(<<"endcomment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__132(rest, acc, stack, context, comb__line, comb__offset + 10)
  end

  defp comment__131(rest, acc, stack, context, line, offset) do
    comment__130(rest, acc, stack, context, line, offset)
  end

  defp comment__132(rest, acc, stack, context, line, offset) do
    comment__133(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__133(rest, acc, stack, context, line, offset) do
    comment__140(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__136(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__137(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__136(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__134(rest, acc, stack, context, line, offset)
  end

  defp comment__137(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__134(rest, acc, stack, context, line, offset)
  end

  defp comment__137(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__134(rest, acc, stack, context, line, offset)
  end

  defp comment__137(rest, acc, stack, context, line, offset) do
    comment__138(rest, acc, stack, context, line, offset)
  end

  defp comment__138(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__135(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__139(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__136(rest, [], stack, context, line, offset)
  end

  defp comment__140(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__141(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__140(rest, acc, stack, context, line, offset) do
    comment__139(rest, acc, stack, context, line, offset)
  end

  defp comment__141(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__135(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__135(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__130(rest, acc, stack, context, line, offset)
  end

  defp comment__134(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__142(rest, acc, stack, context, line, offset)
  end

  defp comment__142(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__104(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__104(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__92(rest, acc, stack, context, line, offset)
  end

  defp comment__103(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__143(rest, acc, stack, context, line, offset)
  end

  defp comment__143(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    comment__144(rest, acc, stack, context, line, offset)
  end

  defp comment__143(rest, acc, stack, context, line, offset) do
    comment__145(rest, acc, stack, context, line, offset)
  end

  defp comment__145(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__146(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__145(rest, acc, stack, context, line, offset) do
    comment__144(rest, acc, stack, context, line, offset)
  end

  defp comment__146(rest, acc, stack, context, line, offset) do
    comment__143(rest, acc, stack, context, line, offset)
  end

  defp comment__144(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__147(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__144(rest, acc, stack, context, line, offset) do
    comment__92(rest, acc, stack, context, line, offset)
  end

  defp comment__147(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__48(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__148(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__93(rest, [], stack, context, line, offset)
  end

  defp comment__149(<<"{{", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__150(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__149(rest, acc, stack, context, line, offset) do
    comment__148(rest, acc, stack, context, line, offset)
  end

  defp comment__150(rest, acc, stack, context, line, offset) do
    comment__152(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__152(<<"}", _::binary>> = rest, acc, stack, context, line, offset) do
    comment__151(rest, acc, stack, context, line, offset)
  end

  defp comment__152(<<"{%", _::binary>> = rest, acc, stack, context, line, offset) do
    comment__151(rest, acc, stack, context, line, offset)
  end

  defp comment__152(rest, acc, stack, context, line, offset) do
    comment__153(rest, acc, stack, context, line, offset)
  end

  defp comment__153(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__154(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__153(rest, acc, stack, context, line, offset) do
    comment__151(rest, acc, stack, context, line, offset)
  end

  defp comment__151(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__155(rest, acc, stack, context, line, offset)
  end

  defp comment__154(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__152(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__155(rest, acc, stack, context, line, offset) do
    comment__164(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__157(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__158(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__157(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__148(rest, acc, stack, context, line, offset)
  end

  defp comment__158(<<"%}", _::binary>> = rest, acc, stack, context, line, offset) do
    comment__159(rest, acc, stack, context, line, offset)
  end

  defp comment__158(rest, acc, stack, context, line, offset) do
    comment__160(rest, acc, stack, context, line, offset)
  end

  defp comment__160(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__161(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__160(rest, acc, stack, context, line, offset) do
    comment__159(rest, acc, stack, context, line, offset)
  end

  defp comment__161(rest, acc, stack, context, line, offset) do
    comment__158(rest, acc, stack, context, line, offset)
  end

  defp comment__159(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__162(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__159(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__148(rest, acc, stack, context, line, offset)
  end

  defp comment__162(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__156(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__163(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__157(rest, [], stack, context, line, offset)
  end

  defp comment__164(<<"}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__165(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__164(rest, acc, stack, context, line, offset) do
    comment__163(rest, acc, stack, context, line, offset)
  end

  defp comment__165(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__156(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__156(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__48(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__48(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__166(rest, acc, stack, context, line, offset)
  end

  defp comment__166(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__167(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__46(rest, [], stack, context, line, offset)
  end

  defp comment__168(rest, acc, stack, context, line, offset) do
    comment__169(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__169(rest, acc, stack, context, line, offset) do
    case comment__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        comment__170(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [acc | stack] = stack
        comment__167(rest, acc, stack, context, line, offset)
    end
  end

  defp comment__170(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__171(rest, acc, stack, context, line, offset)
  end

  defp comment__171(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__172(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__168(rest, [], stack, context, line, offset)
  end

  defp comment__173(rest, acc, stack, context, line, offset) do
    comment__174(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__174(rest, acc, stack, context, line, offset) do
    comment__175(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__175(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__176(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__175(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__176(rest, acc, stack, context, line, offset) do
    comment__177(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__177(rest, acc, stack, context, line, offset) do
    comment__178(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__178(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__179(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__178(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__179(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__180(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__179(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__180(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__180(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__181(rest, acc, stack, context, line, offset)
  end

  defp comment__181(rest, acc, stack, context, line, offset) do
    comment__182(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__182(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__184(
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

  defp comment__182(rest, acc, stack, context, line, offset) do
    comment__183(rest, acc, stack, context, line, offset)
  end

  defp comment__184(rest, acc, stack, context, line, offset) do
    comment__182(rest, acc, stack, context, line, offset)
  end

  defp comment__183(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__185(rest, acc, stack, context, line, offset)
  end

  defp comment__185(rest, acc, stack, context, line, offset) do
    comment__186(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__186(<<"raw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__187(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp comment__186(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__187(rest, acc, stack, context, line, offset) do
    comment__188(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__188(rest, acc, stack, context, line, offset) do
    comment__195(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__191(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__192(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__191(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__189(rest, acc, stack, context, line, offset)
  end

  defp comment__192(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__189(rest, acc, stack, context, line, offset)
  end

  defp comment__192(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__189(rest, acc, stack, context, line, offset)
  end

  defp comment__192(rest, acc, stack, context, line, offset) do
    comment__193(rest, acc, stack, context, line, offset)
  end

  defp comment__193(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__190(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__194(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__191(rest, [], stack, context, line, offset)
  end

  defp comment__195(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__196(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__195(rest, acc, stack, context, line, offset) do
    comment__194(rest, acc, stack, context, line, offset)
  end

  defp comment__196(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__190(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__190(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__189(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__197(rest, acc, stack, context, line, offset)
  end

  defp comment__197(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__198(rest, acc, stack, context, line, offset)
  end

  defp comment__198(rest, acc, stack, context, line, offset) do
    comment__199(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__199(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__201(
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

  defp comment__199(rest, acc, stack, context, line, offset) do
    comment__200(rest, acc, stack, context, line, offset)
  end

  defp comment__201(rest, acc, stack, context, line, offset) do
    comment__199(rest, acc, stack, context, line, offset)
  end

  defp comment__200(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__202(rest, acc, stack, context, line, offset)
  end

  defp comment__202(rest, acc, stack, context, line, offset) do
    comment__203(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__203(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__204(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__203(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__204(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__204(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__205(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__204(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__205(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__206(rest, acc, stack, context, line, offset)
  end

  defp comment__206(rest, acc, stack, context, line, offset) do
    comment__207(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__207(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__208(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__207(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__208(rest, acc, stack, context, line, offset) do
    comment__209(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__209(rest, acc, stack, context, line, offset) do
    comment__210(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__210(rest, acc, stack, context, line, offset) do
    comment__212(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__212(rest, acc, stack, context, line, offset) do
    comment__213(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__213(rest, acc, stack, context, line, offset) do
    comment__215(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__215(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__216(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__215(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__214(rest, acc, stack, context, line, offset)
  end

  defp comment__216(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__217(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__216(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__217(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__217(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__218(rest, acc, stack, context, line, offset)
  end

  defp comment__218(rest, acc, stack, context, line, offset) do
    comment__219(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__219(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__221(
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

  defp comment__219(rest, acc, stack, context, line, offset) do
    comment__220(rest, acc, stack, context, line, offset)
  end

  defp comment__221(rest, acc, stack, context, line, offset) do
    comment__219(rest, acc, stack, context, line, offset)
  end

  defp comment__220(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__222(rest, acc, stack, context, line, offset)
  end

  defp comment__222(rest, acc, stack, context, line, offset) do
    comment__223(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__223(<<"endraw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__224(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp comment__223(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__214(rest, acc, stack, context, line, offset)
  end

  defp comment__224(rest, acc, stack, context, line, offset) do
    comment__225(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__225(rest, acc, stack, context, line, offset) do
    comment__232(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__228(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__229(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__228(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__226(rest, acc, stack, context, line, offset)
  end

  defp comment__229(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__226(rest, acc, stack, context, line, offset)
  end

  defp comment__229(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__226(rest, acc, stack, context, line, offset)
  end

  defp comment__229(rest, acc, stack, context, line, offset) do
    comment__230(rest, acc, stack, context, line, offset)
  end

  defp comment__230(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__227(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__231(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__228(rest, [], stack, context, line, offset)
  end

  defp comment__232(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__233(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__232(rest, acc, stack, context, line, offset) do
    comment__231(rest, acc, stack, context, line, offset)
  end

  defp comment__233(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__227(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__227(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [acc | stack] = stack
    comment__214(rest, acc, stack, context, line, offset)
  end

  defp comment__226(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__234(rest, acc, stack, context, line, offset)
  end

  defp comment__234(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__235(rest, acc, stack, context, line, offset)
  end

  defp comment__235(rest, acc, stack, context, line, offset) do
    comment__236(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__236(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__238(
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

  defp comment__236(rest, acc, stack, context, line, offset) do
    comment__237(rest, acc, stack, context, line, offset)
  end

  defp comment__238(rest, acc, stack, context, line, offset) do
    comment__236(rest, acc, stack, context, line, offset)
  end

  defp comment__237(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__239(rest, acc, stack, context, line, offset)
  end

  defp comment__239(rest, acc, stack, context, line, offset) do
    comment__240(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__240(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__241(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__240(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__241(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__241(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__242(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__241(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__214(rest, acc, stack, context, line, offset)
  end

  defp comment__242(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__243(rest, acc, stack, context, line, offset)
  end

  defp comment__243(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__211(rest, acc, stack, context, line, offset)
  end

  defp comment__214(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__244(rest, acc, stack, context, line, offset)
  end

  defp comment__244(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__245(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__244(rest, acc, stack, context, line, offset) do
    comment__211(rest, acc, stack, context, line, offset)
  end

  defp comment__211(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__246(rest, acc, stack, context, line, offset)
  end

  defp comment__245(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__212(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__246(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__247(rest, acc, stack, context, line, offset)
  end

  defp comment__247(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__248(rest, acc, stack, context, line, offset)
  end

  defp comment__248(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__249(rest, acc, stack, context, line, offset)
  end

  defp comment__249(rest, acc, stack, context, line, offset) do
    comment__250(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__250(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__251(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__250(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__251(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__252(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__251(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__252(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__252(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__253(rest, acc, stack, context, line, offset)
  end

  defp comment__253(rest, acc, stack, context, line, offset) do
    comment__254(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__254(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__256(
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

  defp comment__254(rest, acc, stack, context, line, offset) do
    comment__255(rest, acc, stack, context, line, offset)
  end

  defp comment__256(rest, acc, stack, context, line, offset) do
    comment__254(rest, acc, stack, context, line, offset)
  end

  defp comment__255(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__257(rest, acc, stack, context, line, offset)
  end

  defp comment__257(rest, acc, stack, context, line, offset) do
    comment__258(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__258(<<"endraw", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__259(rest, acc, stack, context, comb__line, comb__offset + 6)
  end

  defp comment__258(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__259(rest, acc, stack, context, line, offset) do
    comment__260(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__260(rest, acc, stack, context, line, offset) do
    comment__267(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__263(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__264(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__263(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__261(rest, acc, stack, context, line, offset)
  end

  defp comment__264(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__261(rest, acc, stack, context, line, offset)
  end

  defp comment__264(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__261(rest, acc, stack, context, line, offset)
  end

  defp comment__264(rest, acc, stack, context, line, offset) do
    comment__265(rest, acc, stack, context, line, offset)
  end

  defp comment__265(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__262(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__266(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__263(rest, [], stack, context, line, offset)
  end

  defp comment__267(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__268(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__267(rest, acc, stack, context, line, offset) do
    comment__266(rest, acc, stack, context, line, offset)
  end

  defp comment__268(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__262(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__262(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__261(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__269(rest, acc, stack, context, line, offset)
  end

  defp comment__269(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__270(rest, acc, stack, context, line, offset)
  end

  defp comment__270(rest, acc, stack, context, line, offset) do
    comment__271(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__271(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__273(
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

  defp comment__271(rest, acc, stack, context, line, offset) do
    comment__272(rest, acc, stack, context, line, offset)
  end

  defp comment__273(rest, acc, stack, context, line, offset) do
    comment__271(rest, acc, stack, context, line, offset)
  end

  defp comment__272(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__274(rest, acc, stack, context, line, offset)
  end

  defp comment__274(rest, acc, stack, context, line, offset) do
    comment__275(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__275(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__276(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__275(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__276(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__276(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__277(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__276(rest, _acc, stack, context, line, offset) do
    [_, _, _, acc | stack] = stack
    comment__172(rest, acc, stack, context, line, offset)
  end

  defp comment__277(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__278(rest, acc, stack, context, line, offset)
  end

  defp comment__278(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__279(rest, acc, stack, context, line, offset)
  end

  defp comment__279(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__280(rest, acc, stack, context, line, offset)
  end

  defp comment__280(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__281(rest, acc, stack, context, line, offset)
  end

  defp comment__281(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__43(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__282(rest, acc, stack, context, line, offset)
  end

  defp comment__45(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__44(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__282(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__283(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__283(rest, acc, stack, context, line, offset) do
    comment__284(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__284(<<"{%", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__285(rest, ["{%"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__284(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"{%\"", rest, context, line, offset}
  end

  defp comment__285(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__286(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__285(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__286(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp comment__286(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__287(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp comment__287(rest, acc, stack, context, line, offset) do
    comment__288(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__288(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    comment__290(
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

  defp comment__288(rest, acc, stack, context, line, offset) do
    comment__289(rest, acc, stack, context, line, offset)
  end

  defp comment__290(rest, acc, stack, context, line, offset) do
    comment__288(rest, acc, stack, context, line, offset)
  end

  defp comment__289(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__291(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__291(rest, acc, stack, context, line, offset) do
    comment__292(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__292(<<"endcomment", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__293(rest, acc, stack, context, comb__line, comb__offset + 10)
  end

  defp comment__292(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"endcomment\"", rest, context, line, offset}
  end

  defp comment__293(rest, acc, stack, context, line, offset) do
    comment__294(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__294(rest, acc, stack, context, line, offset) do
    comment__301(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp comment__297(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    comment__298(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__297(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__295(rest, acc, stack, context, line, offset)
  end

  defp comment__298(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__295(rest, acc, stack, context, line, offset)
  end

  defp comment__298(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    comment__295(rest, acc, stack, context, line, offset)
  end

  defp comment__298(rest, acc, stack, context, line, offset) do
    comment__299(rest, acc, stack, context, line, offset)
  end

  defp comment__299(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__296(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__300(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    comment__297(rest, [], stack, context, line, offset)
  end

  defp comment__301(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    comment__302(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__301(rest, acc, stack, context, line, offset) do
    comment__300(rest, acc, stack, context, line, offset)
  end

  defp comment__302(rest, acc, [_, previous_acc | stack], context, line, offset) do
    comment__296(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp comment__296(_, _, [{rest, _acc, context, line, offset} | _stack], _, _, _) do
    {:error,
     "did not expect ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\" or ASCII character equal to \"-\", followed by string \"}}\" or string \"%}\"",
     rest, context, line, offset}
  end

  defp comment__295(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__303(rest, acc, stack, context, line, offset)
  end

  defp comment__303(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__304(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__304(rest, acc, stack, context, line, offset) do
    comment__305(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__305(rest, acc, stack, context, line, offset) do
    comment__307(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__307(rest, acc, stack, context, line, offset) do
    comment__308(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp comment__308(rest, acc, stack, context, line, offset) do
    comment__310(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__310(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__311(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__310(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__311(rest, acc, stack, context, comb__line, comb__offset)
  end

  defp comment__311(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__312(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__311(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    comment__309(rest, acc, stack, context, line, offset)
  end

  defp comment__312(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__313(rest, acc, stack, context, line, offset)
  end

  defp comment__313(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__306(rest, acc, stack, context, line, offset)
  end

  defp comment__309(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__314(rest, acc, stack, context, line, offset)
  end

  defp comment__314(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__315(
      rest,
      acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp comment__314(rest, acc, stack, context, line, offset) do
    comment__306(rest, acc, stack, context, line, offset)
  end

  defp comment__306(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    comment__316(rest, acc, stack, context, line, offset)
  end

  defp comment__315(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    comment__307(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp comment__316(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__317(rest, [] ++ acc, stack, context, line, offset)
  end

  defp comment__317(rest, acc, stack, context, line, offset) do
    comment__318(rest, [], [acc | stack], context, line, offset)
  end

  defp comment__318(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__319(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp comment__318(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__319(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp comment__319(<<"%}", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    comment__320(rest, ["%}"] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp comment__319(rest, _acc, _stack, context, line, offset) do
    {:error, "expected string \"%}\"", rest, context, line, offset}
  end

  defp comment__320(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__321(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp comment__321(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__322(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp comment__322(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    comment__323(rest, [comment: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp comment__323(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp condition__0(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        condition__1(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp condition__1(rest, acc, stack, context, line, offset) do
    condition__5(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__3(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__2(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__4(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__3(rest, [], stack, context, line, offset)
  end

  defp condition__5(rest, acc, stack, context, line, offset) do
    condition__6(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__6(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    condition__8(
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

  defp condition__6(rest, acc, stack, context, line, offset) do
    condition__7(rest, acc, stack, context, line, offset)
  end

  defp condition__8(rest, acc, stack, context, line, offset) do
    condition__6(rest, acc, stack, context, line, offset)
  end

  defp condition__7(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__9(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__9(rest, acc, stack, context, line, offset) do
    condition__10(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__10(rest, acc, stack, context, line, offset) do
    condition__43(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__12(<<"contains", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__13(rest, acc, stack, context, comb__line, comb__offset + 8)
  end

  defp condition__12(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    condition__4(rest, acc, stack, context, line, offset)
  end

  defp condition__13(rest, acc, stack, context, line, offset) do
    condition__14(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp condition__14(rest, acc, stack, context, line, offset) do
    condition__21(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__17(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    condition__18(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__17(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__15(rest, acc, stack, context, line, offset)
  end

  defp condition__18(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__15(rest, acc, stack, context, line, offset)
  end

  defp condition__18(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__15(rest, acc, stack, context, line, offset)
  end

  defp condition__18(rest, acc, stack, context, line, offset) do
    condition__19(rest, acc, stack, context, line, offset)
  end

  defp condition__19(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__16(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__20(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__17(rest, [], stack, context, line, offset)
  end

  defp condition__21(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    condition__22(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__21(rest, acc, stack, context, line, offset) do
    condition__20(rest, acc, stack, context, line, offset)
  end

  defp condition__22(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__16(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__16(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    condition__4(rest, acc, stack, context, line, offset)
  end

  defp condition__15(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    condition__23(rest, acc, stack, context, line, offset)
  end

  defp condition__23(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__24(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__12(rest, [], stack, context, line, offset)
  end

  defp condition__25(<<">", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__26(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__25(rest, acc, stack, context, line, offset) do
    condition__24(rest, acc, stack, context, line, offset)
  end

  defp condition__26(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__27(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__25(rest, [], stack, context, line, offset)
  end

  defp condition__28(<<"<", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__29(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__28(rest, acc, stack, context, line, offset) do
    condition__27(rest, acc, stack, context, line, offset)
  end

  defp condition__29(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__30(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__28(rest, [], stack, context, line, offset)
  end

  defp condition__31(<<">=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__32(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__31(rest, acc, stack, context, line, offset) do
    condition__30(rest, acc, stack, context, line, offset)
  end

  defp condition__32(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__33(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__31(rest, [], stack, context, line, offset)
  end

  defp condition__34(<<"<=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__35(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__34(rest, acc, stack, context, line, offset) do
    condition__33(rest, acc, stack, context, line, offset)
  end

  defp condition__35(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__36(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__34(rest, [], stack, context, line, offset)
  end

  defp condition__37(<<"<>", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__38(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__37(rest, acc, stack, context, line, offset) do
    condition__36(rest, acc, stack, context, line, offset)
  end

  defp condition__38(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__39(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__37(rest, [], stack, context, line, offset)
  end

  defp condition__40(<<"!=", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__41(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__40(rest, acc, stack, context, line, offset) do
    condition__39(rest, acc, stack, context, line, offset)
  end

  defp condition__41(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__42(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__40(rest, [], stack, context, line, offset)
  end

  defp condition__43(<<"==", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__44(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__43(rest, acc, stack, context, line, offset) do
    condition__42(rest, acc, stack, context, line, offset)
  end

  defp condition__44(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__11(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__45(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__45(rest, acc, stack, context, line, offset) do
    condition__46(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__46(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    condition__48(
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

  defp condition__46(rest, acc, stack, context, line, offset) do
    condition__47(rest, acc, stack, context, line, offset)
  end

  defp condition__48(rest, acc, stack, context, line, offset) do
    condition__46(rest, acc, stack, context, line, offset)
  end

  defp condition__47(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__49(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__49(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        condition__50(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        condition__4(rest, acc, stack, context, line, offset)
    end
  end

  defp condition__50(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__2(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__2(rest, acc, stack, context, line, offset) do
    condition__54(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__52(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__51(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__53(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__52(rest, [], stack, context, line, offset)
  end

  defp condition__54(rest, acc, stack, context, line, offset) do
    condition__55(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__55(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    condition__57(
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

  defp condition__55(rest, acc, stack, context, line, offset) do
    condition__56(rest, acc, stack, context, line, offset)
  end

  defp condition__57(rest, acc, stack, context, line, offset) do
    condition__55(rest, acc, stack, context, line, offset)
  end

  defp condition__56(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__58(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__58(rest, acc, stack, context, line, offset) do
    condition__59(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__59(rest, acc, stack, context, line, offset) do
    condition__74(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__61(<<"or", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__62(rest, acc, stack, context, comb__line, comb__offset + 2)
  end

  defp condition__61(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    condition__53(rest, acc, stack, context, line, offset)
  end

  defp condition__62(rest, acc, stack, context, line, offset) do
    condition__63(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp condition__63(rest, acc, stack, context, line, offset) do
    condition__70(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__66(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    condition__67(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__66(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__64(rest, acc, stack, context, line, offset)
  end

  defp condition__67(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__64(rest, acc, stack, context, line, offset)
  end

  defp condition__67(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__64(rest, acc, stack, context, line, offset)
  end

  defp condition__67(rest, acc, stack, context, line, offset) do
    condition__68(rest, acc, stack, context, line, offset)
  end

  defp condition__68(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__65(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__69(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__66(rest, [], stack, context, line, offset)
  end

  defp condition__70(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    condition__71(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__70(rest, acc, stack, context, line, offset) do
    condition__69(rest, acc, stack, context, line, offset)
  end

  defp condition__71(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__65(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__65(_, _, [{rest, _acc, context, line, offset} | stack], _, _, _) do
    [_, _, acc | stack] = stack
    condition__53(rest, acc, stack, context, line, offset)
  end

  defp condition__64(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    condition__72(rest, acc, stack, context, line, offset)
  end

  defp condition__72(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__60(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__73(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__61(rest, [], stack, context, line, offset)
  end

  defp condition__74(<<"and", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    condition__75(rest, acc, stack, context, comb__line, comb__offset + 3)
  end

  defp condition__74(rest, acc, stack, context, line, offset) do
    condition__73(rest, acc, stack, context, line, offset)
  end

  defp condition__75(rest, acc, stack, context, line, offset) do
    condition__76(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp condition__76(rest, acc, stack, context, line, offset) do
    condition__83(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp condition__79(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    condition__80(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__79(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__77(rest, acc, stack, context, line, offset)
  end

  defp condition__80(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__77(rest, acc, stack, context, line, offset)
  end

  defp condition__80(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    condition__77(rest, acc, stack, context, line, offset)
  end

  defp condition__80(rest, acc, stack, context, line, offset) do
    condition__81(rest, acc, stack, context, line, offset)
  end

  defp condition__81(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__78(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__82(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    condition__79(rest, [], stack, context, line, offset)
  end

  defp condition__83(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    condition__84(rest, acc, stack, context, comb__line, comb__offset + 1)
  end

  defp condition__83(rest, acc, stack, context, line, offset) do
    condition__82(rest, acc, stack, context, line, offset)
  end

  defp condition__84(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__78(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__78(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    condition__73(rest, acc, stack, context, line, offset)
  end

  defp condition__77(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    condition__85(rest, acc, stack, context, line, offset)
  end

  defp condition__85(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__60(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__60(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__86(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__86(rest, acc, stack, context, line, offset) do
    condition__87(rest, [], [acc | stack], context, line, offset)
  end

  defp condition__87(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    condition__89(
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

  defp condition__87(rest, acc, stack, context, line, offset) do
    condition__88(rest, acc, stack, context, line, offset)
  end

  defp condition__89(rest, acc, stack, context, line, offset) do
    condition__87(rest, acc, stack, context, line, offset)
  end

  defp condition__88(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    condition__90(rest, [] ++ acc, stack, context, line, offset)
  end

  defp condition__90(rest, acc, stack, context, line, offset) do
    case condition__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        condition__91(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        condition__53(rest, acc, stack, context, line, offset)
    end
  end

  defp condition__91(rest, acc, [_, previous_acc | stack], context, line, offset) do
    condition__51(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp condition__51(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp argument__0(rest, acc, stack, context, line, offset) do
    argument__60(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp argument__2(rest, acc, stack, context, line, offset) do
    case variable__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        argument__3(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = error ->
        error
    end
  end

  defp argument__3(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__4(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__2(rest, [], stack, context, line, offset)
  end

  defp argument__5(rest, acc, stack, context, line, offset) do
    argument__6(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__6(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__7(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp argument__6(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__4(rest, acc, stack, context, line, offset)
  end

  defp argument__7(rest, acc, stack, context, line, offset) do
    argument__8(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__8(<<"(", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__9(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__8(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    argument__4(rest, acc, stack, context, line, offset)
  end

  defp argument__9(rest, acc, stack, context, line, offset) do
    argument__10(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__10(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    argument__12(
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

  defp argument__10(rest, acc, stack, context, line, offset) do
    argument__11(rest, acc, stack, context, line, offset)
  end

  defp argument__12(rest, acc, stack, context, line, offset) do
    argument__10(rest, acc, stack, context, line, offset)
  end

  defp argument__11(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__13(rest, [] ++ acc, stack, context, line, offset)
  end

  defp argument__13(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        argument__14(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        argument__4(rest, acc, stack, context, line, offset)
    end
  end

  defp argument__14(rest, acc, stack, context, line, offset) do
    argument__15(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__15(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    argument__17(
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

  defp argument__15(rest, acc, stack, context, line, offset) do
    argument__16(rest, acc, stack, context, line, offset)
  end

  defp argument__17(rest, acc, stack, context, line, offset) do
    argument__15(rest, acc, stack, context, line, offset)
  end

  defp argument__16(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__18(rest, [] ++ acc, stack, context, line, offset)
  end

  defp argument__18(<<"..", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__19(rest, [] ++ acc, stack, context, comb__line, comb__offset + 2)
  end

  defp argument__18(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    argument__4(rest, acc, stack, context, line, offset)
  end

  defp argument__19(rest, acc, stack, context, line, offset) do
    argument__20(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__20(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    argument__22(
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

  defp argument__20(rest, acc, stack, context, line, offset) do
    argument__21(rest, acc, stack, context, line, offset)
  end

  defp argument__22(rest, acc, stack, context, line, offset) do
    argument__20(rest, acc, stack, context, line, offset)
  end

  defp argument__21(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__23(rest, [] ++ acc, stack, context, line, offset)
  end

  defp argument__23(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        argument__24(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, acc | stack] = stack
        argument__4(rest, acc, stack, context, line, offset)
    end
  end

  defp argument__24(rest, acc, stack, context, line, offset) do
    argument__25(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__25(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    argument__27(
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

  defp argument__25(rest, acc, stack, context, line, offset) do
    argument__26(rest, acc, stack, context, line, offset)
  end

  defp argument__27(rest, acc, stack, context, line, offset) do
    argument__25(rest, acc, stack, context, line, offset)
  end

  defp argument__26(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__28(rest, [] ++ acc, stack, context, line, offset)
  end

  defp argument__28(<<")", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__29(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__28(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    argument__4(rest, acc, stack, context, line, offset)
  end

  defp argument__29(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__30(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp argument__30(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__31(rest, [range: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp argument__31(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__32(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__5(rest, [], stack, context, line, offset)
  end

  defp argument__33(rest, acc, stack, context, line, offset) do
    argument__34(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__34(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__35(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp argument__34(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__32(rest, acc, stack, context, line, offset)
  end

  defp argument__35(rest, acc, stack, context, line, offset) do
    argument__36(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__36(rest, acc, stack, context, line, offset) do
    argument__37(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__37(rest, acc, stack, context, line, offset) do
    argument__38(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__38(<<"-", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__39(rest, ["-"] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__38(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__39(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp argument__39(rest, acc, stack, context, line, offset) do
    argument__40(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__40(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    argument__41(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__40(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, acc | stack] = stack
    argument__32(rest, acc, stack, context, line, offset)
  end

  defp argument__41(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    argument__43(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__41(rest, acc, stack, context, line, offset) do
    argument__42(rest, acc, stack, context, line, offset)
  end

  defp argument__43(rest, acc, stack, context, line, offset) do
    argument__41(rest, acc, stack, context, line, offset)
  end

  defp argument__42(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__44(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp argument__44(rest, acc, stack, context, line, offset) do
    argument__48(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp argument__46(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__47(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__46(rest, [], stack, context, line, offset)
  end

  defp argument__48(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__49(rest, ["."] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__48(rest, acc, stack, context, line, offset) do
    argument__47(rest, acc, stack, context, line, offset)
  end

  defp argument__49(rest, acc, stack, context, line, offset) do
    argument__50(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__50(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    argument__51(rest, [<<x0::integer>>] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__50(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__47(rest, acc, stack, context, line, offset)
  end

  defp argument__51(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 >= 48 and x0 <= 57 do
    argument__53(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__51(rest, acc, stack, context, line, offset) do
    argument__52(rest, acc, stack, context, line, offset)
  end

  defp argument__53(rest, acc, stack, context, line, offset) do
    argument__51(rest, acc, stack, context, line, offset)
  end

  defp argument__52(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__54(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp argument__54(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__45(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__45(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__55(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp argument__55(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__56(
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

  defp argument__56(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__57(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp argument__57(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__58(rest, [literal: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp argument__58(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__59(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__33(rest, [], stack, context, line, offset)
  end

  defp argument__60(rest, acc, stack, context, line, offset) do
    argument__61(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__61(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__62(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp argument__61(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__59(rest, acc, stack, context, line, offset)
  end

  defp argument__62(rest, acc, stack, context, line, offset) do
    argument__63(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__63(rest, acc, stack, context, line, offset) do
    argument__64(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__64(rest, acc, stack, context, line, offset) do
    argument__65(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__65(rest, acc, stack, context, line, offset) do
    argument__80(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp argument__67(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__68(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__67(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, _, acc | stack] = stack
    argument__59(rest, acc, stack, context, line, offset)
  end

  defp argument__68(rest, acc, stack, context, line, offset) do
    argument__72(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp argument__70(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__69(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__71(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__70(rest, [], stack, context, line, offset)
  end

  defp argument__72(rest, acc, stack, context, line, offset) do
    argument__73(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__73(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 34 do
    argument__74(
      rest,
      [<<x0::utf8>>] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp argument__73(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__71(rest, acc, stack, context, line, offset)
  end

  defp argument__74(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 34 do
    argument__76(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp argument__74(rest, acc, stack, context, line, offset) do
    argument__75(rest, acc, stack, context, line, offset)
  end

  defp argument__76(rest, acc, stack, context, line, offset) do
    argument__74(rest, acc, stack, context, line, offset)
  end

  defp argument__75(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__77(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp argument__77(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__69(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__69(<<"\"", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__78(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__69(rest, _acc, stack, context, line, offset) do
    [_, _, _, _, _, acc | stack] = stack
    argument__59(rest, acc, stack, context, line, offset)
  end

  defp argument__78(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__66(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__79(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__67(rest, [], stack, context, line, offset)
  end

  defp argument__80(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__81(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__80(rest, acc, stack, context, line, offset) do
    argument__79(rest, acc, stack, context, line, offset)
  end

  defp argument__81(rest, acc, stack, context, line, offset) do
    argument__85(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp argument__83(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__82(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__84(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    argument__83(rest, [], stack, context, line, offset)
  end

  defp argument__85(rest, acc, stack, context, line, offset) do
    argument__86(rest, [], [acc | stack], context, line, offset)
  end

  defp argument__86(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 39 do
    argument__87(
      rest,
      [<<x0::utf8>>] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp argument__86(rest, _acc, stack, context, line, offset) do
    [acc | stack] = stack
    argument__84(rest, acc, stack, context, line, offset)
  end

  defp argument__87(<<x0::utf8, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 !== 39 do
    argument__89(
      rest,
      [x0] ++ acc,
      stack,
      context,
      (
        line = comb__line

        case x0 do
          10 -> {elem(line, 0) + 1, comb__offset + byte_size(<<x0::utf8>>)}
          _ -> line
        end
      ),
      comb__offset + byte_size(<<x0::utf8>>)
    )
  end

  defp argument__87(rest, acc, stack, context, line, offset) do
    argument__88(rest, acc, stack, context, line, offset)
  end

  defp argument__89(rest, acc, stack, context, line, offset) do
    argument__87(rest, acc, stack, context, line, offset)
  end

  defp argument__88(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__90(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp argument__90(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__82(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__82(<<"'", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    argument__91(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp argument__82(rest, acc, stack, context, line, offset) do
    argument__79(rest, acc, stack, context, line, offset)
  end

  defp argument__91(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__66(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__66(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__92(rest, [Enum.join(:lists.reverse(user_acc))] ++ acc, stack, context, line, offset)
  end

  defp argument__92(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    argument__93(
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

  defp argument__93(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__94(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp argument__94(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    argument__95(rest, [literal: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp argument__95(rest, acc, [_, previous_acc | stack], context, line, offset) do
    argument__1(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp argument__1(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  defp variable__0(rest, acc, stack, context, line, offset) do
    variable__1(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__1(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__2(rest, [{[], comb__offset}] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp variable__1(rest, _acc, _stack, context, line, offset) do
    {:error, "expected nothing", rest, context, line, offset}
  end

  defp variable__2(rest, acc, stack, context, line, offset) do
    variable__3(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__3(rest, acc, stack, context, line, offset) do
    variable__8(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp variable__5(<<"[", _::binary>> = rest, acc, stack, context, line, offset) do
    variable__6(rest, acc, stack, context, line, offset)
  end

  defp variable__5(rest, _acc, _stack, context, line, offset) do
    {:error,
     "expected ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or equal to \"_\", followed by ASCII character in the range \"a\" to \"z\" or in the range \"A\" to \"Z\" or in the range \"0\" to \"9\" or equal to \"_\" or ASCII character equal to \"-\", followed by string \"}}\" or string \"%}\", followed by ASCII character equal to \"?\" or nothing or string \"[\"",
     rest, context, line, offset}
  end

  defp variable__6(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__4(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__7(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    variable__5(rest, [], stack, context, line, offset)
  end

  defp variable__8(rest, acc, stack, context, line, offset) do
    variable__9(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__9(rest, acc, stack, context, line, offset) do
    variable__10(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__10(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    variable__11(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__10(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__7(rest, acc, stack, context, line, offset)
  end

  defp variable__11(rest, acc, stack, context, line, offset) do
    variable__13(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp variable__13(rest, acc, stack, context, line, offset) do
    variable__19(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp variable__15(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    variable__16(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__15(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__12(rest, acc, stack, context, line, offset)
  end

  defp variable__16(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__12(rest, acc, stack, context, line, offset)
  end

  defp variable__16(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__12(rest, acc, stack, context, line, offset)
  end

  defp variable__16(rest, acc, stack, context, line, offset) do
    variable__17(rest, acc, stack, context, line, offset)
  end

  defp variable__17(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__14(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__18(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    variable__15(rest, [], stack, context, line, offset)
  end

  defp variable__19(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    variable__20(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__19(rest, acc, stack, context, line, offset) do
    variable__18(rest, acc, stack, context, line, offset)
  end

  defp variable__20(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__14(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__12(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    variable__21(rest, acc, stack, context, line, offset)
  end

  defp variable__14(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    variable__13(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp variable__21(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    variable__22(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__21(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__22(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp variable__22(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    variable__23(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp variable__23(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    variable__24(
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

  defp variable__24(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__4(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__4(rest, acc, stack, context, line, offset) do
    variable__26(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp variable__26(rest, acc, stack, context, line, offset) do
    variable__47(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp variable__28(rest, acc, stack, context, line, offset) do
    variable__29(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__29(rest, acc, stack, context, line, offset) do
    variable__30(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__30(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    variable__32(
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

  defp variable__30(rest, acc, stack, context, line, offset) do
    variable__31(rest, acc, stack, context, line, offset)
  end

  defp variable__32(rest, acc, stack, context, line, offset) do
    variable__30(rest, acc, stack, context, line, offset)
  end

  defp variable__31(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__33(rest, [] ++ acc, stack, context, line, offset)
  end

  defp variable__33(<<"[", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__34(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__33(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    variable__25(rest, acc, stack, context, line, offset)
  end

  defp variable__34(rest, acc, stack, context, line, offset) do
    variable__35(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__35(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    variable__37(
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

  defp variable__35(rest, acc, stack, context, line, offset) do
    variable__36(rest, acc, stack, context, line, offset)
  end

  defp variable__37(rest, acc, stack, context, line, offset) do
    variable__35(rest, acc, stack, context, line, offset)
  end

  defp variable__36(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__38(rest, [] ++ acc, stack, context, line, offset)
  end

  defp variable__38(rest, acc, stack, context, line, offset) do
    case argument__0(rest, acc, [], context, line, offset) do
      {:ok, acc, rest, context, line, offset} ->
        variable__39(rest, acc, stack, context, line, offset)

      {:error, _, _, _, _, _} = _error ->
        [_, _, acc | stack] = stack
        variable__25(rest, acc, stack, context, line, offset)
    end
  end

  defp variable__39(rest, acc, stack, context, line, offset) do
    variable__40(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__40(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    variable__42(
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

  defp variable__40(rest, acc, stack, context, line, offset) do
    variable__41(rest, acc, stack, context, line, offset)
  end

  defp variable__42(rest, acc, stack, context, line, offset) do
    variable__40(rest, acc, stack, context, line, offset)
  end

  defp variable__41(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__43(rest, [] ++ acc, stack, context, line, offset)
  end

  defp variable__43(<<"]", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__44(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__43(rest, _acc, stack, context, line, offset) do
    [_, _, acc | stack] = stack
    variable__25(rest, acc, stack, context, line, offset)
  end

  defp variable__44(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__45(rest, [bracket: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp variable__45(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__27(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__46(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    variable__28(rest, [], stack, context, line, offset)
  end

  defp variable__47(rest, acc, stack, context, line, offset) do
    variable__48(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__48(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    variable__50(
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

  defp variable__48(rest, acc, stack, context, line, offset) do
    variable__49(rest, acc, stack, context, line, offset)
  end

  defp variable__50(rest, acc, stack, context, line, offset) do
    variable__48(rest, acc, stack, context, line, offset)
  end

  defp variable__49(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__51(rest, [] ++ acc, stack, context, line, offset)
  end

  defp variable__51(<<".", rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__52(rest, [] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__51(rest, acc, stack, context, line, offset) do
    variable__46(rest, acc, stack, context, line, offset)
  end

  defp variable__52(rest, acc, stack, context, line, offset) do
    variable__53(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__53(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 32 or x0 === 9 or x0 === 10 or x0 === 13 or x0 === 12 or x0 === 11 do
    variable__55(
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

  defp variable__53(rest, acc, stack, context, line, offset) do
    variable__54(rest, acc, stack, context, line, offset)
  end

  defp variable__55(rest, acc, stack, context, line, offset) do
    variable__53(rest, acc, stack, context, line, offset)
  end

  defp variable__54(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__56(rest, [] ++ acc, stack, context, line, offset)
  end

  defp variable__56(rest, acc, stack, context, line, offset) do
    variable__57(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__57(rest, acc, stack, context, line, offset) do
    variable__58(rest, [], [acc | stack], context, line, offset)
  end

  defp variable__58(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or x0 === 95 do
    variable__59(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__58(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__46(rest, acc, stack, context, line, offset)
  end

  defp variable__59(rest, acc, stack, context, line, offset) do
    variable__61(rest, [], [{rest, acc, context, line, offset} | stack], context, line, offset)
  end

  defp variable__61(rest, acc, stack, context, line, offset) do
    variable__67(rest, [], [{rest, context, line, offset}, acc | stack], context, line, offset)
  end

  defp variable__63(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 45 do
    variable__64(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__63(rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__60(rest, acc, stack, context, line, offset)
  end

  defp variable__64(<<"}}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__60(rest, acc, stack, context, line, offset)
  end

  defp variable__64(<<"%}", _::binary>> = rest, _acc, stack, context, line, offset) do
    [_, acc | stack] = stack
    variable__60(rest, acc, stack, context, line, offset)
  end

  defp variable__64(rest, acc, stack, context, line, offset) do
    variable__65(rest, acc, stack, context, line, offset)
  end

  defp variable__65(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__62(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__66(_, _, [{rest, context, line, offset} | _] = stack, _, _, _) do
    variable__63(rest, [], stack, context, line, offset)
  end

  defp variable__67(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when (x0 >= 97 and x0 <= 122) or (x0 >= 65 and x0 <= 90) or (x0 >= 48 and x0 <= 57) or
              x0 === 95 do
    variable__68(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__67(rest, acc, stack, context, line, offset) do
    variable__66(rest, acc, stack, context, line, offset)
  end

  defp variable__68(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__62(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__60(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    variable__69(rest, acc, stack, context, line, offset)
  end

  defp variable__62(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    variable__61(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp variable__69(<<x0, rest::binary>>, acc, stack, context, comb__line, comb__offset)
       when x0 === 63 do
    variable__70(rest, [x0] ++ acc, stack, context, comb__line, comb__offset + 1)
  end

  defp variable__69(<<rest::binary>>, acc, stack, context, comb__line, comb__offset) do
    variable__70(rest, [] ++ acc, stack, context, comb__line, comb__offset)
  end

  defp variable__70(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    variable__71(
      rest,
      [List.to_string(:lists.reverse(user_acc))] ++ acc,
      stack,
      context,
      line,
      offset
    )
  end

  defp variable__71(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc

    variable__72(
      rest,
      [
        dot:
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

  defp variable__72(rest, acc, [_, previous_acc | stack], context, line, offset) do
    variable__27(rest, acc ++ previous_acc, stack, context, line, offset)
  end

  defp variable__25(_, _, [{rest, acc, context, line, offset} | stack], _, _, _) do
    variable__73(rest, acc, stack, context, line, offset)
  end

  defp variable__27(
         inner_rest,
         inner_acc,
         [{rest, acc, context, line, offset} | stack],
         inner_context,
         inner_line,
         inner_offset
       ) do
    _ = {rest, acc, context, line, offset}

    variable__26(
      inner_rest,
      [],
      [{inner_rest, inner_acc ++ acc, inner_context, inner_line, inner_offset} | stack],
      inner_context,
      inner_line,
      inner_offset
    )
  end

  defp variable__73(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__74(rest, [{:lists.reverse(user_acc), offset}] ++ acc, stack, context, line, offset)
  end

  defp variable__74(rest, user_acc, [acc | stack], context, line, offset) do
    _ = user_acc
    variable__75(rest, [variable: :lists.reverse(user_acc)] ++ acc, stack, context, line, offset)
  end

  defp variable__75(rest, acc, _stack, context, line, offset) do
    {:ok, acc, rest, context, line, offset}
  end

  def parse(source) do
    case template(source) do
      {:ok, nodes, "", _context, _line, _offset} -> {:ok, nodes}
      {:error, _reason, _rest, _context, _line, offset} -> {:error, offset}
    end
  end
end
