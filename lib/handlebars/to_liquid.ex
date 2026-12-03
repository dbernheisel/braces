defmodule Handlebars.ToLiquid do
  @moduledoc false

  alias Handlebars.{AST, ConversionError}

  @helpers ~w(if unless each with)
  @builtin_helpers @helpers ++ ~w(lookup log helperMissing blockHelperMissing)
  @escape ~s( | escape | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;")
  @keywords ~w(empty blank nil null true false and or contains forloop tablerowloop)
  @loop_variables %{"index" => "index0", "key" => "index0", "first" => "first", "last" => "last"}

  def convert(%AST.Program{body: body}) do
    root = %{context: nil, loop: nil, params: %{}, level: true}
    {items, _state} = statements(body, %{frames: [root], count: 0})
    {:ok, IO.iodata_to_binary(Enum.map(items, &render/1))}
  catch
    {:unsupported, description, node} ->
      {:error, ConversionError.exception(description: description, loc: node && node.loc)}
  end

  defp statements(statements, state), do: flat_map_reduce(statements, state, &statement/2)

  defp statement(%AST.ContentStatement{value: value}, state), do: {[{:text, value}], state}
  defp statement(%AST.CommentStatement{}, state), do: {[], state}

  defp statement(
         %AST.MustacheStatement{path: %AST.PathExpression{original: helper}} = mustache,
         _state
       )
       when helper in @builtin_helpers,
       do: unsupported("{{#{helper}}} calls Handlebars' #{helper} helper", mustache)

  defp statement(%AST.MustacheStatement{params: [], hash: nil} = mustache, state) do
    escape = if mustache.escaped, do: @escape, else: ""
    output = ["{{ ", value(mustache.path, state), ~s( | join: ","), escape, " }}"]
    {[{:liquid, output, false}], state}
  end

  defp statement(%AST.MustacheStatement{} = mustache, _state),
    do: unsupported("Helpers with arguments aren't supported", mustache)

  defp statement(%AST.BlockStatement{inverse: nil, inverse_strip: %{}} = block, _state),
    do: unsupported("Raw blocks aren't supported", block)

  defp statement(%AST.BlockStatement{program: nil} = block, _state),
    do: unsupported("Inverted sections, {{^…}}, aren't supported", block)

  defp statement(%AST.BlockStatement{path: %AST.PathExpression{original: helper}} = block, state)
       when helper in @helpers do
    case block do
      %{params: [%AST.PathExpression{} = param], hash: nil} -> helper(helper, param, block, state)
      _block -> unsupported("{{##{helper}}} takes one value and no options", block)
    end
  end

  defp statement(
         %AST.BlockStatement{path: %AST.PathExpression{original: helper}} = block,
         _state
       ),
       do: unsupported("The #{helper} block helper isn't supported", block)

  defp statement(%struct{} = node, _state)
       when struct in [AST.PartialStatement, AST.PartialBlockStatement],
       do: unsupported("Partials aren't supported", node)

  defp statement(node, _state), do: unsupported("Decorators aren't supported", node)

  defp helper(helper, param, block, state) when helper in ["if", "unless"] do
    subject = value(param, state)
    {assign, condition, state} = falsy(subject, true, state)
    {program, state} = statements(block.program.body, state)
    {inverse, state} = inverse(block.inverse, state)

    tag =
      case helper do
        "if" -> block_tag(["{% unless ", condition, " %}"], [program, inverse], "{% endunless %}")
        "unless" -> block_tag(["{% if ", condition, " %}"], [program, inverse], "{% endif %}")
      end

    {[assign, tag], state}
  end

  defp helper("with", param, block, state) do
    subject = value(param, state)
    {assign, condition, state} = falsy(subject, false, state)
    level = not match?(%AST.PathExpression{data: false, depth: 0, parts: []}, param)
    frame = %{context: subject, loop: nil, params: params(block.program, [subject]), level: level}
    {program, state} = in_frame(frame, block.program.body, state)
    {inverse, state} = inverse(block.inverse, state)
    open = ["{% unless ", condition, " %}"]
    {[assign, block_tag(open, [program, inverse], "{% endunless %}")], state}
  end

  defp helper("each", param, block, state) do
    subject = value(param, state)
    count = state.count + 1
    item = "__each_#{count}"
    params = params(block.program, [item, {:index, count}])
    frame = %{context: item, loop: count, params: params, level: true}
    {program, state} = in_frame(frame, block.program.body, %{state | count: count})
    {inverse, state} = inverse(block.inverse, state)
    open = ["{% for ", item, " in ", subject, " %}"]
    {[block_tag(open, [program, inverse], "{% endfor %}")], state}
  end

  defp params(%AST.Program{block_params: nil}, _values), do: %{}

  defp params(%AST.Program{block_params: names} = program, values) do
    if length(names) > length(values),
      do: unsupported("Too many block parameters", program)

    names |> Enum.zip(values) |> Map.new()
  end

  defp in_frame(frame, body, state) do
    {items, state} = statements(body, %{state | frames: [frame | state.frames]})
    {items, %{state | frames: tl(state.frames)}}
  end

  defp inverse(nil, state), do: {nil, state}
  defp inverse(%AST.Program{body: body}, state), do: statements(body, state)

  defp falsy(subject, zero_falsy, state) do
    count = state.count + 1
    joined = "__joined_#{count}"
    assign = {:liquid, ["{% assign ", joined, " = ", subject, ~s( | join: "" %})], true}
    zero = if zero_falsy, do: [subject, " == 0 or "], else: []

    condition = [
      [subject, " == nil or ", subject, " == false or "],
      zero,
      [joined, ~s( == "" and ), subject, " == empty"]
    ]

    {assign, condition, %{state | count: count}}
  end

  defp block_tag(open, bodies, close) do
    bodies = Enum.map(bodies, &keep_whitespace/1)

    liquid =
      case bodies do
        [program, nil] ->
          [open, render_all(program), close]

        [program, inverse] ->
          [open, render_all(program), "{% else %}", render_all(inverse), close]
      end

    {:liquid, liquid, Enum.all?(bodies, &blank?/1)}
  end

  defp keep_whitespace(nil), do: nil

  defp keep_whitespace(items) do
    if blank?(items), do: Enum.map(items, &whitespace_output/1), else: items
  end

  defp whitespace_output(item) do
    case item do
      {:text, ""} -> {:text, ""}
      {:text, text} -> {:liquid, ["{{ \"", text, "\" }}"], false}
      item -> item
    end
  end

  defp blank?(nil), do: true

  defp blank?(items) do
    Enum.all?(items, fn
      {:text, text} -> text =~ ~r/\A[ \t\n\r\f\v]*\z/
      {:liquid, _liquid, blank} -> blank
    end)
  end

  defp render_all(items), do: Enum.map(items, &render/1)

  defp render({:liquid, liquid, _blank}), do: liquid

  defp render({:text, text}) do
    ~r/\{[{%]/
    |> Regex.split(text, include_captures: true)
    |> Enum.map(fn
      "{{" ->
        ~s({{ "{{" }})

      "{%" ->
        ~s({{ "{%" }})

      chunk ->
        if String.ends_with?(chunk, "{"),
          do: [String.slice(chunk, 0..-2//1), ~s({{ "{" }})],
          else: chunk
    end)
  end

  defp value(%AST.PathExpression{head: %AST.SubExpression{}} = path, _state),
    do: unsupported("Subexpressions aren't supported", path)

  defp value(%AST.PathExpression{data: true, parts: ["root" | parts]} = path, _state),
    do: lookup(nil, parts, path)

  defp value(%AST.PathExpression{data: true, depth: depth, parts: [name]} = path, state)
       when is_map_key(@loop_variables, name) do
    loops = for %{loop: loop} <- state.frames, loop, do: loop

    case Enum.at(loops, depth) do
      nil -> unsupported("@#{name} is only set inside {{#each}}", path)
      loop -> [forloop(loops, loop), ".", @loop_variables[name]]
    end
  end

  defp value(%AST.PathExpression{data: true} = path, _state),
    do: unsupported("@#{Enum.join(path.parts, ".")} isn't supported", path)

  defp value(%AST.PathExpression{depth: 0, this: false, parts: [first | rest]} = path, state)
       when is_binary(first) do
    case Enum.find(state.frames, &is_map_key(&1.params, first)) do
      nil ->
        context_lookup(path, state)

      frame ->
        case frame.params[first] do
          {:index, loop} ->
            loops = for %{loop: loop} <- state.frames, loop, do: loop
            lookup([forloop(loops, loop), ".index0"], rest, path)

          subject ->
            lookup(subject, rest, path)
        end
    end
  end

  defp value(%AST.PathExpression{} = path, state), do: context_lookup(path, state)

  defp value(node, _state), do: unsupported("Only paths are supported as values", node)

  defp context_lookup(path, state) do
    case state.frames |> Enum.filter(& &1.level) |> Enum.at(path.depth) do
      nil -> "nil"
      frame -> lookup(frame.context, path.parts, path)
    end
  end

  defp forloop(loops, loop),
    do: ["forloop" | List.duplicate(".parentloop", Enum.find_index(loops, &(&1 == loop)))]

  defp lookup(nil, [], path),
    do: unsupported("The whole context, {{this}}, isn't supported", path)

  defp lookup(nil, [first | rest], path),
    do: [root(first, path) | Enum.map(rest, &segment(&1, path))]

  defp lookup(subject, parts, path), do: [subject | Enum.map(parts, &segment(&1, path))]

  defp root(name, path) do
    cond do
      name =~ ~r/\A__(each|joined)_[0-9]+\z/ ->
        unsupported(
          "Names like __each_1 and __joined_1 are reserved for the Liquid's own variables",
          path
        )

      identifier?(name) ->
        name

      true ->
        ["[", string(name, path), "]"]
    end
  end

  defp segment("length", _path), do: ".size"

  defp segment(segment, path) do
    cond do
      segment =~ ~r/\A[0-9]+\z/ -> ["[", segment, "]"]
      identifier?(segment) -> [".", segment]
      true -> ["[", string(segment, path), "]"]
    end
  end

  defp identifier?(name),
    do: name =~ ~r/\A[A-Za-z_](?:[A-Za-z0-9_-]*[A-Za-z0-9_])?\??\z/ and name not in @keywords

  defp string(text, path) do
    cond do
      not String.contains?(text, "\"") -> [?", text, ?"]
      not String.contains?(text, "'") -> [?', text, ?']
      true -> unsupported("A name with both kinds of quotes isn't supported", path)
    end
  end

  defp flat_map_reduce(list, state, fun) do
    {items, state} = Enum.map_reduce(list, state, fun)
    {Enum.concat(items), state}
  end

  defp unsupported(description, node), do: throw({:unsupported, description, node})
end
