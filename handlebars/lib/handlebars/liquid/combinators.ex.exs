defmodule Handlebars.Liquid.Combinators do
  @moduledoc false

  # parsec:Handlebars.Liquid.Combinators
  import NimbleParsec

  located = fn combinator, tag ->
    byte_offset(empty()) |> concat(byte_offset(combinator)) |> tag(tag)
  end

  join = fn combinator -> reduce(combinator, {Enum, :join, []}) end

  ws = ignore(repeat(ascii_char([?\s, ?\t, ?\n, ?\r, ?\f, ?\v])))

  tag_start = join.(string("{%") |> optional(string("-"))) |> concat(ws)
  tag_end = join.(optional(string("-")) |> string("%}"))
  object_start = join.(string("{{") |> optional(string("-"))) |> concat(ws)
  object_end = join.(optional(string("-")) |> string("}}"))
  markup_end = choice([string("-}}"), string("}}"), string("-%}"), string("%}")])

  identifier_char =
    choice([
      ascii_char([?a..?z, ?A..?Z, ?0..?9, ?_]),
      ascii_char([?-]) |> lookahead_not(choice([string("}}"), string("%}")]))
    ])

  identifier =
    ascii_char([?a..?z, ?A..?Z, ?_])
    |> repeat(identifier_char)
    |> optional(ascii_char([??]))
    |> reduce({List, :to_string, []})

  word = fn name -> string(name) |> lookahead_not(identifier_char) end

  words = fn
    [name] -> word.(name)
    names -> choice(Enum.map(names, word))
  end

  string_literal =
    choice([
      ignore(string("'")) |> optional(utf8_string([{:not, ?'}], min: 1)) |> ignore(string("'")),
      ignore(string(~s(")))
      |> optional(utf8_string([{:not, ?"}], min: 1))
      |> ignore(string(~s(")))
    ])
    |> reduce({Enum, :join, []})
    |> unwrap_and_tag(:string)

  number =
    optional(string("-"))
    |> ascii_string([?0..?9], min: 1)
    |> optional(string(".") |> ascii_string([?0..?9], min: 1))
    |> reduce({Enum, :join, []})
    |> unwrap_and_tag(:number)

  access =
    choice([
      ws |> ignore(string(".")) |> concat(ws) |> unwrap_and_tag(identifier, :dot),
      ws
      |> ignore(string("["))
      |> concat(ws)
      |> parsec(:argument)
      |> concat(ws)
      |> ignore(string("]"))
      |> tag(:bracket)
    ])

  defcombinatorp(
    :variable,
    located.(
      choice([unwrap_and_tag(identifier, :name), lookahead(string("["))]) |> repeat(access),
      :variable
    )
  )

  range =
    located.(
      ignore(string("("))
      |> concat(ws)
      |> parsec(:argument)
      |> concat(ws)
      |> ignore(string(".."))
      |> concat(ws)
      |> parsec(:argument)
      |> concat(ws)
      |> ignore(string(")")),
      :range
    )

  defcombinatorp(
    :argument,
    choice([
      located.(string_literal, :literal),
      located.(number, :literal),
      range,
      parsec(:variable)
    ])
  )

  named_argument =
    located.(
      unwrap_and_tag(identifier, :name)
      |> concat(ws)
      |> ignore(string(":"))
      |> concat(ws)
      |> parsec(:argument),
      :named
    )

  filter_argument = choice([named_argument, parsec(:argument)])

  filter =
    ignore(string("|"))
    |> concat(ws)
    |> concat(
      located.(
        unwrap_and_tag(identifier, :name)
        |> optional(
          ws
          |> ignore(string(":"))
          |> concat(ws)
          |> concat(filter_argument)
          |> repeat(ws |> ignore(string(",")) |> concat(ws) |> concat(filter_argument))
        ),
        :filter
      )
    )

  expression =
    located.(
      choice([
        parsec(:argument) |> repeat(ws |> concat(filter)),
        lookahead(markup_end)
      ]),
      :expression
    )

  comparison =
    choice([
      string("=="),
      string("!="),
      string("<>"),
      string("<="),
      string(">="),
      string("<"),
      string(">"),
      word.("contains")
    ])

  defcombinatorp(
    :condition,
    parsec(:argument)
    |> optional(ws |> ignore(comparison) |> concat(ws) |> parsec(:argument))
    |> optional(
      ws
      |> ignore(choice([word.("and"), word.("or")]))
      |> concat(ws)
      |> parsec(:condition)
    )
  )

  parameter = fn names ->
    words.(names)
    |> concat(ws)
    |> string(":")
    |> concat(ws)
    |> parsec(:argument)
  end

  loop_markup = fn names ->
    parsec(:variable)
    |> concat(ws)
    |> ignore(word.("in"))
    |> concat(ws)
    |> parsec(:argument)
    |> optional(ws |> ignore(word.("reversed")))
    |> repeat(ws |> optional(string(",")) |> concat(ws) |> ignore(parameter.(names)))
  end

  when_values =
    parsec(:argument)
    |> repeat(
      ws
      |> ignore(choice([string(","), word.("or")]))
      |> concat(ws)
      |> parsec(:argument)
    )

  cycle_markup =
    optional(parsec(:argument) |> concat(ws) |> string(":"))
    |> concat(ws)
    |> parsec(:argument)
    |> repeat(ws |> string(",") |> concat(ws) |> parsec(:argument))

  markups = [
    {~w(if elsif unless), parsec(:condition)},
    {~w(case), parsec(:argument)},
    {~w(when), when_values},
    {~w(for), loop_markup.(~w(limit offset))},
    {~w(tablerow), loop_markup.(~w(limit offset cols))},
    {~w(assign),
     parsec(:variable) |> concat(ws) |> string("=") |> concat(ws) |> concat(expression)},
    {~w(capture increment decrement), parsec(:argument)},
    {~w(echo), expression},
    {~w(cycle), cycle_markup},
    {~w(else endif endunless endcase endfor endtablerow endcapture ifchanged endifchanged break continue),
     empty()}
  ]

  known_tag =
    located.(
      tag_start
      |> choice(
        for {names, markup} <- markups do
          unwrap_and_tag(words.(names), :name)
          |> concat(ws)
          |> concat(tag(markup, :markup))
        end
      )
      |> concat(ws)
      |> concat(tag_end),
      :tag
    )

  other_tag =
    located.(
      tag_start
      |> unwrap_and_tag(ascii_string([?a..?z, ?A..?Z, ?0..?9, ?_], min: 1), :name)
      |> ignore(repeat(lookahead_not(tag_end) |> utf8_char([])))
      |> concat(tag_end),
      :other_tag
    )

  object =
    located.(
      object_start
      |> concat(expression)
      |> concat(ws)
      |> concat(object_end),
      :object
    )

  other_object =
    located.(
      object_start
      |> ignore(repeat(lookahead_not(object_end) |> utf8_char([])))
      |> concat(object_end),
      :other_object
    )

  block_tag = fn name -> tag_start |> ignore(word.(name)) |> concat(ws) |> concat(tag_end) end

  verbatim = fn name, tag ->
    stop = block_tag.("end" <> name)

    located.(
      block_tag.(name)
      |> concat(
        located.(
          repeat(lookahead_not(stop) |> utf8_char([])) |> reduce({List, :to_string, []}),
          :body
        )
      )
      |> concat(stop),
      tag
    )
  end

  raw = verbatim.("raw", :raw)
  doc = verbatim.("doc", :doc)

  comment_tag = fn name ->
    tag_start
    |> ignore(word.(name))
    |> ignore(repeat(lookahead_not(tag_end) |> utf8_char([])))
    |> concat(tag_end)
  end

  comment_skip =
    choice([
      string("{{")
      |> repeat(lookahead_not(choice([string("}"), string("{%")])) |> utf8_char([]))
      |> choice([
        string("}"),
        string("{%") |> repeat(lookahead_not(string("%}")) |> utf8_char([])) |> string("%}")
      ]),
      tag_start
      |> lookahead_not(choice([word.("endcomment"), word.("comment"), word.("raw")]))
      |> repeat(lookahead_not(string("%}")) |> utf8_char([]))
      |> string("%}"),
      lookahead_not(comment_tag.("endcomment")) |> utf8_char([])
    ])

  defcombinatorp(
    :comment,
    located.(
      comment_tag.("comment")
      |> concat(
        ignore(repeat(choice([ignore(raw), ignore(parsec(:comment)), ignore(comment_skip)])))
      )
      |> concat(comment_tag.("endcomment")),
      :comment
    )
  )

  inline_comment =
    located.(
      tag_start
      |> ignore(string("#"))
      |> ignore(repeat(lookahead_not(tag_end) |> utf8_char([])))
      |> concat(tag_end),
      :inline_comment
    )

  text =
    located.(
      times(
        choice([
          utf8_string([{:not, ?{}], min: 1),
          string("{") |> lookahead_not(ascii_char([?{, ?%]))
        ]),
        min: 1
      )
      |> reduce({Enum, :join, []}),
      :text
    )

  defparsec(
    :template,
    repeat(
      choice([
        raw,
        doc,
        parsec(:comment),
        inline_comment,
        known_tag,
        other_tag,
        object,
        other_object,
        text
      ])
    )
    |> eos()
  )

  # parsec:Handlebars.Liquid.Combinators

  def parse(source) do
    case template(source) do
      {:ok, nodes, "", _context, _line, _offset} -> {:ok, nodes}
      {:error, _reason, _rest, _context, _line, offset} -> {:error, offset}
    end
  end
end
