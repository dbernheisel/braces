defmodule Braces.Handlebars.Combinators do
  @moduledoc false

  # parsec:Braces.Handlebars.Combinators
  import NimbleParsec

  js_space =
    [?\t, ?\n, ?\v, ?\f, ?\r, ?\s, 0xA0, 0x1680, 0x2000..0x200A] ++
      [0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF]

  located = fn combinator, tag ->
    byte_offset(empty()) |> concat(byte_offset(combinator)) |> tag(tag)
  end

  ws = ignore(repeat(utf8_char(js_space)))

  lookahead_char =
    utf8_char(js_space ++ [?=, ?~, ?}, ?/, ?., ?), ?], ?|])

  literal_lookahead_char = utf8_char(js_space ++ [?~, ?}, ?), ?]])

  not_id_chars =
    Enum.map(
      js_space ++ [?!, ?", ?#, ?%..?,, ?., ?/, ?;..?>, ?@, ?[..?^, ?`, ?{..?~],
      &{:not, &1}
    )

  plain_id = utf8_string(not_id_chars, min: 1) |> lookahead(lookahead_char)

  escaped_id =
    string("[")
    |> repeat(choice([string("\\\\"), string("\\]"), utf8_string([{:not, ?]}], 1)]))
    |> string("]")
    |> reduce({Enum, :join, []})
    |> map({:unescape_literal, []})

  id =
    choice([
      escaped_id,
      string(".."),
      string(".") |> lookahead(lookahead_char),
      plain_id
    ])

  separator =
    choice([
      string("/"),
      string(".#"),
      string(".") |> lookahead_not(choice([string("."), lookahead_char]))
    ])

  segments =
    id
    |> unwrap_and_tag(:id)
    |> repeat(
      ws
      |> concat(unwrap_and_tag(separator, :sep))
      |> concat(ws)
      |> unwrap_and_tag(id, :id)
    )

  double_quoted =
    ignore(string(~s(")))
    |> repeat(choice([string(~S(\")) |> replace(~s(")), utf8_string([{:not, ?"}], 1)]))
    |> ignore(string(~s(")))
    |> reduce({Enum, :join, []})

  single_quoted =
    ignore(string("'"))
    |> repeat(choice([string(~S(\')) |> replace("'"), utf8_string([{:not, ?'}], 1)]))
    |> ignore(string("'"))
    |> reduce({Enum, :join, []})

  number =
    optional(string("-"))
    |> ascii_string([?0..?9], min: 1)
    |> optional(string(".") |> ascii_string([?0..?9], min: 1))
    |> lookahead(literal_lookahead_char)
    |> reduce({Enum, :join, []})

  keyword = fn word -> string(word) |> lookahead(literal_lookahead_char) end

  helper_name =
    choice([
      located.(choice([double_quoted, single_quoted]), :string),
      located.(number, :number),
      located.(choice([keyword.("true"), keyword.("false")]), :boolean),
      located.(keyword.("undefined"), :undefined),
      located.(keyword.("null"), :null),
      located.(ignore(string("@")) |> concat(ws) |> concat(segments), :data_path),
      located.(segments, :path)
    ])

  hash_start = id |> concat(ws) |> string("=")

  hash_pair =
    located.(
      unwrap_and_tag(id, :id)
      |> concat(ws)
      |> ignore(string("="))
      |> concat(ws)
      |> parsec(:expr),
      :pair
    )

  hash = ws |> concat(located.(hash_pair |> repeat(ws |> concat(hash_pair)), :hash))

  block_params_start = string("as") |> times(utf8_char(js_space), min: 1) |> string("|")

  call_arguments =
    repeat(
      ws
      |> lookahead_not(hash_start)
      |> lookahead_not(block_params_start)
      |> parsec(:expr)
    )
    |> tag(:params)
    |> concat(optional(hash))

  sexpr =
    ignore(string("("))
    |> concat(ws)
    |> choice([
      located.(hash, :hash_literal) |> concat(ws) |> ignore(string(")")),
      parsec(:expr) |> concat(call_arguments) |> concat(ws) |> ignore(string(")")) |> tag(:call)
    ])

  defcombinatorp(
    :expr,
    choice([
      located.(
        located.(sexpr, :sexpr)
        |> concat(ws)
        |> unwrap_and_tag(separator, :sep)
        |> concat(ws)
        |> concat(segments),
        :sexpr_path
      ),
      located.(sexpr, :sexpr),
      helper_name
    ])
  )

  open = fn marker ->
    string("{{") |> optional(string("~")) |> concat(marker) |> reduce({Enum, :join, []})
  end

  close =
    ws
    |> lookahead_not(string("}}}"))
    |> concat(optional(string("~")))
    |> string("}}")
    |> reduce({Enum, :join, []})

  close_unescaped =
    ws
    |> lookahead_not(string("}}}}"))
    |> string("}")
    |> optional(string("~"))
    |> string("}}")
    |> reduce({Enum, :join, []})

  else_word = repeat(utf8_char(js_space)) |> string("else")

  inverse =
    located.(
      string("{{")
      |> optional(string("~"))
      |> choice([
        string("^") |> repeat(utf8_char(js_space)),
        else_word |> repeat(utf8_char(js_space))
      ])
      |> optional(string("~"))
      |> string("}}")
      |> reduce({List, :to_string, []}),
      :inverse
    )

  call = parsec(:expr) |> concat(call_arguments)

  block_params =
    ws
    |> ignore(block_params_start)
    |> times(ws |> concat(id), min: 1)
    |> concat(ws)
    |> ignore(string("|"))
    |> tag(:block_params)

  open_tag = fn marker, tag ->
    located.(
      open.(marker)
      |> concat(ws)
      |> concat(call)
      |> optional(block_params)
      |> concat(close),
      tag
    )
  end

  open_block =
    open_tag.(string("#") |> optional(string("*")) |> lookahead_not(string(">")), :open)

  open_inverse =
    open_tag.(
      string("^")
      |> lookahead_not(repeat(utf8_char(js_space)) |> optional(string("~")) |> string("}}")),
      :open
    )

  open_inverse_chain =
    open_tag.(
      else_word
      |> lookahead_not(repeat(utf8_char(js_space)) |> optional(string("~")) |> string("}}")),
      :open
    )

  defcombinatorp(
    :close_block,
    located.(open.(string("/")) |> concat(ws) |> concat(helper_name) |> concat(close), :close)
  )

  defcombinatorp(:open_block, open_block)
  defcombinatorp(:open_inverse, open_inverse)
  defcombinatorp(:open_inverse_chain, open_inverse_chain)
  defcombinatorp(:inverse, inverse)

  partial_block_open = open.(string("#>")) |> concat(ws) |> concat(call) |> concat(close)
  defcombinatorp(:partial_block_open, partial_block_open)

  defcombinatorp(
    :inverse_chain,
    choice([
      located.(parsec(:inverse) |> parsec(:program), :inverse_and_program),
      located.(
        parsec(:open_inverse_chain) |> parsec(:program) |> optional(parsec(:inverse_chain)),
        :chain
      )
    ])
  )

  block =
    located.(
      parsec(:open_block)
      |> parsec(:program)
      |> optional(parsec(:inverse_chain))
      |> parsec(:close_block),
      :block
    )

  inverted_block =
    located.(
      parsec(:open_inverse)
      |> parsec(:program)
      |> optional(located.(parsec(:inverse) |> parsec(:program), :inverse_and_program))
      |> parsec(:close_block),
      :inverted_block
    )

  mustache_open =
    open.(choice([string("&"), optional(string("*"))]))
    |> lookahead_not(choice([string("/"), string("^"), string("!"), string("#"), string(">")]))
    |> lookahead_not(else_word)

  mustache =
    choice([
      located.(
        open.(string("{"))
        |> concat(ws)
        |> concat(call)
        |> concat(close_unescaped),
        :mustache
      ),
      located.(
        mustache_open
        |> concat(ws)
        |> concat(located.(hash, :hash_literal))
        |> concat(close),
        :hash_mustache
      ),
      located.(
        mustache_open
        |> concat(ws)
        |> concat(call)
        |> concat(close),
        :mustache
      )
    ])

  partial =
    located.(
      open.(string(">")) |> concat(ws) |> concat(call) |> concat(close),
      :partial
    )

  partial_block =
    located.(
      parsec(:partial_block_open)
      |> parsec(:program)
      |> parsec(:close_block),
      :partial_block
    )

  comment_end = string("--") |> optional(string("~")) |> string("}}")

  comment =
    located.(
      choice([
        open.(string("!"))
        |> lookahead(string("--"))
        |> repeat(lookahead_not(comment_end) |> utf8_string([], 1))
        |> concat(comment_end),
        open.(string("!"))
        |> lookahead_not(string("--"))
        |> repeat(lookahead_not(string("}}")) |> utf8_string([], 1))
        |> string("}}")
      ])
      |> reduce({Enum, :join, []}),
      :comment
    )

  raw_close_id =
    ignore(string("{{{{/"))
    |> utf8_string(not_id_chars, min: 1)
    |> ignore(string("}}}}"))

  raw_text =
    located.(times(lookahead_not(string("{{{{")) |> utf8_string([], 1), min: 1), :content)

  defcombinatorp(
    :raw_nested,
    located.(string("{{{{") |> lookahead_not(string("/")), :content)
    |> repeat(choice([parsec(:raw_nested), raw_text]))
    |> concat(located.(raw_close_id |> reduce({:raw_close_text, []}), :content))
  )

  raw_block =
    located.(
      string("{{{{")
      |> concat(ws)
      |> concat(call)
      |> concat(ws)
      |> ignore(string("}}}}"))
      |> concat(repeat(choice([parsec(:raw_nested), raw_text])) |> tag(:contents))
      |> concat(raw_close_id |> unwrap_and_tag(:close)),
      :raw_block
    )

  plain_char =
    lookahead_not(choice([string("{{"), string("\\\\{{"), string("\\{{")]))
    |> utf8_string([], 1)

  escaped_text_stop = choice([string("{{"), string("\\{{"), string("\\\\{{"), eos()])

  content =
    choice([
      located.(repeat(plain_char) |> ignore(string("\\")) |> lookahead(string("{{")), :content)
      |> concat(
        located.(
          string("{{") |> repeat(lookahead_not(escaped_text_stop) |> utf8_string([], 1)),
          :content
        )
      ),
      located.(
        times(plain_char, min: 1)
        |> optional(string("\\") |> ignore(string("\\")) |> lookahead(string("{{"))),
        :content
      ),
      located.(string("\\") |> ignore(string("\\")) |> lookahead(string("{{")), :content)
    ])

  statement =
    choice([
      comment,
      raw_block,
      partial_block,
      partial,
      block,
      inverted_block,
      mustache,
      content
    ])

  defcombinatorp(:program, located.(repeat(statement), :program))

  defparsec(:template, parsec(:program) |> eos())

  defparsec(
    :block_tag,
    choice([
      parsec(:open_block) |> unwrap_and_tag(:block),
      parsec(:open_inverse) |> unwrap_and_tag(:inverted),
      parsec(:partial_block_open) |> tag(:partial_open) |> unwrap_and_tag(:partial_block),
      parsec(:inverse) |> replace(:inverse),
      parsec(:open_inverse_chain) |> replace(:chain),
      parsec(:close_block) |> unwrap_and_tag(:close)
    ])
  )

  defparsec(:statements, parsec(:program))

  # parsec:Braces.Handlebars.Combinators

  def parse(source) do
    case template(source) do
      {:ok, [program], "", _context, _line, _offset} -> {:ok, program}
      {:error, _reason, _rest, _context, _line, _offset} -> failure(source, 0, [], [])
    end
  end

  defp failure(source, offset, open, parsed) do
    {:ok, [program], rest, _context, _line, _offset} =
      statements(binary_slice(source, offset..-1//1), byte_offset: offset)

    offset = byte_size(source) - byte_size(rest)

    with {:ok, [tag], after_tag, _context, _line, _offset} <- block_tag(rest, byte_offset: offset),
         {:ok, open, parsed} <- step(tag, open, [program | parsed]) do
      failure(source, byte_size(source) - byte_size(after_tag), open, parsed)
    else
      _error -> {:error, offset, Enum.reverse([program | parsed])}
    end
  end

  defp step({:close, close}, [{_kind, block, _branch} | open], parsed),
    do: {:ok, open, [{:closed, [block, close]} | parsed]}

  defp step(:inverse, [{kind, block, branch} | open], parsed)
       when (kind == :block and branch != :inverse) or (kind == :inverted and branch == :none),
       do: {:ok, [{kind, block, :inverse} | open], parsed}

  defp step(:chain, [{:block, block, branch} | open], parsed) when branch != :inverse,
    do: {:ok, [{:block, block, :chain} | open], parsed}

  defp step({kind, block}, open, parsed) when kind in [:block, :inverted, :partial_block],
    do: {:ok, [{kind, block, :none} | open], parsed}

  defp step(_tag, _open, _parsed), do: :error

  defp unescape_literal(literal), do: Regex.replace(~r/\\([\\\]])/, literal, "\\1")

  defp raw_close_text([id]), do: "{{{{/" <> id <> "}}}}"
end
