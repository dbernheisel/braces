defmodule Braces.Handlebars.WhitespaceControl do
  @moduledoc false

  alias Braces.IR

  @js_spaces [?\t, ?\n, ?\v, ?\f, ?\r, ?\s, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F] ++
               [0x3000, 0xFEFF] ++ Enum.to_list(0x2000..0x200A)

  def process(%IR{} = program, opts \\ []) do
    program(program, true, not Keyword.get(opts, :ignore_standalone, false))
  end

  defp program(%{body: body} = program, root?, standalone?) do
    body =
      Enum.reduce(0..(length(body) - 1)//1, body, fn i, body ->
        {current, strip} = accept(Enum.at(body, i), standalone?)
        body = List.replace_at(body, i, current)
        apply_strip(body, i, strip, root?, standalone?)
      end)

    %{program | body: body}
  end

  defp apply_strip(body, _i, nil, _root?, _standalone?), do: body

  defp apply_strip(body, i, strip, root?, standalone?) do
    prev? = prev_whitespace?(body, i, root?)
    next? = next_whitespace?(body, i, root?)
    open_standalone? = standalone? and Map.get(strip, :open_standalone, false) and prev?
    close_standalone? = standalone? and Map.get(strip, :close_standalone, false) and next?

    inline_standalone? =
      standalone? and Map.get(strip, :inline_standalone, false) and prev? and next?

    body = if flag(strip, :close), do: omit_right(body, i, true), else: body
    body = if flag(strip, :open), do: elem(omit_left(body, i, true), 0), else: body

    body
    |> inline_standalone(i, inline_standalone?)
    |> open_standalone(i, open_standalone?)
    |> close_standalone(i, close_standalone?)
  end

  defp inline_standalone(body, _i, false), do: body

  defp inline_standalone(body, i, true) do
    body = omit_right(body, i, false)
    {body, stripped?} = omit_left(body, i, false)

    case Enum.at(body, i) do
      {:partial_call, partial, _indent} when stripped? ->
        {:text, _text, %{original: previous}} = Enum.at(body, i - 1)

        case Regex.run(~r/(?:^|[^ \t])([ \t]+)$/, previous) do
          [_, indent] -> List.replace_at(body, i, {:partial_call, partial, indent})
          nil -> body
        end

      _ ->
        body
    end
  end

  defp open_standalone(body, _i, false), do: body

  defp open_standalone(body, i, true) do
    body
    |> List.update_at(
      i,
      &update_block(&1, fn block ->
        update_main_body(block, fn inner -> omit_right(inner, nil, false) end)
      end)
    )
    |> omit_left(i, false)
    |> elem(0)
  end

  defp close_standalone(body, _i, false), do: body

  defp close_standalone(body, i, true) do
    body
    |> omit_right(i, false)
    |> List.update_at(i, &update_block(&1, fn block -> strip_close_indent(block) end))
  end

  # Handlebars.js strips the close's indent from the last node of the inverse's body, and a
  # chained inverse, {{else if}}, ends with its block: the indent stays.
  defp strip_close_indent(%{inverse: %{chained?: true}} = block), do: block

  defp strip_close_indent(%{inverse: %{body: _} = inverse} = block),
    do: %{block | inverse: update_body(inverse, &omit_left_last/1)}

  defp strip_close_indent(block),
    do: %{block | program: update_body(block.program, &omit_left_last/1)}

  defp omit_left_last(body), do: elem(omit_left(body, nil, false), 0)

  defp accept({:text, _value, _source} = text, _standalone?), do: {text, nil}
  defp accept({:output, call, _escaped} = output, _standalone?), do: {output, call.strip}
  defp accept({:decorator, call} = decorator, _standalone?), do: {decorator, call.strip}

  defp accept({:comment, _value, strip, _original, _loc} = comment, _standalone?),
    do: {comment, inline_strip(strip)}

  defp accept({:partial_call, call, _indent} = partial, _standalone?),
    do: {partial, inline_strip(call.strip)}

  defp accept(instruction, standalone?) do
    block = block_fields(instruction)
    {block, strip} = accept_block(block, standalone?)
    {put_block(instruction, block), strip}
  end

  defp inline_strip(strip),
    do: %{inline_standalone: true, open: flag(strip, :open), close: flag(strip, :close)}

  defp update_block(instruction, fun), do: put_block(instruction, fun.(block_fields(instruction)))

  defp block_fields({:partial_block_call, call, program, _inlines}),
    do: block_fields({:block_call, call, program, :noop})

  defp block_fields({_tag, call, program, inverse}),
    do: %{
      program: program,
      inverse: inverse,
      open_strip: call.open_strip,
      inverse_strip: call.inverse_strip,
      close_strip: call.close_strip
    }

  defp put_block({:partial_block_call, call, _program, inlines}, block),
    do: {:partial_block_call, call, block.program, inlines}

  defp put_block({tag, call, _program, _inverse}, block),
    do: {tag, call, block.program, block.inverse}

  defp accept_block(block, standalone?) do
    block = %{
      block
      | program: process_block(block.program, standalone?),
        inverse: process_block(block.inverse, standalone?)
    }

    main = main_body(block)
    first_inverse = first_inverse_body(block)

    strip = %{
      open: flag(block.open_strip, :open),
      close: flag(block.close_strip, :close),
      open_standalone: next_whitespace?(main, -1, nil) == true,
      close_standalone: prev_whitespace?(first_inverse || main, nil, nil) == true
    }

    block =
      if flag(block.open_strip, :close),
        do: update_main_body(block, &omit_right(&1, nil, true)),
        else: block

    block =
      cond do
        first_inverse -> strip_inverse(block, standalone?)
        flag(block.close_strip, :open) -> update_main_body(block, &omit_left_all/1)
        true -> block
      end

    {block, strip}
  end

  defp process_block(:noop, _standalone?), do: :noop
  defp process_block(block, standalone?), do: program(block, false, standalone?)

  defp strip_inverse(block, standalone?) do
    inverse_strip = block.inverse_strip

    block =
      if flag(inverse_strip, :open),
        do: update_main_body(block, &omit_left_all/1),
        else: block

    block =
      if flag(inverse_strip, :close),
        do: update_first_inverse_body(block, &omit_right(&1, nil, true)),
        else: block

    block =
      if flag(block.close_strip, :open),
        do: update_first_inverse_body(block, &omit_left_all/1),
        else: block

    if standalone? and prev_whitespace?(main_body(block), nil, nil) == true and
         next_whitespace?(first_inverse_body(block), -1, nil) == true do
      block
      |> update_main_body(&omit_left_last/1)
      |> update_first_inverse_body(&omit_right(&1, nil, false))
    else
      block
    end
  end

  defp omit_left_all(body), do: elem(omit_left(body, nil, true), 0)

  defp main_body(%{program: %{body: body}}), do: body
  defp main_body(%{inverse: %{body: body}}), do: body

  defp update_main_body(%{program: %{body: _} = program} = block, fun),
    do: %{block | program: update_body(program, fun)}

  defp update_main_body(%{inverse: %{body: _} = inverse} = block, fun),
    do: %{block | inverse: update_body(inverse, fun)}

  defp first_inverse_body(%{program: %{body: _}, inverse: %{body: _} = inverse}),
    do: first_inverse(inverse).body

  defp first_inverse_body(_block), do: nil

  defp first_inverse(%{chained?: true, body: [{_tag, _call, program, _inverse} | _]}),
    do: program

  defp first_inverse(%{body: _} = inverse), do: inverse

  defp update_first_inverse_body(%{inverse: %{chained?: true} = chain} = block, fun) do
    [first | rest] = chain.body
    first = update_block(first, &%{&1 | program: update_body(&1.program, fun)})
    %{block | inverse: %{chain | body: [first | rest]}}
  end

  defp update_first_inverse_body(%{inverse: %{body: _} = inverse} = block, fun),
    do: %{block | inverse: update_body(inverse, fun)}

  defp update_body(%{body: body} = program, fun), do: %{program | body: fun.(body)}

  defp flag(nil, _key), do: false
  defp flag(strip, key), do: Map.get(strip, key) == true

  defp prev_whitespace?(body, i, root?) do
    i = i || length(body)
    prev = if i >= 1, do: Enum.at(body, i - 1)
    sibling? = i >= 2

    case prev do
      nil ->
        root?

      {:text, _text, %{original: original}} ->
        trailing_newline?(original) or (root? == true and not sibling? and all_space?(original))

      _ ->
        false
    end
  end

  defp next_whitespace?(body, i, root?) do
    next = Enum.at(body, i + 1)
    sibling? = Enum.at(body, i + 2) != nil

    case next do
      nil ->
        root?

      {:text, _text, %{original: original}} ->
        leading_newline?(original) or (root? == true and not sibling? and all_space?(original))

      _ ->
        false
    end
  end

  defp omit_right(body, i, multiple?) do
    index = if i == nil, do: 0, else: i + 1

    case Enum.at(body, index) do
      {:text, current, source} when multiple? or not source.right_stripped ->
        value =
          if multiple?,
            do: trim_leading_space(current),
            else: trim_leading_line(current)

        List.replace_at(body, index, {:text, value, %{source | right_stripped: value != current}})

      _ ->
        body
    end
  end

  defp omit_left(body, i, multiple?) do
    index = if i == nil, do: length(body) - 1, else: i - 1

    case index >= 0 && Enum.at(body, index) do
      {:text, current, source} when multiple? or not source.left_stripped ->
        value =
          if multiple?,
            do: trim_trailing_space(current),
            else: trim_trailing_blanks(current)

        stripped? = value != current

        {List.replace_at(body, index, {:text, value, %{source | left_stripped: stripped?}}),
         stripped?}

      _ ->
        {body, false}
    end
  end

  def trailing_newline?(text) do
    text |> trailing_space() |> String.contains?("\n")
  end

  def leading_newline?(text) do
    text |> String.to_charlist() |> Enum.take_while(&(&1 in @js_spaces)) |> Enum.member?(?\n)
  end

  defp all_space?(text), do: text |> String.to_charlist() |> Enum.all?(&(&1 in @js_spaces))

  defp trailing_space(text) do
    text
    |> String.to_charlist()
    |> Enum.reverse()
    |> Enum.take_while(&(&1 in @js_spaces))
    |> Enum.reverse()
    |> List.to_string()
  end

  defp trim_trailing_space(text) do
    binary_part(text, 0, byte_size(text) - byte_size(trailing_space(text)))
  end

  defp trim_leading_space(text) do
    text |> String.to_charlist() |> Enum.drop_while(&(&1 in @js_spaces)) |> List.to_string()
  end

  defp trim_leading_line(text) do
    case trim_leading_blanks(text) do
      "\r\n" <> rest -> rest
      "\r" <> rest -> rest
      "\n" <> rest -> rest
      rest -> rest
    end
  end

  defp trim_leading_blanks(<<c, rest::binary>>) when c in [?\s, ?\t],
    do: trim_leading_blanks(rest)

  defp trim_leading_blanks(text), do: text

  defp trim_trailing_blanks(""), do: ""

  defp trim_trailing_blanks(text) do
    if :binary.last(text) in [?\s, ?\t],
      do: trim_trailing_blanks(binary_part(text, 0, byte_size(text) - 1)),
      else: text
  end
end
