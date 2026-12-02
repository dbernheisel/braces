defmodule Handlebars.Liquid.Parser do
  @moduledoc false

  alias Handlebars.Liquid.{Combinators, Error}

  @filters ~w(abs append at_least at_most base64_decode base64_encode base64_url_safe_decode
    base64_url_safe_encode capitalize ceil compact concat date default divided_by downcase escape
    escape_once find find_index first floor has join last lstrip map minus modulo newline_to_br
    plus prepend reject remove remove_first remove_last replace replace_first replace_last reverse
    round rstrip size slice sort sort_natural split squish strip strip_html strip_newlines sum
    times truncate truncatewords uniq upcase url_decode url_encode where)

  @whitespace ~c" \t\n\r\f\v"

  @block_ends %{
    "if" => "endif",
    "unless" => "endunless",
    "case" => "endcase",
    "for" => "endfor",
    "tablerow" => "endtablerow",
    "capture" => "endcapture",
    "ifchanged" => "endifchanged"
  }

  @known_tags ~w(assign break capture case continue cycle decrement echo for if ifchanged
    increment tablerow unless elsif else when endif endunless endcase endfor endtablerow
    endcapture endifchanged)

  @unsupported_tags ~w(render include)

  def parse(source, opts \\ []) do
    ctx = %{
      source: source,
      lines: line_starts(source),
      filters: @filters ++ Enum.map(Keyword.get(opts, :filters, []), &to_string/1)
    }

    try do
      {body, nil, []} = source |> flat_nodes(ctx) |> body([], nil, ctx)
      {:ok, body}
    catch
      {:liquid_error, message, offset} ->
        {:error, Error.exception(error_fields(ctx, message, offset))}
    end
  end

  def blank?(nodes), do: Enum.all?(nodes, &blank_node?/1)

  defp flat_nodes(source, ctx) do
    nodes =
      case Combinators.parse(source) do
        {:ok, nodes} -> nodes
        {:error, offset} -> throw({:liquid_error, unterminated(source, offset), offset})
      end

    nodes
    |> Enum.map(&(&1 |> unpack() |> node(ctx)))
    |> trim(false)
  end

  defp liquid_tag(ctx, {start, finish}) do
    source = binary_part(ctx.source, start, finish - start)
    [{open_start, open_length}] = Regex.run(~r/\A\{%-?\s*liquid/, source, return: :index)
    [{close_start, _}] = Regex.run(~r/-?%\}\z/, source, return: :index)
    markup_start = open_start + open_length
    markup = binary_part(source, markup_start, close_start - markup_start)

    {inner_source, offsets} =
      ~r/[^\n]+/
      |> Regex.scan(markup, return: :index)
      |> Enum.reduce({"", []}, fn [{line_start, length}], {inner_source, offsets} ->
        line = binary_part(markup, line_start, length)
        leading = byte_size(line) - byte_size(String.trim_leading(line))

        case String.trim(line) do
          "" ->
            {inner_source, offsets}

          content ->
            offset = start + markup_start + line_start + leading

            {inner_source <> "{% " <> content <> " %}",
             [{byte_size(inner_source), offset} | offsets]}
        end
      end)

    inner = %{ctx | source: inner_source, lines: line_starts(inner_source)}
    {inner, offsets, in_liquid_tag(offsets, fn -> flat_nodes(inner_source, inner) end)}
  end

  defp in_liquid_tag(offsets, fun) do
    fun.()
  catch
    {:liquid_error, message, offset} ->
      {line_start, original} = Enum.find(offsets, fn {line_start, _} -> line_start <= offset end)
      throw({:liquid_error, message, original + max(offset - line_start - 3, 0)})
  end

  defp unpack({tag, [{[], start}, {values, finish}]}) when is_atom(tag),
    do: {tag, unpack(values), {start, finish}}

  defp unpack({tag, values}) when is_atom(tag) and is_list(values), do: {tag, unpack(values)}
  defp unpack(values) when is_list(values), do: Enum.map(values, &unpack/1)
  defp unpack(value), do: value

  defp node({:text, [text], {start, finish}}, _ctx),
    do: %{type: :text, text: text, start: start, finish: finish}

  defp node({:raw, [open, close, {:body, [text], _}, end_open, end_close], span}, _ctx) do
    text = if close == "-%}", do: lstrip(text), else: text
    text = if end_open == "{%-", do: rstrip(text), else: text
    located(%{type: :raw, text: text}, open, end_close, span)
  end

  defp node({:doc, [open, _close, {:body, [text], _}, _end_open, end_close], span}, _ctx),
    do: located(%{type: :comment, blank: text == ""}, open, end_close, span)

  defp node({:comment, [open | rest], span}, _ctx),
    do: located(%{type: :comment, blank: true}, open, List.last(rest), span)

  defp node({:inline_comment, [open, close], span}, _ctx),
    do: located(%{type: :comment, blank: true}, open, close, span)

  defp node({:object, [open, expression, close], span}, ctx),
    do: located(%{type: :output, expression: expression(expression, ctx)}, open, close, span)

  defp node({:tag, [open, {:name, "echo"}, {:markup, [expression]}, close], span}, ctx),
    do: located(%{type: :output, expression: expression(expression, ctx)}, open, close, span)

  defp node({:tag, [open, {:name, "assign"}, {:markup, markup}, close], span}, ctx) do
    {:expression, _, _} = expression = List.last(markup)
    expression(expression, ctx)
    located(%{type: :tag, name: "assign"}, open, close, span)
  end

  defp node({:tag, [open, {:name, "when"}, {:markup, values}, close], span}, _ctx) do
    values = for {_type, _value, {start, finish}} <- values, do: {start, finish}
    located(%{type: :tag, name: "when", values: values}, open, close, span)
  end

  defp node({:tag, [open, {:name, name}, {:markup, _}, close], span}, _ctx),
    do: located(%{type: :tag, name: name}, open, close, span)

  defp node({:other_tag, [open, {:name, "liquid"}, close], span}, ctx) do
    {inner, offsets, nodes} = liquid_tag(ctx, span)
    located(%{type: :liquid, nodes: nodes, ctx: inner, offsets: offsets}, open, close, span)
  end

  defp node({:other_tag, [_open, {:name, name} | _], {start, _}}, _ctx) do
    message =
      cond do
        name in ~w(comment raw doc) -> "'#{name}' tag was never closed with 'end#{name}'"
        name in @unsupported_tags -> "The '#{name}' tag isn't supported"
        name in @known_tags -> "Syntax error in '#{name}' tag"
        true -> "Unknown tag '#{name}'"
      end

    throw({:liquid_error, message, start})
  end

  defp node({:other_object, _, {start, _}}, _ctx),
    do: throw({:liquid_error, "Syntax error in output", start})

  defp located(node, open, close, {start, finish}) do
    Map.merge(node, %{
      trim_left: String.ends_with?(open, "-"),
      trim_right: String.starts_with?(close, "-"),
      start: start,
      finish: finish
    })
  end

  defp expression({:expression, [], {start, finish}}, _ctx),
    do: %{argument: nil, filters: [], start: start, finish: finish}

  defp expression({:expression, [argument | filters], {start, finish}}, ctx) do
    filters =
      for {:filter, [{:name, name} | arguments], {filter_start, filter_finish}} <- filters do
        if name not in ctx.filters do
          throw({:liquid_error, "Unknown filter '#{name}'", filter_start})
        end

        %{name: name, arguments: arguments, start: filter_start, finish: filter_finish}
      end

    %{argument: argument, filters: filters, start: start, finish: finish}
  end

  defp trim([%{type: :text} = node | rest], strip_left) do
    text = if strip_left, do: lstrip(node.text), else: node.text
    text = if match?([%{trim_left: true} | _], rest), do: rstrip(text), else: text

    case text do
      "" -> trim(rest, false)
      text -> [%{node | text: text} | trim(rest, false)]
    end
  end

  defp trim([node | rest], _strip_left), do: [node | trim(rest, node.trim_right)]
  defp trim([], _strip_left), do: []

  defp lstrip(<<c, rest::binary>>) when c in @whitespace, do: lstrip(rest)
  defp lstrip(text), do: text

  defp rstrip(text) do
    size =
      text
      |> :binary.bin_to_list()
      |> Enum.reverse()
      |> Enum.drop_while(&(&1 in @whitespace))
      |> length()

    binary_part(text, 0, size)
  end

  defp body([], [], _opener, _ctx), do: {[], nil, []}

  defp body([], stops, opener, _ctx),
    do:
      throw(
        {:liquid_error, "'#{opener.name}' tag was never closed with '#{List.last(stops)}'",
         opener.start}
      )

  defp body([%{type: :tag, name: name} = tag | rest], stops, opener, ctx) do
    if name in stops do
      {[], tag, rest}
    else
      {node, rest} = block(tag, rest, ctx)
      {nodes, stop, rest} = body(rest, stops, opener, ctx)
      {[node | nodes], stop, rest}
    end
  end

  defp body([%{type: :liquid, ctx: inner} = node | rest], stops, opener, ctx) do
    {nodes, nil, []} =
      in_liquid_tag(node.offsets, fn -> body(node.nodes, [], nil, inner) end)

    node = %{
      type: :liquid,
      nodes: nodes,
      blank: blank?(nodes),
      start: node.start,
      finish: node.finish
    }

    {more, stop, rest} = body(rest, stops, opener, ctx)
    {[node | more], stop, rest}
  end

  defp body([node | rest], stops, opener, ctx) do
    {nodes, stop, rest} = body(rest, stops, opener, ctx)
    {[node | nodes], stop, rest}
  end

  defp block(%{name: name} = tag, rest, ctx) when name in ["if", "unless"] do
    {branches, otherwise, end_tag, rest} = branches(tag, rest, tag, ctx, [])
    bodies = Enum.map(branches, & &1.body) ++ if(otherwise, do: [otherwise.body], else: [])
    blank = Enum.all?(bodies, &blank?/1)

    node = %{
      type: :if,
      branches: Enum.map(branches, &remove_text_if(&1, blank)),
      else: otherwise && remove_text_if(otherwise, blank),
      end_tag: end_tag,
      blank: blank,
      start: tag.start,
      finish: end_tag.finish
    }

    {node, rest}
  end

  defp block(%{name: "case"} = tag, rest, ctx) do
    {leading, stop, rest} = body(rest, ~w(when else endcase), tag, ctx)
    {clauses, end_tag, rest} = clauses(stop, rest, tag, ctx, [])
    blank = blank?(leading) and Enum.all?(clauses, &blank?(&1.body))

    node = %{
      type: :case,
      tag: tag,
      clauses: Enum.map(clauses, &remove_text_if(&1, blank)),
      end_tag: end_tag,
      blank: blank,
      start: tag.start,
      finish: end_tag.finish
    }

    {node, rest}
  end

  defp block(%{name: "for"} = tag, rest, ctx) do
    {loop_body, stop, rest} = body(rest, ~w(else endfor), tag, ctx)

    {otherwise, end_tag, rest} =
      case stop do
        %{name: "else"} ->
          {else_body, end_tag, rest} = body(rest, ["endfor"], tag, ctx)
          {%{tag: stop, body: else_body}, end_tag, rest}

        end_tag ->
          {nil, end_tag, rest}
      end

    blank = blank?(loop_body) and (otherwise == nil or blank?(otherwise.body))

    node = %{
      type: :for,
      tag: tag,
      body: if(blank, do: remove_text(loop_body), else: loop_body),
      else: otherwise && remove_text_if(otherwise, blank),
      end_tag: end_tag,
      blank: blank,
      breaks: breaks?(loop_body),
      start: tag.start,
      finish: end_tag.finish
    }

    {node, rest}
  end

  defp block(%{name: name} = tag, rest, ctx) when is_map_key(@block_ends, name) do
    {body, end_tag, rest} = body(rest, [@block_ends[name]], tag, ctx)
    type = if name == "capture", do: :capture, else: :derived_block

    node = %{
      type: type,
      name: name,
      body: body,
      blank: type == :capture or blank?(body),
      start: tag.start,
      finish: end_tag.finish
    }

    {node, rest}
  end

  defp block(%{name: name} = tag, rest, _ctx)
       when name in ~w(assign increment decrement cycle break continue),
       do: {tag, rest}

  defp block(%{name: name} = tag, _rest, _ctx),
    do: throw({:liquid_error, "Unexpected '#{name}' tag", tag.start})

  defp branches(tag, rest, opener, ctx, acc) do
    end_name = @block_ends[opener.name]
    {branch_body, stop, rest} = body(rest, ["elsif", "else", end_name], opener, ctx)

    acc =
      if tag.name == "elsif" and branch_body == [] and tag.finish == stop.start and
           stop.name != "elsif",
         do: acc,
         else: [%{tag: tag, body: branch_body} | acc]

    case stop.name do
      "elsif" ->
        branches(stop, rest, opener, ctx, acc)

      "else" ->
        {else_body, extra, rest} = body(rest, ["elsif", "else", end_name], opener, ctx)
        {end_tag, rest} = skip_to_end(extra, rest, opener, ctx)
        {Enum.reverse(acc), %{tag: stop, body: else_body}, end_tag, rest}

      _end ->
        {Enum.reverse(acc), nil, stop, rest}
    end
  end

  defp skip_to_end(%{name: name}, rest, opener, ctx) when name in ["elsif", "else"] do
    {_skipped, end_tag, rest} = body(rest, [@block_ends[opener.name]], opener, ctx)
    {end_tag, rest}
  end

  defp skip_to_end(end_tag, rest, _opener, _ctx), do: {end_tag, rest}

  defp clauses(%{name: "endcase"} = end_tag, rest, _opener, _ctx, acc),
    do: {Enum.reverse(acc), end_tag, rest}

  defp clauses(tag, rest, opener, ctx, acc) do
    {clause_body, stop, rest} = body(rest, ~w(when else endcase), opener, ctx)
    clauses(stop, rest, opener, ctx, [%{tag: tag, body: clause_body} | acc])
  end

  defp remove_text_if(branch, true), do: %{branch | body: remove_text(branch.body)}
  defp remove_text_if(branch, false), do: branch

  defp remove_text(nodes), do: Enum.reject(nodes, &(&1.type == :text))

  def breaks?(nodes) do
    Enum.any?(nodes, fn
      %{type: :tag, name: name} when name in ["break", "continue"] ->
        true

      %{type: :if} = node ->
        Enum.any?(branch_bodies(node), &breaks?/1)

      %{type: :case, clauses: clauses} ->
        Enum.any?(clauses, &breaks?(&1.body))

      %{type: type, name: name, body: body} when type == :capture or name == "ifchanged" ->
        breaks?(body)

      %{type: :liquid, nodes: nodes} ->
        breaks?(nodes)

      _node ->
        false
    end)
  end

  defp branch_bodies(%{branches: branches, else: otherwise}),
    do: Enum.map(branches, & &1.body) ++ if(otherwise, do: [otherwise.body], else: [])

  defp blank_node?(%{type: :text, text: text}), do: lstrip(text) == ""
  defp blank_node?(%{type: :raw, text: text}), do: text == ""
  defp blank_node?(%{type: :tag, name: name}), do: name == "assign"
  defp blank_node?(%{type: :output}), do: false
  defp blank_node?(%{blank: blank}), do: blank

  defp unterminated(source, offset) do
    case binary_part(source, offset, min(2, byte_size(source) - offset)) do
      "{%" -> "Tag not closed with '%}'"
      "{{" -> "Output not closed with '}}'"
      _ -> "Syntax error"
    end
  end

  def error_fields(ctx, message, offset) do
    {line, line_start} =
      ctx.lines
      |> Enum.take_while(fn {_line, start} -> start <= offset end)
      |> List.last()

    column = String.length(binary_part(ctx.source, line_start, offset - line_start)) + 1

    [
      message: "#{message} on line #{line}, column #{column}",
      description: message,
      line: line,
      column: column
    ]
  end

  defp line_starts(source) do
    breaks =
      ~r/\r\n|\r|\n/
      |> Regex.scan(source, return: :index)
      |> Enum.map(fn [{index, length}] -> index + length end)

    Enum.with_index([0 | breaks], fn start, index -> {index + 1, start} end)
  end
end
