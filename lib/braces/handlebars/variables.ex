defmodule Braces.Handlebars.Variables do
  @moduledoc false

  alias Braces.Handlebars.Renderer
  alias Braces.IR

  # How deep partials are followed, so a partial that calls itself ends.
  @max_partial_depth 16

  def find(%Braces.Template{language: :handlebars, template: ir}, opts), do: find(ir, opts)

  def find(%IR{language: :handlebars} = program, opts) do
    opts = Keyword.validate!(opts, helpers: nil, partials: nil)

    scope = %{
      context: [],
      depths: [],
      params: %{},
      helpers: opts[:helpers] |> Renderer.helpers() |> Map.keys() |> MapSet.new(),
      partials: Map.new(opts[:partials] || %{}, fn {name, partial} -> {name, to_ir(partial)} end),
      partial_depth: 0
    }

    program
    |> program(scope, [])
    |> leaves()
    |> Enum.map(&format/1)
  end

  defp to_ir(%Braces.Template{language: :handlebars, template: ir}), do: ir
  defp to_ir(%IR{language: :handlebars} = ir), do: ir
  defp to_ir(source) when is_binary(source), do: Braces.Handlebars.parse!(source)

  defp program(%{body: body}, scope, acc) do
    scope = %{scope | partials: Map.merge(scope.partials, inline_partials(body))}
    Enum.reduce(body, acc, &statement(&1, scope, &2))
  end

  defp inline_partials([{:inline_partials, inlines} | _rest]) do
    for {name, program, _loc} <- inlines,
        name = literal(name),
        into: %{},
        do: {name, program}
  end

  defp inline_partials(_body), do: %{}

  defp statement({:output, node, _escaped}, scope, acc), do: call(node, scope, acc)

  defp statement({:block_call, block, program, inverse}, scope, acc) do
    name = helper_name(block, scope)
    acc = arguments(block, scope, acc)

    case {name, block.params} do
      {"each", [list | _]} ->
        list_path = path(list, scope)
        item = list_path && list_path ++ ["[]"]
        inner = enter(scope, item, program, [item, :index])
        acc = if list_path, do: [list_path | acc], else: acc
        acc = body(program, inner, acc)
        body(inverse, scope, acc)

      {"with", [value | _]} ->
        value_path = path(value, scope)
        acc = body(program, enter(scope, value_path, program, [value_path]), acc)
        body(inverse, scope, acc)

      {nil, []} ->
        # A section: {{#items}}…{{/items}} renders its block in the value's context.
        section = path(block.path, scope)
        acc = if section, do: [section | acc], else: acc
        acc = body(program, enter(scope, section, program, [section]), acc)
        body(inverse, scope, acc)

      _helper ->
        acc
        |> then(&body(program, scope, &1))
        |> then(&body(inverse, scope, &1))
    end
  end

  defp statement({:partial_call, partial, _indent}, scope, acc) do
    acc = Enum.reduce(partial.params, acc, &value(&1, scope, &2))
    acc = hash(partial.hash, scope, acc)
    partial(partial, scope, acc)
  end

  defp statement({:partial_block_call, partial, program, _inlines}, scope, acc) do
    acc = Enum.reduce(partial.params, acc, &value(&1, scope, &2))
    acc = hash(partial.hash, scope, acc)
    acc = body(program, scope, acc)
    partial(partial, scope, acc)
  end

  defp statement(_node, _scope, acc), do: acc

  defp body(:noop, _scope, acc), do: acc
  defp body(program, scope, acc), do: program(program, scope, acc)

  # A known partial is followed in its context: its param, or the caller's context with the
  # hash's values in place of their keys.
  defp partial(%{name: :partial_block}, _scope, acc),
    do: acc

  defp partial(node, scope, acc) do
    with name when is_binary(name) <- partial_name(node.name),
         %{body: _} = partial <- Map.get(scope.partials, name),
         true <- scope.partial_depth < @max_partial_depth do
      context =
        case node.params do
          [param | _] -> path(param, scope)
          [] -> scope.context
        end

      params =
        for {key, value} <- node.hash || [],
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

  defp partial_name({:path, %{original: original}}), do: original
  defp partial_name({:literal, name}), do: name
  defp partial_name({:dynamic, _call}), do: nil

  defp enter(scope, nil, _program, _bound), do: %{scope | context: nil}

  defp enter(scope, context, program, bound) do
    params =
      case program do
        %{params: names} ->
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
    case helper_name(node, scope) do
      "lookup" -> lookup(node, scope, acc)
      nil -> value({:handlebars_path, node.path}, scope, acc)
      _helper -> arguments(node, scope, acc)
    end
  end

  defp lookup(%{params: [object, {:literal, key}]} = node, scope, acc)
       when is_binary(key) or is_number(key) do
    case path(object, scope) do
      nil -> arguments(node, scope, acc)
      object_path -> [object_path ++ [to_string(key)] | acc]
    end
  end

  defp lookup(node, scope, acc), do: arguments(node, scope, acc)

  defp arguments(node, scope, acc) do
    acc = Enum.reduce(node.params, acc, &value(&1, scope, &2))
    hash(node.hash, scope, acc)
  end

  defp hash(nil, _scope, acc), do: acc

  defp hash(pairs, scope, acc),
    do: Enum.reduce(pairs, acc, fn {_key, expression}, acc -> value(expression, scope, acc) end)

  defp value({:handlebars_call, sub}, scope, acc), do: call(sub, scope, acc)

  defp value({:handlebars_path, path}, scope, acc) do
    case path(path, scope) do
      nil -> acc
      [] -> acc
      found -> [found | acc]
    end
  end

  defp value(_literal, _scope, acc), do: acc

  # A helper the node calls, or nil for a value.
  defp helper_name(%{path: %{} = path} = node, scope) do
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

  defp helper_name(_node, _scope), do: nil

  # The path from the root, or nil when it's not in the data: @index, a block param for an
  # index, or a context that isn't known.
  defp path({:handlebars_path, path}, scope), do: path(path, scope)
  defp path(%{dynamic?: true}, _scope), do: nil

  defp path(%{data: true, parts: ["root" | rest]}, _scope), do: rest
  defp path(%{data: true}, _scope), do: nil

  defp path(%{parts: [head | rest], depth: 0} = path, scope)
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

  defp path(%{parts: _} = path, scope), do: context_path(path, scope)
  defp path(_literal, _scope), do: nil

  defp context_path(%{parts: parts, depth: depth}, scope) do
    case Enum.at([scope.context | scope.depths], depth) do
      nil -> nil
      context -> context ++ parts
    end
  end

  defp literal({:handlebars_path, %{original: original}}), do: original
  defp literal({:literal, value}), do: Renderer.js_string(value)
  defp literal(:undefined), do: "undefined"
  defp literal(_other), do: nil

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
