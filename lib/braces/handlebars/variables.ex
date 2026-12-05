defmodule Braces.Handlebars.Variables do
  @moduledoc false

  alias Braces.Handlebars.{AST, Renderer}

  # How deep partials are followed, so a partial that calls itself ends.
  @max_partial_depth 16

  def find(%Braces.Handlebars.Template{ast: ast}, opts), do: find(ast, opts)

  def find(%AST.Program{} = program, opts) do
    opts = Keyword.validate!(opts, helpers: nil, partials: nil)

    scope = %{
      context: [],
      depths: [],
      params: %{},
      helpers: opts[:helpers] |> Renderer.helpers() |> Map.keys() |> MapSet.new(),
      partials: Map.new(opts[:partials] || %{}, fn {name, partial} -> {name, ast(partial)} end),
      partial_depth: 0
    }

    program
    |> program(scope, [])
    |> leaves()
    |> Enum.map(&format/1)
  end

  defp ast(%Braces.Handlebars.Template{ast: ast}), do: ast
  defp ast(%AST.Program{} = ast), do: ast
  defp ast(source) when is_binary(source), do: Braces.Handlebars.parse!(source)

  defp program(%AST.Program{body: body}, scope, acc) do
    scope = %{scope | partials: Map.merge(scope.partials, inline_partials(body))}
    Enum.reduce(body, acc, &statement(&1, scope, &2))
  end

  defp inline_partials(body) do
    for %AST.DecoratorBlock{path: %{original: "inline"}, params: [name | _]} = block <- body,
        into: %{},
        do: {literal(name), block.program}
  end

  defp statement(%AST.MustacheStatement{} = node, scope, acc), do: call(node, scope, acc)

  defp statement(%AST.BlockStatement{} = block, scope, acc) do
    block = Renderer.literal_path(block)
    name = helper_name(block, scope)
    acc = arguments(block, scope, acc)

    case {name, block.params} do
      {"each", [list | _]} ->
        list_path = path(list, scope)
        item = list_path && list_path ++ ["[]"]
        inner = enter(scope, item, block.program, [item, :index])
        acc = if list_path, do: [list_path | acc], else: acc
        acc = body(block.program, inner, acc)
        body(block.inverse, scope, acc)

      {"with", [value | _]} ->
        value_path = path(value, scope)
        acc = body(block.program, enter(scope, value_path, block.program, [value_path]), acc)
        body(block.inverse, scope, acc)

      {nil, []} ->
        # A section: {{#items}}…{{/items}} renders its block in the value's context.
        section = path(block.path, scope)
        acc = if section, do: [section | acc], else: acc
        acc = body(block.program, enter(scope, section, block.program, [section]), acc)
        body(block.inverse, scope, acc)

      _helper ->
        acc
        |> then(&body(block.program, scope, &1))
        |> then(&body(block.inverse, scope, &1))
    end
  end

  defp statement(%AST.PartialStatement{} = partial, scope, acc) do
    acc = Enum.reduce(partial.params, acc, &value(&1, scope, &2))
    acc = hash(partial.hash, scope, acc)
    partial(partial, nil, scope, acc)
  end

  defp statement(%AST.PartialBlockStatement{} = partial, scope, acc) do
    acc = Enum.reduce(partial.params, acc, &value(&1, scope, &2))
    acc = hash(partial.hash, scope, acc)
    acc = body(partial.program, scope, acc)
    partial(partial, partial.program, scope, acc)
  end

  defp statement(_node, _scope, acc), do: acc

  defp body(nil, _scope, acc), do: acc
  defp body(program, scope, acc), do: program(program, scope, acc)

  # A known partial is followed in its context: its param, or the caller's context with the
  # hash's values in place of their keys.
  defp partial(%{name: %AST.PathExpression{original: "@partial-block"}}, _block, _scope, acc),
    do: acc

  defp partial(node, _block, scope, acc) do
    with name when is_binary(name) <- partial_name(node.name),
         %AST.Program{} = partial <- Map.get(scope.partials, name),
         true <- scope.partial_depth < @max_partial_depth do
      context =
        case node.params do
          [param | _] -> path(param, scope)
          [] -> scope.context
        end

      params =
        for %AST.HashPair{key: key, value: value} <- (node.hash && node.hash.pairs) || [],
            into: %{},
            do: {key, path(value, scope) || :skip}

      partial_scope = %{
        scope
        | context: context,
          depths: [],
          params: params,
          partial_depth: scope.partial_depth + 1
      }

      if context, do: program(partial, partial_scope, acc), else: acc
    else
      _unknown -> acc
    end
  end

  defp partial_name(%AST.PathExpression{original: original}), do: original
  defp partial_name(%AST.SubExpression{}), do: nil
  defp partial_name(literal), do: literal(literal)

  defp enter(scope, nil, _program, _bound), do: %{scope | context: nil}

  defp enter(scope, context, program, bound) do
    params =
      case program do
        %AST.Program{block_params: names} when is_list(names) ->
          names
          |> Enum.zip(bound)
          |> Enum.reduce(scope.params, fn
            {name, :index}, params -> Map.put(params, name, :skip)
            {name, path}, params -> Map.put(params, name, path || :skip)
          end)

        _program ->
          scope.params
      end

    %{scope | context: context, depths: [scope.context | scope.depths], params: params}
  end

  # {{name}}, {{helper args}} or (helper args).
  defp call(node, scope, acc) do
    node = Renderer.literal_path(node)

    case helper_name(node, scope) do
      "lookup" -> lookup(node, scope, acc)
      nil -> value(node.path, scope, acc)
      _helper -> arguments(node, scope, acc)
    end
  end

  defp lookup(%{params: [object, %struct{} = key]} = node, scope, acc)
       when struct in [AST.StringLiteral, AST.NumberLiteral] do
    case path(object, scope) do
      nil -> arguments(node, scope, acc)
      object_path -> [object_path ++ [literal(key)] | acc]
    end
  end

  defp lookup(node, scope, acc), do: arguments(node, scope, acc)

  defp arguments(node, scope, acc) do
    acc = Enum.reduce(node.params, acc, &value(&1, scope, &2))
    hash(node.hash, scope, acc)
  end

  defp hash(nil, _scope, acc), do: acc

  defp hash(%AST.Hash{pairs: pairs}, scope, acc),
    do: Enum.reduce(pairs, acc, &value(&1.value, scope, &2))

  defp value(%AST.SubExpression{} = sub, scope, acc), do: call(sub, scope, acc)

  defp value(%AST.PathExpression{} = path, scope, acc) do
    case path(path, scope) do
      nil -> acc
      [] -> acc
      found -> [found | acc]
    end
  end

  defp value(_literal, _scope, acc), do: acc

  # A helper the node calls, or nil for a value.
  defp helper_name(%{path: %AST.PathExpression{} = path} = node, scope) do
    name = Renderer.helper_name(path)
    call? = node.params != [] or node.hash != nil

    cond do
      name == nil -> nil
      Map.has_key?(scope.params, hd(path.parts)) and not call? -> nil
      Renderer.known_helper?(name) -> name
      MapSet.member?(scope.helpers, name) -> name
      call? -> name
      true -> nil
    end
  end

  # The path from the root, or nil when it's not in the data: @index, a block param for an
  # index, or a context that isn't known.
  defp path(%AST.PathExpression{head: %AST.SubExpression{}}, _scope), do: nil

  defp path(%AST.PathExpression{data: true, parts: ["root" | rest]}, _scope), do: rest
  defp path(%AST.PathExpression{data: true}, _scope), do: nil

  defp path(%AST.PathExpression{parts: [head | rest], depth: 0} = path, scope)
       when is_map_key(scope.params, head) do
    if Renderer.scoped?(path) do
      context_path(path, scope)
    else
      case Map.fetch!(scope.params, head) do
        :skip -> nil
        base -> base ++ rest
      end
    end
  end

  defp path(%AST.PathExpression{} = path, scope), do: context_path(path, scope)
  defp path(_literal, _scope), do: nil

  defp context_path(%AST.PathExpression{parts: parts, depth: depth}, scope) do
    case Enum.at([scope.context | scope.depths], depth) do
      nil -> nil
      context -> context ++ parts
    end
  end

  defp literal(%{original: original}) when is_binary(original), do: original
  defp literal(%{value: value}), do: to_string(value)

  # Only the deepest paths: `user.name` implies `user`.
  defp leaves(paths) do
    paths = paths |> Enum.reject(&(&1 == [])) |> Enum.uniq()

    paths
    |> Enum.reject(fn path ->
      Enum.any?(paths, &(&1 != path and List.starts_with?(&1, path)))
    end)
    |> Enum.sort()
  end

  defp format(segments) do
    segments
    |> Enum.reduce("", fn
      "[]", text -> text <> "[]"
      segment, "" -> segment(segment)
      segment, text -> text <> "." <> segment(segment)
    end)
  end

  defp segment(segment) do
    if segment =~ ~r/\A[^\s.\[\]]+\z/, do: segment, else: "[" <> segment <> "]"
  end
end
