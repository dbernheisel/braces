defmodule Braces.Liquid.ToIR do
  @moduledoc false
  # Parses a Liquid template into a Braces.IR, in Liquid's truth: only `nil` and `false` are
  # false.
  #
  # The template is read in three steps: its tokens (text, `{{ }}` outputs and `{% %}` tags,
  # with whitespace control applied, and raw and comment blocks read as they are), the blocks
  # they make, and the IR. Liquid's filters become calls by their Braces.Handlebars.ConversionHelpers names. A
  # block whose bodies have no output but whitespace renders nothing, so its whitespace is
  # left out, as Liquid does. `tablerow`, `cycle`, `increment`, `decrement`, `ifchanged`,
  # `render` and `include` are a Braces.ConversionError.

  alias Braces.Parser.{Combinators, Syntax}

  alias Braces.Dialect

  @filters %{
    "upcase" => "upper",
    "downcase" => "lower",
    "plus" => "add",
    "minus" => "subtract",
    "times" => "multiply",
    "divided_by" => "divide",
    "size" => "length",
    "strip" => "trim",
    "strip_html" => "striptags",
    "url_encode" => "urlencode",
    "escape" => "liquid_escape",
    "escape_once" => "liquid_escape_once",
    "date" => "strftime"
  }

  @operators %{
    "==" => "eq",
    "!=" => "ne",
    "<>" => "ne",
    "<" => "lt",
    ">" => "gt",
    "<=" => "lte",
    ">=" => "gte"
  }

  @loop %{
    "index" => :index,
    "index0" => :index0,
    "rindex" => :revindex,
    "rindex0" => :revindex0,
    "first" => :first,
    "last" => :last,
    "length" => :length,
    "col" => :col,
    "col0" => :col0,
    "col_first" => :col_first,
    "col_last" => :col_last,
    "row" => :row
  }

  @blocks %{
    "if" => ["elsif", "else"],
    "unless" => ["elsif", "else"],
    "case" => ["when", "else"],
    "for" => ["else"],
    "capture" => [],
    "block" => [],
    "tablerow" => [],
    "ifchanged" => []
  }

  @unsupported ~w(section)

  @spaces ~c" \t\n\r\f\v"

  @expression_filters ~w(where_exp reject_exp find_exp find_index_exp has_exp group_by_exp)

  def convert(source, opts \\ []) when is_binary(source) do
    state = %{
      source: source,
      escape: Keyword.get(opts, :escape, false),
      operators: Keyword.get(opts, :operators, %{}),
      locals: MapSet.new(),
      captured: MapSet.new(),
      loops: 0,
      continues?: source =~ ~r/offset\s*:\s*continue\b/
    }

    tokens = source |> tokenize(0, []) |> trim() |> expand_liquid_tags(source)
    {nodes, []} = nodes(tokens, nil, source)
    {body, _state} = statements(nodes, state)
    {:ok, %Braces.IR{body: body, truth: :liquid, language: :liquid}}
  catch
    {:liquid_error, description, offset} ->
      {:error, Dialect.error(description, source, offset)}
  end

  ## Tokens: {:text, text, offset}, {:output, markup, offset, {trim_left, trim_right}},
  ## {:tag, name, markup, offset, {trim_left, trim_right}}.

  def format_spans(source) do
    source
    |> tokenize(0, [])
    |> Enum.flat_map(fn
      {:output, _, start, _} -> [span(source, start, "}}")]
      {:tag, name, _, start, _} when name != "liquid" -> [span(source, start, "%}")]
      _opaque -> []
    end)
  catch
    {:liquid_error, _, _} -> []
  end

  defp span(source, start, closer) do
    {stop, length} = closing(source, start + 2, closer)
    {start, stop + length - start}
  end

  defp tokenize(source, position, acc) do
    case Syntax.next(source, position, :liquid_open) do
      :nomatch ->
        Enum.reverse(text(source, position, byte_size(source), acc))

      {start, 2} ->
        acc = text(source, position, start, acc)

        case binary_part(source, start, 2) do
          "{{" -> output_token(source, start, acc)
          "{%" -> tag_token(source, start, acc)
        end
    end
  end

  defp text(_source, from, from, acc), do: acc

  defp text(source, from, to, acc),
    do: [{:text, binary_part(source, from, to - from), from} | acc]

  defp output_token(source, start, acc) do
    case closing(source, start + 2, "}}") do
      {close, 2} ->
        inner = binary_part(source, start + 2, close - start - 2)
        {inner, trims} = trims(inner)
        tokenize(source, close + 2, [{:output, inner, start, trims} | acc])

      :nomatch ->
        error("Variable '{{' was not properly terminated", start)
    end
  end

  defp closing(source, position, closer) do
    parser = if closer == "}}", do: :liquid_output_close, else: :liquid_statement_close
    Syntax.next(source, position, parser)
  end

  # A string's backslash escapes, as LiquidJS reads them.
  @escapes %{?b => "\b", ?f => "\f", ?n => "\n", ?r => "\r", ?t => "\t", ?v => "\v"}

  defp unescape(string), do: unescape(string, [])

  defp unescape(<<?\\, char, rest::binary>>, acc) when is_map_key(@escapes, char),
    do: unescape(rest, [acc | @escapes[char]])

  defp unescape(<<?\\, ?u, rest::binary>>, acc) do
    {hex, rest} = take_while(rest, &(&1 in ?0..?9 or &1 in ?a..?f or &1 in ?A..?F), 4)
    unescape(rest, [acc | <<String.to_integer("0" <> hex, 16)::utf8>>])
  end

  defp unescape(<<?\\, char, rest::binary>>, acc) when char in ?0..?7 do
    {octal, rest} = take_while(<<char, rest::binary>>, &(&1 in ?0..?7), 3)
    unescape(rest, [acc | <<String.to_integer(octal, 8)::utf8>>])
  end

  defp unescape(<<?\\, char::utf8, rest::binary>>, acc),
    do: unescape(rest, [acc | <<char::utf8>>])

  defp unescape(<<char, rest::binary>>, acc), do: unescape(rest, [acc, char])
  defp unescape(<<>>, acc), do: IO.iodata_to_binary(acc)

  defp take_while(string, keep?, max) do
    taken =
      string
      |> :binary.bin_to_list()
      |> Enum.take(max)
      |> Enum.take_while(keep?)
      |> length()

    {binary_part(string, 0, taken), binary_part(string, taken, byte_size(string) - taken)}
  end

  defp tag_token(source, start, acc) do
    case closing(source, start + 2, "%}") do
      {close, 2} ->
        inner = binary_part(source, start + 2, close - start - 2)
        {inner, trims} = trims(inner)
        {name, markup} = split_tag(inner)
        token = {:tag, name, markup, start, trims}

        case name do
          "raw" -> raw(source, close + 2, token, acc)
          "comment" -> comment(source, close + 2, start, 0, acc)
          "doc" -> doc(source, close + 2, start, acc)
          "#" <> _comment -> inline_comment(source, close + 2, markup, start, trims, acc)
          _name -> tokenize(source, close + 2, [token | acc])
        end

      :nomatch ->
        error("Tag '{%' was not properly terminated", start)
    end
  end

  defp trims(inner) do
    {left, inner} =
      case inner do
        "-" <> rest -> {true, rest}
        inner -> {false, inner}
      end

    {right, inner} =
      if String.ends_with?(inner, "-"),
        do: {true, binary_part(inner, 0, byte_size(inner) - 1)},
        else: {false, inner}

    {inner, {left, right}}
  end

  defp split_tag(inner) do
    inner = String.trim_leading(inner)

    case Combinators.liquid_header(inner) do
      {:ok, [name], markup, _, _, _} -> {name, markup}
      {:error, _, _, _, _, _} -> {inner, ""}
    end
  end

  defp raw(source, from, {:tag, _name, markup, start, {left, right}}, acc) do
    unless blank_text?(markup), do: error("Syntax Error in 'raw' - Valid syntax: raw", start)

    case Syntax.block(source, from, :liquid_raw_end, "endraw") do
      {end_start, finish, inner_left, end_right, _name} ->
        text = binary_part(source, from, end_start - from)
        acc = [{:raw, text, start, {left, right, inner_left, end_right}} | acc]
        tokenize(source, finish, acc)

      :nomatch ->
        error("'raw' tag was never closed", start)
    end
  end

  # A comment's body is skipped, up to its endcomment: comments inside it nest, and a raw
  # block inside it is skipped whole.
  defp comment(source, from, start, depth, acc) do
    case Syntax.block(source, from, :liquid_comment_tag) do
      {_tag_start, tag_end, _left, _right, "comment"} ->
        comment(source, tag_end, start, depth + 1, acc)

      {_tag_start, tag_end, _left, right, "endcomment"} when depth == 0 ->
        open_left = binary_part(source, start, 3) == "{%-"
        tokenize(source, tag_end, [{:comment, start, {open_left, right}} | acc])

      {_tag_start, tag_end, _left, _right, "endcomment"} ->
        comment(source, tag_end, start, depth - 1, acc)

      {_tag_start, tag_end, _left, _right, "raw"} ->
        case Syntax.block(source, tag_end, :liquid_raw_end, "endraw") do
          {_end_start, end_pos, _left, _right, _name} ->
            comment(source, end_pos, start, depth, acc)

          :nomatch ->
            error("'comment' tag was never closed", start)
        end

      {_tag_start, tag_end, _left, _right, "endraw"} ->
        comment(source, tag_end, start, depth, acc)

      :nomatch ->
        error("'comment' tag was never closed", start)
    end
  end

  defp doc(source, from, start, acc) do
    case Syntax.block(source, from, :liquid_raw_end, "enddoc") do
      {_end_start, finish, _left, right, _name} ->
        open_left = binary_part(source, start, 3) == "{%-"
        tokenize(source, finish, [{:comment, start, {open_left, right}} | acc])

      :nomatch ->
        error("'doc' tag was never closed", start)
    end
  end

  # Whitespace control: `{{-` and `{%-` strip the whitespace before the tag, and `-}}` and
  # `-%}` the whitespace after it, newlines included.
  defp trim(tokens) do
    tokens
    |> Enum.with_index()
    |> then(fn indexed ->
      tuple = List.to_tuple(tokens)

      Enum.flat_map(indexed, fn
        {{:text, text, offset}, i} ->
          text = if trims_after?(tuple, i - 1), do: trim_leading(text), else: text
          text = if trims_before?(tuple, i + 1), do: trim_trailing(text), else: text
          if text == "", do: [], else: [{:text, text, offset}]

        {token, _i} ->
          [token]
      end)
    end)
  end

  defp trims_after?(_tuple, i) when i < 0, do: false

  defp trims_after?(tuple, i) when i >= tuple_size(tuple), do: false

  defp trims_after?(tuple, i) do
    case elem(tuple, i) do
      {:raw, _text, _offset, {_l, _r, _l2, right}} -> right
      {:text, _text, _offset} -> false
      token -> token |> trims_of() |> elem(1)
    end
  end

  defp trims_before?(tuple, i) when i >= tuple_size(tuple), do: false

  defp trims_before?(tuple, i) do
    case elem(tuple, i) do
      {:raw, _text, _offset, {left, _r, _l2, _r2}} -> left
      {:text, _text, _offset} -> false
      token -> token |> trims_of() |> elem(0)
    end
  end

  defp trims_of({:output, _markup, _offset, trims}), do: trims
  defp trims_of({:tag, _name, _markup, _offset, trims}), do: trims
  defp trims_of({:comment, _offset, trims}), do: trims

  defp trim_leading(text), do: String.trim_leading(text, " ") |> trim_spaces_leading()
  defp trim_trailing(text), do: trim_spaces_trailing(text)

  defp trim_spaces_leading(<<c, rest::binary>>) when c in @spaces, do: trim_spaces_leading(rest)
  defp trim_spaces_leading(text), do: text

  defp trim_spaces_trailing(text) do
    size =
      text
      |> :binary.bin_to_list()
      |> Enum.reverse()
      |> Enum.take_while(&(&1 in @spaces))
      |> length()

    binary_part(text, 0, byte_size(text) - size)
  end

  # `{% # note %}`, whose every line starts with #, as LiquidJS has it.
  # LiquidJS checks the text after the #, from the first character that isn't whitespace.
  defp inline_comment(source, next, text, start, trims, acc) do
    if not (String.trim_leading(text) =~ ~r/\n\s*[^#\s]/),
      do: tokenize(source, next, [{:comment, start, trims} | acc]),
      else: error("every line of an inline comment must start with a '#' character", start)
  end

  # `{% liquid %}` holds one tag per line, without delimiters.
  defp expand_liquid_tags(tokens, source) do
    Enum.flat_map(tokens, fn
      {:tag, "liquid", markup, offset, _trims} -> liquid_lines(markup, offset, source)
      token -> [token]
    end)
  end

  defp liquid_lines(markup, offset, _source) do
    markup
    |> String.split(~r/\r?\n/)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == "" or String.starts_with?(&1, "#")))
    |> without_comments(0)
    |> Enum.flat_map(fn line ->
      case split_tag(line) do
        {"echo", rest} ->
          if String.trim(rest) == "", do: [], else: [{:output, rest, offset, {false, false}}]

        {"liquid", rest} ->
          liquid_lines(rest, offset, nil)

        {name, rest} ->
          [{:tag, name, rest, offset, {false, false}}]
      end
    end)
  end

  # The lines outside `comment` … `endcomment`, which nest.
  defp without_comments([], _depth), do: []

  defp without_comments([line | rest], depth) do
    case {split_tag(line), depth} do
      {{"comment", _rest}, depth} -> without_comments(rest, depth + 1)
      {{"endcomment", _rest}, depth} when depth > 0 -> without_comments(rest, depth - 1)
      {_tag, 0} -> [line | without_comments(rest, 0)]
      {_tag, depth} -> without_comments(rest, depth)
    end
  end

  ## Blocks

  # Reads nodes up to one of the closing tags `ends`, giving the nodes and the tokens after.
  defp nodes(tokens, ends, source, acc \\ [])

  defp nodes([], nil, _source, acc), do: {Enum.reverse(acc), []}

  defp nodes([], {name, _ends, offset}, _source, _acc),
    do: error("'#{name}' tag was never closed", offset)

  defp nodes(
         [{:tag, tag, _markup, _offset, _trims} = token | rest],
         {_name, ends, _start} = within,
         source,
         acc
       )
       when is_list(ends) do
    if tag in ends,
      do: {Enum.reverse(acc), [token | rest]},
      else: node(token, rest, within, source, acc)
  end

  defp nodes([token | rest], within, source, acc), do: node(token, rest, within, source, acc)

  defp node({:text, text, _offset}, rest, within, source, acc),
    do: nodes(rest, within, source, [{:text, text} | acc])

  defp node({:raw, text, _offset, _trims}, rest, within, source, acc),
    do: nodes(rest, within, source, [{:raw, text} | acc])

  defp node({:comment, _offset, _trims}, rest, within, source, acc),
    do: nodes(rest, within, source, [:comment | acc])

  defp node({:output, markup, offset, _trims}, rest, within, source, acc) do
    if String.trim(markup) == "block.super",
      do: nodes(rest, within, source, [{:super, offset} | acc]),
      else: output_node(markup, offset, rest, within, source, acc)
  end

  # Everything after {% layout %} is what the layout's blocks are filled with.
  defp node({:tag, "layout", markup, offset, _trims}, rest, nil, source, acc) do
    case Regex.run(~r/\A\s*('[^']*'|"[^"]*"|[A-Za-z_][\w.-]*)\s*\z/, markup) do
      [_all, name] ->
        {body, []} = nodes(rest, nil, source)
        {Enum.reverse(acc, [{:layout, parse_value(name, offset), body, offset}]), []}

      nil ->
        unsupported("{% layout %} with variables isn't supported", offset)
    end
  end

  defp node({:tag, "layout", _markup, offset, _trims}, _rest, _within, _source, _acc),
    do: error("{% layout %} is inside a block", offset)

  defp node({:tag, name, markup, offset, _trims}, rest, within, source, acc)
       when name in ["include", "render"] do
    nodes(rest, within, source, [include(name, markup, offset) | acc])
  end

  defp node(token, rest, within, source, acc), do: tag_node(token, rest, within, source, acc)

  defp output_node(markup, offset, rest, within, source, acc) do
    expression = parse_output(markup, offset)
    nodes(rest, within, source, [{:output, expression, offset} | acc])
  end

  defp tag_node({:tag, name, markup, offset, _trims}, rest, within, source, acc)
       when is_map_key(@blocks, name) do
    {branches, rest} = branches(name, markup, offset, rest, source)
    nodes(rest, within, source, [block(name, branches, offset) | acc])
  end

  defp tag_node({:tag, name, markup, offset, _trims}, rest, within, source, acc) do
    nodes(rest, within, source, [simple_tag(name, markup, offset) | acc])
  end

  # {% include 'name', key: value %}, {% render 'name' with value as key %}: include shares
  # the template's variables, render sees only what it's given.
  defp include(kind, markup, offset) do
    case Regex.run(~r/\A\s*('[^']*'|"[^"]*"|[A-Za-z_][\w.-]*)\s*(.*)\z/s, markup) do
      [_all, name, args] ->
        template = parse_value(name, offset)
        args = String.trim(args)

        case {kind, args} do
          {"render", <<"for", separator, rest::binary>>} when separator in @spaces ->
            {collection, alias_name, bindings} = render_for(name, rest, offset)
            {:render_for, template, collection, alias_name, bindings, offset}

          {"include", <<"for", separator, _rest::binary>>} when separator in @spaces ->
            unsupported("{% include #{name} for … %} isn't supported", offset)

          _other ->
            {:include, kind, template, include_bindings(name, args, offset), offset}
        end

      nil ->
        error("Syntax Error in '#{kind}' - Valid syntax: #{kind} '[template]'", offset)
    end
  end

  defp render_for(name, markup, offset) do
    {collection, rest} = primary(lex(markup, offset), offset)

    {alias_name, rest} =
      case rest do
        [{:word, "as"}, {:word, alias_name} | rest] -> {alias_name, rest}
        [{:word, "as"} | _rest] -> error("Expected an alias after as", offset)
        rest -> {name |> String.trim("'") |> String.trim("\"") |> Path.basename(), rest}
      end

    bindings =
      case rest do
        [] ->
          []

        [{:punct, ","} | rest] ->
          case arguments(rest, offset, [], []) do
            {[], bindings, []} -> bindings
            _invalid -> error("Expected named arguments in render", offset)
          end

        _invalid ->
          error("Expected named arguments in render", offset)
      end

    {collection, alias_name, bindings}
  end

  defp include_bindings(_name, "", _offset), do: []

  defp include_bindings(name, "with " <> args, offset) do
    {value, as, rest} =
      case Regex.run(~r/\A(.+?)(?:\s+as\s+([A-Za-z_][\w-]*))?\s*(,.*)?\z/s, args) do
        [_all, value] -> {value, nil, ""}
        [_all, value, as] -> {value, as, ""}
        [_all, value, as, rest] -> {value, as, rest}
      end

    as =
      if as in [nil, ""],
        do: name |> String.trim("'") |> String.trim("\"") |> Path.basename(),
        else: as

    [{as, parse_value(String.trim(value), offset)} | include_bindings(name, rest, offset)]
  end

  defp include_bindings(_name, args, offset) do
    ~r/([A-Za-z_][\w-]*)\s*:\s*('[^']*'|"[^"]*"|[^,\s]+)/
    |> Regex.scan(args)
    |> Enum.map(fn [_all, key, value] -> {key, parse_value(value, offset)} end)
  end

  # A block's branches: [{tag, markup, offset, body}], from its opening tag to its end tag.
  defp branches(name, markup, offset, tokens, source) do
    ends = @blocks[name] ++ ["end" <> name]
    {body, rest} = nodes(tokens, {name, ends, offset}, source)

    case rest do
      [{:tag, "end" <> ^name, _markup, _offset, _trims} | rest] ->
        {[{name, markup, offset, body}], rest}

      [{:tag, tag, tag_markup, tag_offset, _trims} | rest] ->
        {more, rest} = branches_from(name, tag, tag_markup, tag_offset, rest, source)
        {[{name, markup, offset, body} | more], rest}
    end
  end

  defp branches_from(name, tag, markup, offset, tokens, source) do
    ends = @blocks[name] ++ ["end" <> name]
    {body, rest} = nodes(tokens, {name, ends, offset}, source)

    case rest do
      [{:tag, "end" <> ^name, _markup, _offset, _trims} | rest] ->
        {[{tag, markup, offset, body}], rest}

      [{:tag, next, next_markup, next_offset, _trims} | rest] ->
        {more, rest} = branches_from(name, next, next_markup, next_offset, rest, source)
        {[{tag, markup, offset, body} | more], rest}
    end
  end

  defp block(name, _branches, offset) when name in @unsupported,
    do: unsupported("{% #{name} %} isn't supported", offset)

  defp block("ifchanged", [{_tag, markup, offset, body}], _start) do
    unless blank_text?(markup), do: error("ifchanged takes no arguments", offset)
    {:ifchanged, body, offset}
  end

  defp block(kind, [{_tag, markup, offset, body} | branches], _start)
       when kind in ["if", "unless"] do
    {elsifs, else_body} = if_branches(kind, branches)
    {:if, kind, [{markup, offset, body} | elsifs], else_body, offset}
  end

  defp block("case", [{_tag, markup, offset, _body} | branches], _start) do
    subject = parse_value(markup, offset)

    whens =
      Enum.map(branches, fn
        {"when", markup, offset, body} -> {parse_whens(markup, offset), body}
        {"else", _markup, _offset, body} -> {:else, body}
      end)

    {:case, subject, whens, offset}
  end

  defp block("tablerow", [{_tag, markup, offset, body}], _start) do
    {variable, collection, _reversed, params} = parse_for(markup, offset)
    {:tablerow, variable, collection, params, body, offset}
  end

  defp block("for", [{_tag, markup, offset, body} | branches], _start) do
    else_body =
      case branches do
        [] ->
          nil

        elses ->
          Enum.flat_map(elses, fn
            {"else", _markup, _offset, body} -> body
            {_tag, _markup, offset, _body} -> error("Unexpected tag in for", offset)
          end)
      end

    {variable, collection, reversed, params} = parse_for(markup, offset)
    {:for, variable, collection, reversed, params, body, else_body, offset}
  end

  defp block("block", [{_tag, markup, offset, body}], _start) do
    case Regex.run(~r/\A\s*(?:([A-Za-z_][\w-]*)|'([^']*)'|"([^"]*)")?\s*\z/, markup) do
      nil -> error("Syntax Error in 'block' - Valid syntax: block [name]", offset)
      match -> {:block, match |> Enum.drop(1) |> Enum.find(&(&1 != "")), body, offset}
    end
  end

  defp block("capture", [{_tag, markup, offset, body}], _start) do
    case Regex.run(~r/\A\s*([A-Za-z_][\w-]*\??|'[^']*'|"[^"]*")\s*\z/, markup) do
      [_, name] -> {:capture, String.trim(name, "'") |> String.trim("\""), body, offset}
      nil -> error("Syntax Error in 'capture' - Valid syntax: capture [var]", offset)
    end
  end

  defp if_branches(kind, branches) do
    {elsifs, elses} = Enum.split_while(branches, fn {tag, _m, _o, _b} -> tag == "elsif" end)

    elsifs =
      Enum.map(elsifs, fn {_tag, markup, offset, body} ->
        {markup, offset, body}
      end)

    case elses do
      [] ->
        {elsifs, nil}

      # LiquidJS's if takes anything after its else as an error.
      [{"else", markup, offset, body}] ->
        if kind == "if" and String.trim(markup) != "",
          do: error("unexpected \"#{String.trim(markup)}\"", offset),
          else: {elsifs, body}

      # LiquidJS's unless skips what follows its else; its if takes it as an error.
      [{"else", _markup, _offset, body} | _rest] when kind == "unless" ->
        {elsifs, body}

      [{"else", _m, _o, _b}, {"else", _m2, offset, _b2} | _rest] ->
        error("duplicated else", offset)

      [{"else", _m, _o, _b}, {tag, _m2, offset, _b2} | _rest] ->
        error("unexpected #{tag} after else", offset)

      [{tag, _markup, offset, _body} | _rest] ->
        error("Unexpected #{tag} in #{kind}", offset)
    end
  end

  defp simple_tag("assign", markup, offset) do
    case Regex.run(~r/\A\s*([\w-]+\??)\s*=\s*(.*)\z/s, markup) do
      [_, name, value] -> {:assign, name, parse_output(value, offset), offset}
      nil -> error("Syntax Error in 'assign' - Valid syntax: assign [var] = [source]", offset)
    end
  end

  defp simple_tag("echo", markup, offset) do
    if String.trim(markup) == "",
      do: :comment,
      else: {:output, parse_output(markup, offset), offset}
  end

  # {% cycle 'a', 'b' %}, or {% cycle group: 'a', 'b' %}: a cycle without a group shares its
  # turn with the others of the same values.
  defp simple_tag("cycle", markup, offset) do
    tokens = lex(markup, offset)
    if tokens == [], do: error("empty candidates: \"#{String.trim(markup)}\"", offset)
    {first, rest} = primary(tokens, offset)

    # A cycle without a group is one with its values' text, as LiquidJS keys it.
    {group, values} =
      case rest do
        [{:punct, ":"} | rest] -> {first, cycle_values(rest, offset)}
        _rest -> {{:literal, "args:" <> String.trim(markup)}, cycle_values(tokens, offset)}
      end

    {:cycle, group, values, offset}
  end

  defp simple_tag(kind, markup, offset) when kind in ["increment", "decrement"] do
    case Regex.run(~r/\A\s*([A-Za-z_][\w-]*)\s*\z/, markup) do
      [_all, name] -> {:counter, name, String.to_atom(kind), offset}
      nil -> error("Syntax Error in '#{kind}' - Valid syntax: #{kind} [var]", offset)
    end
  end

  defp simple_tag("break", _markup, _offset), do: :break
  defp simple_tag("continue", _markup, _offset), do: :continue

  defp simple_tag(name, _markup, offset) when name in @unsupported,
    do: unsupported("{% #{name} %} isn't supported", offset)

  defp simple_tag("end" <> _ = name, _markup, offset), do: error("Unexpected '#{name}'", offset)

  defp simple_tag(name, _markup, offset)
       when name in ["else", "elsif", "when"],
       do: error("Unexpected '#{name}'", offset)

  defp simple_tag(name, _markup, offset), do: error("Unknown tag '#{name}'", offset)

  defp blank_text?(text), do: text |> :binary.bin_to_list() |> Enum.all?(&(&1 in @spaces))

  ## Statements

  defp statements(nodes, state) do
    {statements, state} = Enum.map_reduce(nodes, state, &statement/2)
    {Enum.concat(statements), state}
  end

  defp statement({:text, text}, state), do: {[{:text, text}], state}
  defp statement({:raw, text}, state), do: {[{:text, text}], state}
  defp statement(:comment, state), do: {[], state}
  defp statement(:break, state), do: {[:break], state}
  defp statement(:continue, state), do: {[:continue], state}
  defp statement({:super, offset}, state), do: {[at(offset, :super, state)], state}

  defp statement({:layout, name, body, offset}, state) do
    {body, state} = statements(body, state)
    {[at(offset, {:extends, value(name, offset, state), body, :block}, state)], state}
  end

  defp statement({:block, name, body, offset}, state) do
    {body, state} = statements(body, state)
    {[at(offset, {:block, name, body}, state)], state}
  end

  defp statement({:include, kind, name, bindings, offset}, state) do
    bindings = Enum.map(bindings, fn {key, value} -> {key, value(value, offset, state)} end)
    scope = if kind == "include", do: :shared, else: :isolated
    {[at(offset, {:include, value(name, offset, state), bindings, scope}, state)], state}
  end

  defp statement({:render_for, name, collection, alias_name, bindings, offset}, state) do
    bindings =
      Enum.map(bindings, fn {key, expression} -> {key, value(expression, offset, state)} end)

    node =
      {:liquid_render_for, value(name, offset, state), value(collection, offset, state),
       alias_name, bindings}

    {[at(offset, node, state)], state}
  end

  defp statement({:ifchanged, body, offset}, state) do
    {body, state} = statements(body, state)
    {[at(offset, {:liquid_ifchanged, body}, state)], state}
  end

  defp statement({:output, expression, offset}, state),
    do: {[at(offset, output(expression, offset, state), state)], state}

  defp statement({:if, kind, [{markup, offset, body} | elsifs], else_body, offset}, state) do
    condition = condition(parse_condition(markup, offset, state.operators), offset, state)
    condition = if kind == "unless", do: {:not, condition}, else: condition
    {body, state} = statements(body, state)

    {elsifs, state} =
      Enum.map_reduce(elsifs, state, fn {markup, at, body}, state ->
        condition = condition(parse_condition(markup, at, state.operators), at, state)
        {body, state} = statements(body, state)
        {{condition, body}, state}
      end)

    {else_ir, state} =
      if else_body, do: statements(else_body, state), else: {nil, state}

    {[at(offset, {:if, [{condition, body} | elsifs], else_ir}, state)], state}
  end

  # Liquid renders each when that matches, and the else when none before it did. A when after
  # the else is part of the else, and a second else is left out, as LiquidJS has them.
  defp statement({:case, subject, whens, offset}, state) do
    subject = value(subject, offset, state)
    {before, after_else} = Enum.split_while(whens, fn {values, _body} -> values != :else end)

    when_if = fn {values, body}, state ->
      condition =
        values
        |> Enum.map(&{:call, "eq", [subject, value(&1, offset, state)], []})
        |> Enum.reduce(&{:or, &2, &1})

      {body, state} = statements(body, state)
      {{condition, {:if, [{condition, body}], nil}}, state}
    end

    {branches, state} = Enum.map_reduce(before, state, when_if)

    {else_statements, state} =
      case after_else do
        [] ->
          {[], state}

        [{:else, body} | rest] ->
          {body, state} = statements(body, state)
          later = Enum.take_while(rest, fn {values, _body} -> values != :else end)

          {more, state} =
            Enum.map_reduce(later, state, fn {_values, body}, state -> statements(body, state) end)

          else_body = body ++ Enum.concat(more)

          case Enum.map(branches, &elem(&1, 0)) do
            [] ->
              {else_body, state}

            conditions ->
              {[{:if, [{{:not, Enum.reduce(conditions, &{:or, &2, &1})}, else_body}], nil}],
               state}
          end
      end

    statements = Enum.map(branches, &elem(&1, 1)) ++ else_statements
    {Enum.map(statements, &at(offset, &1, state)), state}
  end

  defp statement(
         {:for, name, collection, reversed, params, body, else_body, offset},
         state
       ) do
    {params, continue_key} = continued(params, name, collection, state)
    list = value(collection, offset, state)
    list = slice(list, params, offset, state)

    stopped =
      continue_key &&
        {:assign, continue_key,
         {:call, "add",
          [
            if(params[:offset], do: value(params[:offset], offset, state), else: {:literal, 0}),
            {:call, "length", [list], []}
          ], []}}

    list = if reversed, do: {:call, "reverse", [list], []}, else: list

    # A variable assigned anywhere in the body is the variable on the loop's next turns too.
    inner = %{
      state
      | locals: state.locals |> MapSet.union(assigned(body)) |> MapSet.put(name),
        captured: MapSet.delete(state.captured, name),
        loops: state.loops + 1
    }

    {body, inner} = statements(body, inner)

    after_state = %{state | locals: MapSet.union(state.locals, MapSet.delete(inner.locals, name))}

    {else_ir, state} =
      if else_body, do: statements(else_body, after_state), else: {nil, after_state}

    loop = at(offset, {:for, list, {:item, name}, body, else_ir, false}, state)
    {[loop | if(stopped, do: [at(offset, stopped, state)], else: [])], state}
  end

  defp statement({:tablerow, name, collection, params, body, offset}, state) do
    list = slice(value(collection, offset, state), params, offset, state)
    cols = params[:cols] && value(params[:cols], offset, state)

    inner = %{
      state
      | locals: MapSet.put(state.locals, name),
        captured: MapSet.delete(state.captured, name),
        loops: state.loops + 1
    }

    {body, inner} = statements(body, inner)
    state = %{state | locals: MapSet.union(state.locals, MapSet.delete(inner.locals, name))}
    {[at(offset, {:tablerow, list, {:item, name}, cols, body}, state)], state}
  end

  defp statement({:cycle, group, values, offset}, state) do
    values = Enum.map(values, &filtered(&1, offset, state))
    {[at(offset, {:cycle, value(group, offset, state), values, state.escape}, state)], state}
  end

  defp statement({:counter, name, kind, offset}, state),
    do: {[at(offset, {:counter, name, kind}, state)], state}

  defp statement({:assign, name, value, offset}, state) do
    value = filtered(value, offset, state)

    {[at(offset, {:assign, name, value}, state)],
     %{
       state
       | locals: MapSet.put(state.locals, name),
         captured: MapSet.delete(state.captured, name)
     }}
  end

  defp statement({:capture, name, body, offset}, state) do
    {body, state} = statements(body, state)

    # What's captured was escaped as it was written.
    {[at(offset, {:capture, name, body}, state)],
     %{
       state
       | locals: MapSet.put(state.locals, name),
         captured: MapSet.put(state.captured, name)
     }}
  end

  defp assigned({:assign, name, _value, _offset}), do: MapSet.new([name])
  defp assigned({:capture, name, body, _offset}), do: MapSet.put(assigned(body), name)

  defp assigned(list) when is_list(list),
    do: list |> Enum.map(&assigned/1) |> Enum.reduce(MapSet.new(), &MapSet.union/2)

  defp assigned(tuple) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> assigned()
  defp assigned(_other), do: MapSet.new()

  # `limit` and `offset` take part of the list, offset first. The loop ends at offset + limit,
  # so a negative offset takes away from the limit, as in LiquidJS.
  defp slice(list, params, offset, state) do
    from = params[:offset] && value(params[:offset], offset, state)
    list = if from, do: {:call, "liquid_offset", [list, from], []}, else: list

    case params[:limit] do
      nil -> list
      limit -> {:call, "liquid_limit", [list, value(limit, offset, state)] ++ List.wrap(from), []}
    end
  end

  # `offset: continue` starts where the last loop of the same variable and list stopped, which
  # a loop keeps in a variable of its own when the template continues one.
  defp continued(params, name, collection, state) do
    key = "__continue_#{name}_#{:erlang.phash2(collection)}"

    params =
      case params[:offset] do
        {:variable, "continue", []} -> Map.put(params, :offset, {:continue, key})
        _offset -> params
      end

    {params, if(state.continues?, do: key)}
  end

  defp at(offset, statement, state) do
    {line, column} = position(state.source, offset)
    {:at, %{line: line, column: column}, statement}
  end

  defp position(source, offset) do
    before = binary_part(source, 0, offset)
    lines = String.split(before, "\n")
    {length(lines), String.length(List.last(lines))}
  end

  # A final raw filter disables output escaping. An explicit final escape
  # filter has already produced escaped output.
  defp output({value, filters} = expression, offset, state) do
    {filters, escape} =
      case Enum.split(filters, -1) do
        {rest, [{"raw", [], []}]} -> {rest, false}
        {_, [{name, [], []}]} when name in ["escape", "escape_once"] -> {filters, false}
        _other -> {filters, state.escape and not captured?(expression, state)}
      end

    {:output, filtered({value, filters}, offset, state), escape}
  end

  defp captured?({{:variable, name, []}, []}, state), do: MapSet.member?(state.captured, name)
  defp captured?(_expression, _state), do: false

  ## Expressions

  defp filtered({value, filters}, offset, state),
    do: Enum.reduce(filters, value(value, offset, state), &filter(&1, &2, offset, state))

  defp filter({"default", [fallback], [{"allow_false", allow}]}, value, offset, state),
    do:
      {:call, "default", [value, value(fallback, offset, state), value(allow, offset, state)], []}

  # Liquid joins with a space, where Braces.Handlebars.ConversionHelpers' join joins with nothing.
  defp filter({"join", [], []}, value, _offset, _state),
    do: {:call, "join", [value, {:literal, " "}], []}

  # Liquid's map and sum take a key, which Braces.IR's take as `attribute`.
  defp filter({name, [attribute], []}, value, offset, state) when name in ["map", "sum"],
    do: {:call, name, [value], [{"attribute", value(attribute, offset, state)}]}

  # Liquid's sort is Braces.IR's case-sensitive sort, and sort_natural its sort.
  defp filter({name, args, []}, value, offset, state) when name in ["sort", "sort_natural"] do
    attribute =
      case args do
        [] -> []
        [attribute | _] -> [{"attribute", value(attribute, offset, state)}]
      end

    cased = if name == "sort", do: [{"case_sensitive", {:literal, true}}], else: []
    {:call, "sort", [value], cased ++ attribute}
  end

  # Jekyll's filters of an expression in a string, `where_exp: "item", "item.price > 10"`: the
  # expression read as the template is, with the item named by the first argument.
  defp filter({name, [{:literal, bind}, {:literal, expression}], []}, value, offset, state)
       when name in @expression_filters and is_binary(bind) and is_binary(expression) do
    inner = %{state | locals: MapSet.put(state.locals, bind)}

    if name == "group_by_exp" do
      key = filtered(parse_output(expression, offset), offset, inner)
      {:call, "liquid_group_by_keys", [value, {:collect, value, {:item, bind}, key}], []}
    else
      # where_exp keeps the items the expression is true for, and reject_exp those it's false
      # for, exactly; the others take any value JavaScript takes as true.
      test = condition(parse_condition(expression, offset, inner.operators), offset, inner)

      test =
        case name do
          "where_exp" -> {:call, "liquid_same", [test, {:literal, true}], []}
          "reject_exp" -> {:call, "liquid_same", [test, {:literal, false}], []}
          _find_or_has -> {:call, "liquid_js_truthy", [test], []}
        end

      selected = {:select, value, {:item, bind}, test}

      case name do
        "find_exp" -> {:call, "liquid_find", [selected], []}
        "has_exp" -> {:call, "liquid_has", [selected], []}
        "find_index_exp" -> {:call, "liquid_find_index", [value, selected], []}
        _where_or_reject -> selected
      end
    end
  end

  defp filter({name, _args, _named}, _value, offset, _state) when name in @expression_filters,
    do: unsupported("The #{name} filter takes a name and an expression in strings", offset)

  defp filter({"default", [fallback], []}, value, offset, state),
    do: {:default, value, value(fallback, offset, state), :empty}

  # A nil target, `where: "type", nil`, finds the items whose property is nil or missing, where
  # a value that's nil tests the property for truth.
  defp filter({name, [property, {:literal, nil}], []}, value, offset, state)
       when name in ~w(where reject has find find_index) do
    {:call, name, [value, value(property, offset, state), {:literal, nil}],
     [{"null", {:literal, true}}]}
  end

  defp filter({name, [property, :empty], []}, value, offset, state)
       when name in ~w(where reject has find find_index),
       do: {:call, name, [value, value(property, offset, state), {:literal, :empty}], []}

  defp filter({name, args, named}, value, offset, state),
    do:
      {:call, Map.get(@filters, name, name), [value | Enum.map(args, &value(&1, offset, state))],
       Enum.map(named, fn {key, argument} -> {key, value(argument, offset, state)} end)}

  defp value({:literal, value}, _offset, _state), do: {:literal, value}
  defp value({:continue, key}, _offset, _state), do: {:path, {:local, key}, []}
  # empty and blank, other than compared, are nothing, as LiquidJS writes them.
  defp value(special, _offset, _state) when special in [:empty, :blank], do: {:literal, ""}

  defp value({:range, from, to}, offset, state),
    do: {:call, "liquid_range", [value(from, offset, state), value(to, offset, state)], []}

  defp value({:variable, loop, accesses} = variable, offset, state)
       when loop in ["forloop", "tablerowloop"] and state.loops > 0 do
    {up, rest} = parentloops(Enum.map(accesses, &access_name/1), 0)

    case rest do
      [field] when is_map_key(@loop, field) and up < state.loops -> {:loop, @loop[field], up}
      _other -> unsupported("#{describe(variable)} isn't supported", offset)
    end
  end

  defp value({:variable, name, accesses}, offset, state) do
    base = if MapSet.member?(state.locals, name), do: {:local, name}, else: :root
    accesses(accesses, {:path, base, [name]}, offset, state) |> unroot()
  end

  defp describe({:variable, name, accesses}),
    do: Enum.join([name | Enum.map(accesses, &(access_name(&1) || "[…]"))], ".")

  defp parentloops(["parentloop" | rest], up), do: parentloops(rest, up + 1)
  defp parentloops(rest, up), do: {up, rest}

  defp access_name({:key, key}), do: key
  defp access_name(_access), do: nil

  # {:path, :root, [name | segments]} for data, {:path, {:local, name}, segments} for a
  # variable.
  defp unroot({:path, {:local, name}, [name | segments]}), do: {:path, {:local, name}, segments}
  defp unroot(value), do: value

  # .size, .first and .last are read as keys: Liquid's runtime gives a list's length and ends
  # for them (see Braces.IR.liquid_properties/1).
  defp accesses([], value, _offset, _state), do: value

  defp accesses([access | rest], {:path, base, segments}, offset, state) do
    segment =
      case access do
        {:key, key} -> key
        {:index, {:literal, key}} -> to_string(key)
        {:index, expression} -> value(expression, offset, state)
      end

    accesses(rest, {:path, base, segments ++ [segment]}, offset, state)
  end

  defp accesses([_access | _rest], _value, offset, _state),
    do: unsupported("A property of a filter's value isn't supported", offset)

  ## Conditions: Liquid groups `a and b or c` from the right.

  defp condition({:compare, left, nil, nil, child}, offset, state),
    do: child(filtered(left, offset, state), child, offset, state)

  defp condition({:compare, left, {:custom, name}, right, tail}, offset, state) do
    expression =
      {:liquid_operator, name, filtered(left, offset, state), filtered(right, offset, state)}

    child(expression, tail, offset, state)
  end

  defp condition({:compare, left, op, right, child}, offset, state) do
    left = operand(left, offset, state)
    right = operand(right, offset, state)
    child(compare(left, op, right, offset), child, offset, state)
  end

  defp child(value, nil, _offset, _state), do: value

  defp child(value, {op, condition}, offset, state),
    do: {op, value, condition(condition, offset, state)}

  defp operand({:empty, []}, _offset, _state), do: :empty
  defp operand({:blank, []}, _offset, _state), do: :blank
  defp operand(expression, offset, state), do: filtered(expression, offset, state)

  # LiquidJS: empty and blank equal nothing, themselves included, and order with nothing.
  defp compare(a, op, b, _offset) when a in [:empty, :blank] and b in [:empty, :blank],
    do: {:literal, op in ["!=", "<>"]}

  # LiquidJS's nil is a drop that equals neither empty nor blank, where a value that's nil does;
  # blank == nil is still true, as blank compares it.
  defp compare({:literal, nil}, op, special, _offset) when special in [:empty, :blank],
    do: {:literal, op in ["!=", "<>"]}

  defp compare(value, op, special, _offset)
       when special in [:empty, :blank] and op in ["==", "!=", "<>"],
       do: negate(op != "==", test(value, special))

  defp compare(special, op, value, _offset)
       when special in [:empty, :blank] and op in ["==", "!=", "<>"],
       do: negate(op != "==", test(value, special))

  defp compare(a, _op, b, _offset) when :empty in [a, b] or :blank in [a, b],
    do: {:literal, false}

  defp compare(a, "contains", b, _offset), do: {:call, "in", [b, a], []}
  defp compare(a, op, b, _offset), do: {:call, @operators[op], [a, b], []}

  defp test(value, :empty), do: {:call, "is", [value, {:literal, "liquid_empty"}], []}
  defp test(value, :blank), do: {:call, "is", [value, {:literal, "blank"}], []}

  defp negate(true, value), do: {:not, value}
  defp negate(false, value), do: value

  ## Markup: the expressions inside tags.

  defp parse_output(markup, offset) do
    case markup |> lex(offset) |> filtered_expression(offset) do
      {expression, []} ->
        expression

      {_expression, [token | _rest]} ->
        error("Unexpected #{token_text(token)} in #{inspect(String.trim(markup))}", offset)
    end
  end

  defp parse_value(markup, offset) do
    case markup |> lex(offset) |> primary(offset) do
      {value, []} ->
        value

      {_value, [token | _rest]} ->
        error("Unexpected #{token_text(token)} in #{inspect(String.trim(markup))}", offset)
    end
  end

  defp parse_whens(markup, offset) do
    tokens = lex(markup, offset)
    whens(tokens, offset, [])
  end

  defp whens(tokens, offset, acc) do
    {value, rest} = primary(tokens, offset)

    case rest do
      [] -> Enum.reverse([value | acc])
      [{:punct, ","} | rest] -> whens(rest, offset, [value | acc])
      [{:word, "or"} | rest] -> whens(rest, offset, [value | acc])
      [token | _] -> error("Unexpected #{token_text(token)} in when", offset)
    end
  end

  defp parse_condition(markup, offset, operators) do
    case markup |> lex(offset) |> condition_tokens(offset, operators) do
      {condition, []} ->
        condition

      {_condition, [token | _]} ->
        error("Unexpected #{token_text(token)} in #{inspect(String.trim(markup))}", offset)
    end
  end

  defp condition_tokens([], offset, _operators), do: error("Expected a condition", offset)

  defp condition_tokens(tokens, offset, operators) do
    {left, rest} = filtered_expression(tokens, offset)

    {op, right, rest} =
      case rest do
        [{:op, op} | rest] ->
          {right, rest} = filtered_expression(rest, offset)
          {op, right, rest}

        [{:word, "contains"} | rest] ->
          {right, rest} = filtered_expression(rest, offset)
          {"contains", right, rest}

        [{:word, name} | rest] when is_map_key(operators, name) ->
          {right, rest} = filtered_expression(rest, offset)
          {{:custom, name}, right, rest}

        rest ->
          {nil, nil, rest}
      end

    case rest do
      [{:word, logic} | rest] when logic in ["and", "or"] ->
        {child, rest} = condition_tokens(rest, offset, operators)
        {{:compare, left, op, right, {String.to_atom(logic), child}}, rest}

      rest ->
        {{:compare, left, op, right, nil}, rest}
    end
  end

  defp parse_for(markup, offset) do
    case lex(markup, offset) do
      [{:word, variable}, {:word, "in"} | rest] ->
        {collection, rest} = primary(rest, offset)
        {reversed, params} = for_params(rest, offset, false, %{})
        {variable, collection, reversed, params}

      _tokens ->
        error("Syntax Error in 'for loop' - Valid syntax: for [item] in [collection]", offset)
    end
  end

  defp for_params([], _offset, reversed, params), do: {reversed, params}

  defp for_params([{:word, "reversed"} | rest], offset, _reversed, params),
    do: for_params(rest, offset, true, params)

  defp for_params([{:word, param}, {:punct, ":"} | rest], offset, reversed, params)
       when param in ["limit", "offset", "cols"] do
    {value, rest} = primary(rest, offset)
    rest = with [{:punct, ","} | rest] <- rest, do: rest
    for_params(rest, offset, reversed, Map.put(params, String.to_atom(param), value))
  end

  defp for_params([token | _rest], offset, _reversed, _params),
    do: error("Unexpected #{token_text(token)} in for", offset)

  # A value with its filters: {value, [{name, args, named_args}]}.
  defp filtered_expression(tokens, offset) do
    {value, rest} = primary(tokens, offset)
    {filters, rest} = filters(rest, offset, [])
    {{value, filters}, rest}
  end

  defp filters([{:punct, "|"}, {:word, name} | rest], offset, acc) do
    {args, named, rest} =
      case rest do
        [{:punct, ":"} | rest] -> arguments(rest, offset, [], [])
        rest -> {[], [], rest}
      end

    filters(rest, offset, [{name, args, named} | acc])
  end

  defp filters([{:punct, "|"} | _rest], offset, _acc),
    do: error("Expected a filter's name", offset)

  defp filters(rest, _offset, acc), do: {Enum.reverse(acc), rest}

  defp arguments([{:word, key}, {:punct, ":"} | rest], offset, args, named) do
    {value, rest} = primary(rest, offset)
    next_argument(rest, offset, args, [{key, value} | named])
  end

  defp arguments(tokens, offset, args, named) do
    {value, rest} = primary(tokens, offset)
    next_argument(rest, offset, [value | args], named)
  end

  defp next_argument([{:punct, ","} | rest], offset, args, named),
    do: arguments(rest, offset, args, named)

  defp next_argument(rest, _offset, args, named),
    do: {Enum.reverse(args), Enum.reverse(named), rest}

  defp cycle_values(tokens, offset, acc \\ [])
  defp cycle_values([], _offset, acc), do: Enum.reverse(acc)

  defp cycle_values([{:punct, ","} | rest], offset, acc) do
    {value, rest} = filtered_expression(rest, offset)
    cycle_values(rest, offset, [value | acc])
  end

  defp cycle_values(tokens, offset, []) do
    {value, rest} = filtered_expression(tokens, offset)
    cycle_values(rest, offset, [value])
  end

  defp cycle_values([token | _rest], offset, _acc),
    do: error("Unexpected #{token_text(token)} in cycle", offset)

  defp primary([{:string, value} | rest], _offset), do: {{:literal, value}, rest}
  defp primary([{:number, value} | rest], _offset), do: {{:literal, value}, rest}

  defp primary([{:punct, "("} | rest], offset) do
    with {from, [{:punct, ".."} | rest]} <- primary(rest, offset),
         {to, [{:punct, ")"} | rest]} <- primary(rest, offset) do
      {{:range, from, to}, rest}
    else
      _other -> error("Invalid range", offset)
    end
  end

  defp primary([{:word, word} | rest], offset) do
    case {word, rest} do
      {"true", _} -> {{:literal, true}, rest}
      {"false", _} -> {{:literal, false}, rest}
      {nil_word, _} when nil_word in ["nil", "null"] -> {{:literal, nil}, rest}
      {"empty", _} -> {:empty, rest}
      {"blank", _} -> {:blank, rest}
      _other -> variable(word, rest, offset, [])
    end
  end

  defp primary([{:punct, "["} | _] = tokens, offset), do: variable(nil, tokens, offset, [])

  defp primary([token | _rest], offset),
    do: error("Unexpected #{token_text(token)}", offset)

  defp primary([], offset), do: error("Expected a value", offset)

  defp variable(name, [{:punct, "."}, {:word, key} | rest], offset, accesses),
    do: variable(name, rest, offset, [{:key, key} | accesses])

  defp variable(name, [{:punct, "["} | rest], offset, accesses) do
    case primary(rest, offset) do
      {index, [{:punct, "]"} | rest]} ->
        if name == nil do
          case index do
            {:literal, key} when is_binary(key) -> variable(key, rest, offset, accesses)
            _other -> unsupported("A computed variable name isn't supported", offset)
          end
        else
          variable(name, rest, offset, [{:index, index} | accesses])
        end

      _other ->
        error("Expected ] in a variable", offset)
    end
  end

  defp variable(name, rest, _offset, accesses),
    do: {{:variable, name, Enum.reverse(accesses)}, rest}

  defp lex(markup, offset) do
    case Combinators.liquid_expression(markup) do
      {:ok, tokens, "", _context, _line, _offset} ->
        Enum.map(tokens, fn {kind, text} -> token(kind, text) end)

      {:ok, _tokens, rest, _context, _line, _offset} ->
        error("Unexpected character #{inspect(String.first(rest))} in #{inspect(rest)}", offset)
    end
  end

  defp token(:string, text),
    do: {:string, unescape(binary_part(text, 1, byte_size(text) - 2))}

  defp token(:number, text) do
    if String.contains?(text, "."),
      do: {:number, String.to_float(text)},
      else: {:number, String.to_integer(text)}
  end

  defp token(:op, text), do: {:op, text}
  defp token(:punct, text), do: {:punct, text}
  defp token(:word, text), do: {:word, text}

  defp token_text({_kind, value}), do: inspect(value)

  defp error(description, offset), do: throw({:liquid_error, description, offset})
  defp unsupported(description, offset), do: throw({:liquid_error, description, offset})
end
