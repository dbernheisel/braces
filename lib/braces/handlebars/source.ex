defmodule Braces.Handlebars.Source do
  @moduledoc false

  alias Braces.Handlebars.Renderer
  alias Braces.IR

  @literal_words ~w(true false null undefined this)

  def print(%IR{} = program), do: IO.iodata_to_binary(body(program.body, :eof))

  defp body(statements, ending) do
    statements = Enum.reject(statements, &empty_text?/1)

    {printed, _previous} =
      statements
      |> Enum.with_index()
      |> Enum.map_reduce(nil, fn {statement, index}, previous ->
        following = if Enum.at(statements, index + 1), do: :tag, else: ending
        {statement(statement, previous, following), statement}
      end)

    printed
  end

  defp empty_text?({:text, ""}), do: true
  defp empty_text?({:text, "", _source}), do: true
  defp empty_text?(_), do: false

  defp statement({:text, value, _source}, previous, following),
    do: statement({:text, value}, previous, following)

  defp statement({:comment, value, strip, original, _loc}, previous, following),
    do: statement({:comment, value, strip, original}, previous, following)

  defp statement({:text, value} = content, previous, following) do
    if String.starts_with?(value, "}") and previous != nil and
         not match?({:comment, _, _, _}, previous) and
         not match?({:comment, _, _, _, _}, previous) do
      unprintable(content, "text starting with } right after a tag")
    end

    {chunks, [last]} = value |> String.split("{{") |> Enum.split(-1)

    escaped =
      Enum.map(chunks, fn chunk ->
        if String.ends_with?(chunk, "\\"),
          do: unprintable(content, "a \\ right before a literal {{")

        [chunk, "\\{{"]
      end)

    [escaped, ending(content, last, following)]
  end

  defp statement({:comment, _value, _strip, original}, _previous, _following)
       when is_binary(original),
       do: original

  defp statement(
         {:comment, value, strip, nil} = comment,
         _previous,
         _following
       ) do
    short? =
      not String.contains?(value, "}}") and not String.starts_with?(value, "-") and
        not String.ends_with?(value, ["-", "~"])

    cond do
      short? ->
        [open(strip), "!", value, close(strip)]

      String.contains?(value, ["--}}", "--~}}"]) ->
        unprintable(comment, "a comment containing --}}")

      true ->
        [open(strip), "!--", value, "--", close(strip)]
    end
  end

  defp statement(
         {:output, %{strip: strip} = mustache, true},
         _previous,
         _following
       ),
       do: [open(strip), call(mustache), close(strip)]

  defp statement({:output, %{strip: strip} = mustache, false}, _previous, _following),
    do: [open(strip), "{", call(mustache), "}", close(strip)]

  defp statement({:decorator, %{strip: strip} = decorator}, _previous, _following),
    do: [open(strip), "*", call(decorator), close(strip)]

  defp statement({:partial_call, %{strip: strip} = partial, _indent}, _previous, _following),
    do: [open(strip), "> ", call(partial), close(strip)]

  defp statement({:partial_block_call, partial, program, _inlines}, _previous, _following) do
    [
      open(partial.open_strip),
      "#> ",
      call(partial),
      close(partial.open_strip),
      program(program),
      open(partial.close_strip),
      "/",
      expression(partial.original),
      close(partial.close_strip)
    ]
  end

  defp statement(
         {:block_call, %{raw?: true} = block, program, :noop},
         _previous,
         _following
       ) do
    text = Enum.map_join(program.body, &elem(&1, 1))

    depth =
      ~r/\{\{\{\{(\/?)/
      |> Regex.scan(text, capture: :all_but_first)
      |> Enum.reduce_while(0, fn
        [""], depth -> {:cont, depth + 1}
        ["/"], 0 -> {:halt, -1}
        ["/"], depth -> {:cont, depth - 1}
      end)

    if depth != 0,
      do: unprintable(block, "a raw block with an unbalanced {{{{")

    ["{{{{", call(block), "}}}}", text, "{{{{/", expression(block.original), "}}}}"]
  end

  defp statement({tag, block, program, inverse}, _previous, _following)
       when tag in [:block_call, :decorator_block] do
    sigil = if tag == :decorator_block, do: "#*", else: "#"

    {opening, program, inverse_strip, inverse} =
      case program do
        :noop -> {"^", inverse, nil, :noop}
        program -> {sigil, program, block.inverse_strip, inverse}
      end

    [
      open(block.open_strip),
      opening,
      call(block),
      block_params(program),
      close(block.open_strip),
      program(program),
      inverse(inverse_strip, inverse),
      open(block.close_strip),
      "/",
      expression(block.original),
      close(block.close_strip)
    ]
  end

  defp inverse(_strip, :noop), do: []

  defp inverse(_strip, %{chained?: true, body: [{:block_call, chained, program, inverse}]}) do
    [
      open(chained.open_strip),
      "else ",
      call(chained),
      block_params(program),
      close(chained.open_strip),
      program(program),
      inverse(chained.inverse_strip, inverse)
    ]
  end

  defp inverse(strip, program), do: [open(strip), "else", close(strip), program(program)]

  defp program(:noop), do: []
  defp program(%{body: statements}), do: body(statements, :tag)

  defp block_params(%{params: [_ | _] = params}),
    do: [" as |", Enum.join(params, " "), "|"]

  defp block_params(_program), do: []

  defp ending(content, text, :tag) do
    if String.ends_with?(text, "{"),
      do: unprintable(content, "a { right before a tag")

    if String.ends_with?(text, "\\"), do: [text, "\\"], else: text
  end

  defp ending(_content, text, :eof), do: text

  defp open(strip), do: if(strip[:open], do: "{{~", else: "{{")
  defp close(strip), do: if(strip[:close], do: "~}}", else: "}}")

  defp call(%{original: original} = call), do: [expression(original), arguments(call)]

  defp arguments(call) do
    params = Enum.map(call.params, &[" ", expression(&1)])
    [params, hash(call.hash)]
  end

  defp hash(nil), do: []

  defp hash(%{pairs: pairs}),
    do: Enum.map(pairs, fn {key, value, _loc} -> [" ", key, "=", expression(value)] end)

  defp hash(pairs), do: Enum.map(pairs, fn {key, value} -> [" ", key, "=", expression(value)] end)

  defp expression({:at, _loc, expression}), do: expression(expression)
  defp expression({:handlebars_call, call}), do: ["(", call(call), ")"]
  defp expression({:handlebars_path, path}), do: path(path)

  defp expression({:hash_literal, pairs}),
    do: pairs |> hash() |> IO.iodata_to_binary() |> String.trim_leading()

  defp expression({:literal, value}) when is_binary(value), do: string(value)
  defp expression({:literal, :infinity}), do: ["1", String.duplicate("0", 400)]
  defp expression({:literal, :negative_infinity}), do: ["-1", String.duplicate("0", 400)]
  defp expression({:literal, value}) when is_number(value), do: Renderer.js_string(value)
  defp expression({:literal, nil}), do: "null"
  defp expression({:literal, boolean}) when is_boolean(boolean), do: to_string(boolean)
  defp expression(:undefined), do: "undefined"

  defp path(path) do
    prefix = [if(path.data, do: "@", else: ""), String.duplicate("../", path.depth)]

    segments =
      case path do
        %{dynamic?: true, head: head, tail: tail} ->
          [expression(head) | Enum.map(tail, &segment/1)]

        %{this: true, parts: parts} ->
          ["this" | Enum.map(parts, &segment/1)]

        %{parts: []} ->
          ["this"]

        %{parts: parts} ->
          Enum.map(parts, &segment/1)
      end

    [prefix, Enum.intersperse(segments, ".")]
  end

  defp segment(segment) do
    plain? =
      segment =~ ~r/\A[^\s!"#%&'()*+,.\/;<=>@\[\\\]^`{|}~]+\z/u and
        segment not in @literal_words and not (segment =~ ~r/\A-?[0-9]+\z/)

    if plain?,
      do: segment,
      else: ["[", String.replace(segment, ~r/[\\\]]/, "\\\\\\0"), "]"]
  end

  defp string(value) do
    cond do
      not String.contains?(value, "\"") -> [?", value, ?"]
      not String.contains?(value, "'") -> [?', value, ?']
      true -> [?", String.replace(value, "\"", "\\\""), ?"]
    end
  end

  defp unprintable(node, what) do
    raise ArgumentError,
          "can't write #{what} as Handlebars source (#{inspect(node, limit: 5)})"
  end
end
