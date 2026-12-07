defmodule Braces.Parser.Combinators do
  @moduledoc false

  # parsec:Braces.Parser.Combinators
  import NimbleParsec

  until = fn delimiter ->
    repeat(lookahead_not(delimiter) |> bytes(1))
  end

  seek = fn delimiter ->
    ignore(until.(delimiter))
    |> byte_offset(delimiter)
  end

  # A complete tag is the delimiter, its byte offset, the body, and the end offset.
  tag = fn open, inner, close ->
    byte_offset(string(open))
    |> concat(reduce(inner, {IO, :iodata_to_binary, []}))
    |> ignore(string(close))
    |> byte_offset(empty())
  end

  no_braces = times(lookahead_not(choice([string("{"), string("}")])) |> bytes(1), min: 1)

  mustachio =
    choice([
      tag.("{{{", no_braces, "}}}"),
      tag.("{{", no_braces, "}}")
    ])

  defparsec(:mustachio_tag, ignore(until.(mustachio)) |> concat(mustachio))

  defparsec(
    :mailchimp_tag,
    seek.(string("*|"))
    |> concat(reduce(until.(string("|*")), {IO, :iodata_to_binary, []}))
    |> ignore(string("|*"))
    |> byte_offset(empty())
  )

  defparsec(:mustache_open, seek.(string("{{")))
  defparsec(:mustache_close, seek.(string("}}")))
  defparsec(:mustache_triple_close, seek.(string("}}}")))
  defparsec(:liquid_open, seek.(choice([string("{{"), string("{%")])))
  defparsec(:jinja_open, seek.(choice([string("{{"), string("{%"), string("{#")])))
  defparsec(:jinja_comment_close, seek.(string("#}")))

  digits = ascii_string([?0..?9], min: 1)
  word_start = ascii_char([?a..?z, ?A..?Z, ?_])
  word_char = [?a..?z, ?A..?Z, ?0..?9, ?_]
  combine = fn parts -> reduce(parts, {IO, :iodata_to_binary, []}) end
  symbols = fn values -> choice(Enum.map(values, &string/1)) end

  quoted = fn quote, escaped_char ->
    string(<<quote>>)
    |> repeat(
      choice([
        string("\\") |> concat(escaped_char),
        lookahead_not(choice([string(<<quote>>), string("\\")])) |> bytes(1)
      ])
    )
    |> string(<<quote>>)
    |> then(combine)
  end

  liquid_quoted =
    choice(Enum.map([?', ?"], &quoted.(&1, lookahead_not(string("\n")) |> bytes(1))))

  liquid_number =
    optional(string("-"))
    |> concat(digits)
    |> optional(string(".") |> concat(digits))
    |> lookahead_not(choice([ascii_char(word_char), string(".") |> lookahead_not(string("."))]))
    |> then(combine)

  liquid_word =
    word_start
    |> repeat(ascii_char([?- | word_char]))
    |> optional(string("?"))
    |> then(combine)

  liquid_hyphenated_word =
    choice([
      string("-") |> concat(liquid_word) |> then(combine),
      optional(string("-"))
      |> concat(digits)
      |> string("-")
      |> ascii_string([?- | word_char], min: 1)
      |> optional(string("?"))
      |> then(combine)
    ])

  liquid_token =
    choice([
      ignore(ascii_string(~c" \t\r\n\f\v", min: 1)),
      unwrap_and_tag(liquid_quoted, :string),
      unwrap_and_tag(liquid_hyphenated_word, :word),
      unwrap_and_tag(liquid_number, :number),
      unwrap_and_tag(symbols.(~w(== != <> <= >= < >)), :op),
      unwrap_and_tag(symbols.(~w(.. . [ ] | : ,) ++ ["(", ")"]), :punct),
      unwrap_and_tag(liquid_word, :word)
    ])

  defparsec(:liquid_expression, repeat(liquid_token))

  jinja_digits = ascii_char([?0..?9]) |> repeat(ascii_char([?0..?9, ?_]))
  exponent = ascii_char(~c"eE") |> optional(ascii_char(~c"+-")) |> concat(jinja_digits)

  jinja_number =
    choice([
      ascii_char(~c"0")
      |> ascii_char(~c"xX")
      |> ascii_string([?0..?9, ?a..?f, ?A..?F, ?_], min: 1),
      ascii_char(~c"0") |> ascii_char(~c"oO") |> ascii_string([?0..?7, ?_], min: 1),
      ascii_char(~c"0") |> ascii_char(~c"bB") |> ascii_string([?0..?1, ?_], min: 1),
      jinja_digits |> optional(string(".") |> concat(jinja_digits)) |> optional(exponent)
    ])
    |> then(combine)

  jinja_word =
    ascii_char([?a..?z, ?A..?Z, ?_, ?$]) |> repeat(ascii_char([?$ | word_char])) |> combine.()

  jinja_symbols =
    symbols.(
      ~w(?? === !== == != <= >= // ** .. < > | : . , [ ] { } + - * / % ~ = ?) ++ ["(", ")"]
    )

  defparsec(:jinja_index, digits)

  defparsec(
    :jinja_token,
    choice([
      unwrap_and_tag(jinja_number, :number),
      unwrap_and_tag(jinja_word, :name),
      unwrap_and_tag(jinja_symbols, :op)
    ])
  )

  quoted_string = choice(Enum.map([?', ?"], &quoted.(&1, bytes(1))))

  quotes = symbols.(["'", "\""])

  outside_quotes = fn delimiter ->
    repeat(
      choice([
        ignore(quoted_string),
        lookahead_not(choice([delimiter, quotes])) |> ignore(bytes(1))
      ])
    )
  end

  liquid_close = fn delimiter ->
    outside_quotes.(delimiter)
    |> concat(
      choice([
        byte_offset(delimiter),
        # LiquidJS falls back to a literal closer after an unterminated quote.
        lookahead(quotes) |> concat(seek.(delimiter))
      ])
    )
  end

  # Braces in a Jinja output expression belong to maps before they can close the tag.
  defcombinatorp(
    :jinja_map,
    ignore(string("{"))
    |> repeat(
      choice([
        ignore(quoted_string),
        parsec(:jinja_map),
        lookahead_not(symbols.(["{", "}", "'", "\""])) |> ignore(bytes(1))
      ])
    )
    |> ignore(string("}"))
  )

  defparsec(
    :jinja_output_close,
    repeat(
      choice([
        ignore(quoted_string),
        parsec(:jinja_map),
        lookahead_not(symbols.(["}}", "{", "'", "\""])) |> ignore(bytes(1))
      ])
    )
    |> byte_offset(string("}}"))
  )

  defparsec(:jinja_statement_close, outside_quotes.(string("%}")) |> byte_offset(string("%}")))
  defparsec(:liquid_output_close, liquid_close.(string("}}")))
  defparsec(:liquid_statement_close, liquid_close.(string("%}")))
  defparsec(:jinja_string, quoted_string)

  mustache_prefix = [
    {"!", :comment},
    {"#", :section},
    {"^", :inverted},
    {"/", :close},
    {">", :partial},
    {"<", :parent},
    {"$", :block},
    {"&", :unescaped},
    {"=", :delimiters}
  ]

  mustachio_prefix = [
    {"#each ", :each},
    {"#", :section},
    {"^", :inverted},
    {"/", :close},
    {"&", :unescaped},
    {"!", :comment}
  ]

  prefix = fn prefixes ->
    choice(Enum.map(prefixes, fn {text, kind} -> replace(string(text), kind) end))
  end

  defparsec(:mustache_prefix, prefix.(mustache_prefix))
  defparsec(:mustachio_prefix, prefix.(mustachio_prefix))
  defparsec(:mustache_dynamic_delimiter, repeat_while(ignore(bytes(1)), {:until_delimiter, []}))

  merge_name = ascii_string(word_char, min: 1)
  merge_path = merge_name |> repeat(string(":") |> concat(merge_name)) |> eos()

  defparsec(:mailchimp_name, merge_path)

  merge_space = ignore(repeat(ascii_char(~c" \t\r\n\f\v")))

  defparsec(
    :mailchimp_condition,
    merge_space
    |> concat(merge_name)
    |> concat(merge_space)
    |> concat(symbols.(~w(>= <= != = > <)))
    |> concat(merge_space)
    |> concat(combine.(repeat(bytes(1))))
  )

  block_space = ignore(repeat(ascii_char(~c" \t\r\n\f\v")))

  block = fn names, markers, tail ->
    byte_offset(ignore(string("{%")))
    |> tag(optional(markers), :left)
    |> concat(block_space)
    |> concat(names)
    |> concat(tail)
  end

  end_marker = fn markers ->
    block_space
    |> tag(optional(markers), :right)
    |> ignore(string("%}"))
  end

  complete_block = fn parser ->
    ignore(until.(parsec(parser))) |> parsec(parser) |> byte_offset(empty())
  end

  defcombinatorp(
    :jinja_raw_end_syntax,
    block.(
      symbols.(~w(endraw endverbatim endcomment)),
      symbols.(["-", "+"]),
      end_marker.(symbols.(["-", "+"]))
    )
  )

  defcombinatorp(
    :liquid_raw_end_syntax,
    block.(symbols.(~w(endraw enddoc)), string("-"), end_marker.(string("-")))
  )

  comment_name_boundary = lookahead_not(ascii_char(word_char))
  comment_rest = ignore(repeat(lookahead_not(string("%")) |> bytes(1))) |> ignore(string("%}"))

  defcombinatorp(
    :liquid_comment_tag_syntax,
    block.(
      symbols.(~w(endcomment comment endraw raw)) |> concat(comment_name_boundary),
      string("-"),
      comment_rest
    )
  )

  defparsec(:jinja_raw_end, complete_block.(:jinja_raw_end_syntax))
  defparsec(:liquid_raw_end, complete_block.(:liquid_raw_end_syntax))
  defparsec(:liquid_comment_tag, complete_block.(:liquid_comment_tag_syntax))

  defparsec(
    :liquid_header,
    choice([string("#"), word_start |> repeat(ascii_char(word_char)) |> then(combine)])
  )

  header_space = ascii_char(~c" \t\r\n\f\v")

  defparsec(
    :jinja_header,
    choice([
      string("call") |> lookahead(string("(")),
      times(lookahead_not(header_space) |> bytes(1), min: 1)
      |> then(combine)
      |> ignore(repeat(header_space))
    ])
  )

  # parsec:Braces.Parser.Combinators

  defp until_delimiter(rest, %{delimiter: delimiter} = context, _line, _offset) do
    if String.starts_with?(rest, delimiter), do: {:halt, context}, else: {:cont, context}
  end
end
