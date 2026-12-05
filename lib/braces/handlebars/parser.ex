defmodule Braces.Handlebars.Parser do
  @moduledoc false

  alias Braces.Handlebars.AST
  alias Braces.Handlebars.{Combinators, ParseError}
  alias Braces.Snippet

  @no_strip %{open: false, close: false}

  def parse(source) when is_binary(source) do
    ctx = %{source: source, lines: line_starts(source)}

    try do
      case Combinators.parse(source) do
        {:ok, program} ->
          {:ok, program(unpack(program), ctx)}

        {:error, offset, parsed} ->
          Enum.each(parsed, &check!(unpack(&1), ctx))
          {:error, syntax_error(offset, ctx)}
      end
    catch
      {:parse_error, message, loc} -> {:error, error(message, loc, source)}
    end
  end

  defp syntax_error(offset, %{source: source} = ctx) do
    position = position(ctx, offset)
    snippet = source |> binary_part(offset, min(20, byte_size(source) - offset))

    error(
      "Parse error on line #{position.line}, column #{position.column}: unexpected #{inspect(snippet)}",
      %{start: position, end: position},
      source
    )
  end

  defp unpack({tag, [{[], start}, {values, finish}]})
       when is_atom(tag) and is_integer(start) and is_integer(finish),
       do: {tag, unpack(values), {start, finish}}

  defp unpack({tag, values}) when is_atom(tag) and is_list(values), do: {tag, unpack(values)}
  defp unpack(values) when is_list(values), do: Enum.map(values, &unpack/1)
  defp unpack(value), do: value

  defp error(message, nil, _source), do: %ParseError{message: message, description: message}

  defp error(message, loc, source) do
    %ParseError{
      message: message <> Snippet.at_utf16_column(source, loc.start.line, loc.start.column),
      description: message,
      line: loc.start.line,
      column: loc.start.column,
      end_line: loc.end.line,
      end_column: loc.end.column
    }
  end

  defp program({:program, statements, _span}, ctx) do
    statements
    |> Enum.flat_map(&statement(&1, ctx))
    |> prepare_program(nil)
  end

  defp statement({:content, parts, span}, ctx) do
    case Enum.join(parts) do
      "" -> []
      text -> [%AST.ContentStatement{value: text, original: text, loc: loc(ctx, span)}]
    end
  end

  defp statement({:comment, [text], span}, ctx) do
    [
      %AST.CommentStatement{
        value: strip_comment(text),
        strip: strip_flags(text, text),
        loc: loc(ctx, span)
      }
    ]
  end

  defp statement({:mustache, [open | rest], span}, ctx) do
    {path, params, hash, [close]} = call(rest, ctx)
    [prepare_mustache(path, params, hash, open, strip_flags(open, close), loc(ctx, span))]
  end

  defp statement({:hash_mustache, [open, {:hash_literal, [hash], _}, close], span}, ctx) do
    loc = loc(ctx, span)
    literal = %AST.HashLiteral{pairs: hash(hash, ctx).pairs, loc: loc}
    [prepare_mustache(literal, [], nil, open, strip_flags(open, close), loc)]
  end

  defp statement({:partial, [open | rest], span}, ctx) do
    {name, params, hash, [close]} = call(rest, ctx)

    [
      %AST.PartialStatement{
        name: name,
        params: params,
        hash: hash,
        strip: strip_flags(open, close),
        loc: loc(ctx, span)
      }
    ]
  end

  defp statement({:partial_block, [open | rest], span}, ctx) do
    {name, params, hash, [open_close, program, close]} = call(rest, ctx)
    close = close_block(close, ctx)
    validate_close!(name, close)

    [
      %AST.PartialBlockStatement{
        name: name,
        params: params,
        hash: hash,
        program: program(program, ctx),
        open_strip: strip_flags(open, open_close),
        close_strip: close.strip,
        loc: loc(ctx, span)
      }
    ]
  end

  defp statement({:block, [open, program | rest], span}, ctx) do
    {chain, close} =
      case rest do
        [chain, close] -> {inverse_chain(chain, ctx), close}
        [close] -> {nil, close}
      end

    open = open_block(open, ctx)
    program = program(program, ctx)
    [prepare_block(open, program, chain, close_block(close, ctx), false, loc(ctx, span))]
  end

  defp statement({:inverted_block, [open, program | rest], span}, ctx) do
    {inverse, close} =
      case rest do
        [inverse, close] -> {inverse_chain(inverse, ctx), close}
        [close] -> {nil, close}
      end

    open = open_block(open, ctx)
    program = program(program, ctx)
    [prepare_block(open, program, inverse, close_block(close, ctx), true, loc(ctx, span))]
  end

  defp statement({:raw_block, ["{{{{" | rest], span}, ctx) do
    {path, params, hash, [{:contents, contents}, {:close, close}]} = call(rest, ctx)
    validate_close!(path, close)
    loc = loc(ctx, span)

    [
      %AST.BlockStatement{
        path: path,
        params: params,
        hash: hash,
        program: %AST.Program{body: Enum.flat_map(contents, &statement(&1, ctx)), loc: loc},
        open_strip: @no_strip,
        inverse_strip: @no_strip,
        close_strip: @no_strip,
        loc: loc
      }
    ]
  end

  defp open_block({:open, [open | rest], _span}, ctx) do
    {path, params, hash, rest} = call(rest, ctx)

    {block_params, close} =
      case rest do
        [{:block_params, ids}, close] -> {ids, close}
        [close] -> {nil, close}
      end

    %{
      open: open,
      path: path,
      params: params,
      hash: hash,
      block_params: block_params,
      strip: strip_flags(open, close)
    }
  end

  defp check!({:program, _statements, _span} = program, ctx), do: program(program, ctx)

  defp check!({:closed, [{:partial_open, [_open | rest]}, close]}, ctx) do
    {name, _params, _hash, _rest} = call(rest, ctx)
    validate_close!(name, close_block(close, ctx))
  end

  defp check!({:closed, [open, close]}, ctx),
    do: validate_close!(open_block(open, ctx).path, close_block(close, ctx))

  defp close_block({:close, [open, path, close], _span}, ctx) do
    %{path: expr(path, ctx), strip: strip_flags(open, close), chain: false}
  end

  defp inverse_chain({:inverse_and_program, [{:inverse, [text], _}, program], _span}, ctx) do
    %{strip: strip_flags(text, text), program: program(program, ctx), chain: false}
  end

  defp inverse_chain({:chain, [open, program | rest], span}, ctx) do
    open = open_block(open, ctx)
    program = program(program, ctx)

    nested =
      case rest do
        [chain] -> inverse_chain(chain, ctx)
        [] -> nil
      end

    inverse = prepare_block(open, program, nested, nested, false, loc(ctx, span))

    %{
      strip: open.strip,
      program: %{prepare_program([inverse], program.loc) | chained: true},
      chain: true
    }
  end

  defp call([expr, {:params, params} | rest], ctx) do
    {hash, rest} =
      case rest do
        [{:hash, _, _} = hash | rest] -> {hash(hash, ctx), rest}
        rest -> {nil, rest}
      end

    {expr(expr, ctx), Enum.map(params, &expr(&1, ctx)), hash, rest}
  end

  defp hash({:hash, pairs, span}, ctx) do
    pairs =
      Enum.map(pairs, fn {:pair, [{:id, key}, value], pair_span} ->
        %AST.HashPair{key: id(key), value: expr(value, ctx), loc: loc(ctx, pair_span)}
      end)

    %AST.Hash{pairs: pairs, loc: loc(ctx, span)}
  end

  defp expr({:path, segments, span}, ctx),
    do: prepare_path(false, nil, path_segments(segments), loc(ctx, span))

  defp expr({:data_path, segments, span}, ctx),
    do: prepare_path(true, nil, path_segments(segments), loc(ctx, span))

  defp expr({:sexpr_path, [sexpr, {:sep, separator} | segments], span}, ctx) do
    [first | rest] = path_segments(segments)
    segments = [%{first | separator: separator} | rest]
    prepare_path(false, expr(sexpr, ctx), segments, loc(ctx, span))
  end

  defp expr({:sexpr, [{:hash_literal, [hash], _}], span}, ctx),
    do: %AST.HashLiteral{pairs: hash(hash, ctx).pairs, loc: loc(ctx, span)}

  defp expr({:sexpr, [{:call, call}], span}, ctx) do
    {path, params, hash, []} = call(call, ctx)
    %AST.SubExpression{path: path, params: params, hash: hash, loc: loc(ctx, span)}
  end

  defp expr({:string, [value], span}, ctx),
    do: %AST.StringLiteral{value: value, original: value, loc: loc(ctx, span)}

  defp expr({:string, [], span}, ctx),
    do: %AST.StringLiteral{value: "", original: "", loc: loc(ctx, span)}

  defp expr({:number, [text], span}, ctx) do
    value = number(text)
    %AST.NumberLiteral{value: value, original: value, loc: loc(ctx, span)}
  end

  defp expr({:boolean, [text], span}, ctx) do
    value = text == "true"
    %AST.BooleanLiteral{value: value, original: value, loc: loc(ctx, span)}
  end

  defp expr({:undefined, _, span}, ctx), do: %AST.UndefinedLiteral{loc: loc(ctx, span)}
  defp expr({:null, _, span}, ctx), do: %AST.NullLiteral{loc: loc(ctx, span)}

  defp path_segments(segments) do
    {segments, _separator} =
      Enum.flat_map_reduce(segments, nil, fn
        {:sep, separator}, _ -> {[], separator}
        {:id, id}, separator -> {[%{part: id(id), original: id, separator: separator}], nil}
      end)

    segments
  end

  @max_safe_integer 9_007_199_254_740_991

  defp number(text) do
    case Float.parse(text) do
      {float, ""} when float == trunc(float) and abs(trunc(float)) <= @max_safe_integer ->
        trunc(float)

      {float, ""} ->
        float

      :error ->
        if String.starts_with?(text, "-"), do: :negative_infinity, else: :infinity
    end
  end

  defp prepare_program(statements, loc) do
    loc =
      case {loc, statements} do
        {nil, [first | _]} -> %{start: first.loc.start, end: List.last(statements).loc.end}
        {loc, _} -> loc
      end

    %AST.Program{body: statements, loc: loc}
  end

  defp prepare_mustache(path, params, hash, open, strip, loc) do
    escape_flag =
      case open do
        <<_, _, _, flag, _::binary>> -> <<flag>>
        <<_, _, flag, _::binary>> -> <<flag>>
        _ -> ""
      end

    module = if String.contains?(open, "*"), do: AST.Decorator, else: AST.MustacheStatement

    struct(module,
      path: path,
      params: params,
      hash: hash,
      escaped: escape_flag not in ["{", "&"],
      strip: strip,
      loc: loc
    )
  end

  defp prepare_block(open, program, inverse_and_program, close, inverted?, loc) do
    if close[:path], do: validate_close!(open.path, close)
    decorator? = String.contains?(Map.get(open, :open, ""), "*")
    close_chain? = match?(%{chain: true}, close)
    program = %{program | block_params: open.block_params}

    {inverse, inverse_strip} =
      case inverse_and_program do
        nil ->
          {nil, nil}

        _ when decorator? ->
          throw({:parse_error, "Unexpected inverse block on decorator", nil})

        %{chain: true} = chain when not close_chain? ->
          {propagate_close_strip(chain.program, close.strip), chain.strip}

        other ->
          {other.program, other.strip}
      end

    {program, inverse} = if inverted?, do: {inverse, program}, else: {program, inverse}

    struct(if(decorator?, do: AST.DecoratorBlock, else: AST.BlockStatement),
      path: open.path,
      params: open.params,
      hash: open.hash,
      program: program,
      inverse: inverse,
      open_strip: open.strip,
      inverse_strip: inverse_strip,
      close_strip: close && close.strip,
      loc: loc
    )
  end

  defp propagate_close_strip(%AST.Program{body: [block | rest]} = program, strip) do
    inverse =
      case block.inverse do
        %AST.Program{chained: true} = chained -> propagate_close_strip(chained, strip)
        other -> other
      end

    %{program | body: [%{block | close_strip: strip, inverse: inverse} | rest]}
  end

  defp prepare_path(data?, sexpr, segments, loc) do
    prefix =
      cond do
        data? -> "@"
        sexpr -> "undefined."
        true -> ""
      end

    {original, tail, depth} =
      Enum.reduce(segments, {prefix, [], 0}, fn segment, {original, tail, depth} ->
        literal? = segment.original != segment.part
        original = original <> (segment.separator || "") <> segment.part
        part_prefix = if segment.separator == ".#", do: "#", else: ""

        cond do
          not literal? and segment.part in ["..", ".", "this"] and tail != [] ->
            throw({:parse_error, "Invalid path: #{original} - #{position_text(loc)}", loc})

          not literal? and segment.part == ".." ->
            {original, tail, depth + 1}

          not literal? and segment.part in [".", "this"] ->
            {original, tail, depth}

          true ->
            {original, [part_prefix <> segment.part | tail], depth}
        end
      end)

    {head, tail} =
      case {sexpr, Enum.reverse(tail)} do
        {nil, [head | tail]} -> {head, tail}
        {nil, []} -> {nil, []}
        {sexpr, tail} -> {sexpr, tail}
      end

    %AST.PathExpression{
      this: String.starts_with?(original, "this."),
      data: data?,
      depth: depth,
      head: head,
      tail: tail,
      parts: if(head, do: [head | tail], else: tail),
      original: original,
      loc: loc
    }
  end

  defp validate_close!(open_path, close) do
    close =
      case close do
        %{path: path} -> original(path)
        close -> close
      end

    if original(open_path) != close do
      message = "#{original(open_path)} doesn't match #{close}"
      throw({:parse_error, "#{message} - #{position_text(open_path.loc)}", open_path.loc})
    end
  end

  defp original(%{original: original}), do: original
  defp original(_node), do: nil

  defp position_text(loc), do: "#{loc.start.line}:#{loc.start.column}"

  defp id("[" <> _ = token) do
    if String.ends_with?(token, "]"),
      do: binary_part(token, 1, byte_size(token) - 2),
      else: token
  end

  defp id(token), do: token

  defp strip_flags(open, close) do
    %{
      open: String.at(open, 2) == "~",
      close: String.length(close) >= 3 and String.at(close, -3) == "~"
    }
  end

  defp strip_comment(comment) do
    comment
    |> String.replace(~r/\A\{\{~?!-?-?/, "")
    |> String.replace(~r/-?-?~?\}\}\z/, "")
  end

  defp loc(ctx, {start, finish}), do: %{start: position(ctx, start), end: position(ctx, finish)}

  defp position(%{source: source, lines: lines}, offset) do
    {line, line_start} =
      lines
      |> Enum.take_while(fn {_line, start} -> start <= offset end)
      |> List.last()

    %{line: line, column: utf16_length(binary_part(source, line_start, offset - line_start))}
  end

  defp utf16_length(text) do
    for <<codepoint::utf8 <- text>>, reduce: 0 do
      length -> length + if codepoint > 0xFFFF, do: 2, else: 1
    end
  end

  defp line_starts(source) do
    breaks =
      for {index, length} <- :binary.matches(source, ["\r\n", "\r", "\n"]), do: index + length

    Enum.with_index([0 | breaks], fn start, index -> {index + 1, start} end)
  end
end
