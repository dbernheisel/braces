defmodule Braces.IR.Variables do
  @moduledoc false
  # What a template's Braces.IR reads from its data, and where it writes a value without
  # escaping, for Braces.variables/2 and Braces.unescaped_outputs/2.
  #
  # Paths are followed from the data's root: through the contexts loops, withs and sections
  # change to, and through the variables loops and withs name and `assign` sets to a path. A
  # variable set to anything else, a macro's parameters, and paths with keys computed from the
  # data end where they can't be known.

  alias Braces.IR

  @doc "The data's paths `ir` reads, as segments, `[]` for each element of a list."
  def paths(%IR{} = ir) do
    {acc, _state} = statements(ir.body, state(ir), [])
    acc
  end

  @doc """
  Where `ir` writes a value read from the data, or from a variable that isn't captured text,
  without escaping: `{name, loc}`, in the template's order.
  """
  def unescaped(%IR{} = ir) do
    {acc, _state} = statements(ir.body, %{state(ir) | unescaped: true}, [])
    Enum.reverse(acc)
  end

  defp state(ir),
    do: %{
      contexts: [[]],
      env: %{},
      captured: MapSet.new(),
      marked_safe: MapSet.new(),
      liquid?: ir.language == :liquid,
      unescaped: false,
      loc: nil
    }

  ## Statements

  defp statements(body, state, acc) when is_list(body),
    do:
      Enum.reduce(body, {acc, state}, fn statement, {acc, state} ->
        statement(statement, state, acc)
      end)

  defp statements(nil, state, acc), do: {acc, state}

  defp statement({:at, loc, statement}, state, acc) do
    {acc, inner} = statement(statement, %{state | loc: loc}, acc)
    {acc, %{inner | loc: state.loc}}
  end

  defp statement({:output, expression, escape?}, state, acc) do
    cond do
      not state.unescaped ->
        {expression(expression, state, acc), state}

      match?(
        {:call, name, [_], []}
        when name in ["force_escape", "liquid_escape", "liquid_escape_once"],
        expression
      ) ->
        {acc, state}

      escape? == true and not marked_safe?(expression, state) ->
        {acc, state}

      true ->
        case written(expression, state) do
          nil -> {acc, state}
          name -> {[{name, state.loc} | acc], state}
        end
    end
  end

  defp statement({:autoescape, value, body}, state, acc) do
    acc = expression(value, state, acc)
    {body(body, state, acc), state}
  end

  defp statement({:macro_module, body, _bindings, _context}, state, acc),
    do: {body(body, state, acc), state}

  defp statement({:liquid_ifchanged, body}, state, acc), do: statements(body, state, acc)

  defp statement({:liquid_render_loop, collection, bind, bindings, body}, state, acc),
    do: statement({:let, bindings, [{:for, collection, bind, body, nil, false}]}, state, acc)

  defp statement({:liquid_render_for, name, collection, _alias, bindings}, state, acc),
    do: {expressions([name, collection | Enum.map(bindings, &elem(&1, 1))], state, acc), state}

  defp statement({:if, branches, else_body}, state, acc) do
    acc =
      Enum.reduce(branches, acc, fn {condition, body}, acc ->
        acc = expression(condition, state, acc)
        body(body, state, acc)
      end)

    {body(else_body, state, acc), state}
  end

  defp statement({:for, list, bind, body, else_body, context?}, state, acc) do
    {acc, item} = enter(list, state, acc)
    {acc, _inner} = statements(body, bound(state, bind, item, context?), acc)
    {body(else_body, state, acc), state}
  end

  defp statement({:tablerow, list, bind, cols, body}, state, acc) do
    {acc, item} = enter(list, state, acc)
    acc = expression(cols, state, acc)
    {acc, _inner} = statements(body, bound(state, bind, item, false), acc)
    {acc, state}
  end

  defp statement({:with, value, bind, body, else_body, context?}, state, acc) do
    path = path(value, state)
    acc = expression(value, state, acc)
    {acc, _inner} = statements(body, bound(state, bind, path, context?), acc)
    {body(else_body, state, acc), state}
  end

  defp statement({:section, value, inverted?, body}, state, acc) do
    path = path(value, state)
    acc = expression(value, state, acc)
    inner = if inverted?, do: state, else: %{state | contexts: [path | state.contexts]}
    {acc, _inner} = statements(body, inner, acc)
    {acc, state}
  end

  defp statement({:assign, name, value}, state, acc) do
    acc = expression(value, state, acc)
    {acc, bind_expression(state, name, value)}
  end

  defp statement({:capture, name, body}, state, acc) do
    {acc, inner} = statements(body, state, acc)
    {acc, %{set(inner, name, nil) | captured: MapSet.put(inner.captured, name)}}
  end

  defp statement({:let, bindings, body}, state, acc) do
    {acc, inner} =
      Enum.reduce(bindings, {acc, state}, fn {name, value}, {acc, inner} ->
        {expression(value, state, acc), bind_expression(inner, name, value)}
      end)

    {acc, _inner} = statements(body, inner, acc)
    {acc, state}
  end

  defp statement({:macro, _name, params, body}, state, acc) do
    acc =
      Enum.reduce(params, acc, fn {_param, default}, acc -> expression(default, state, acc) end)

    inner = Enum.reduce(params, state, fn {param, _default}, inner -> set(inner, param, nil) end)
    {acc, _inner} = statements(body, inner, acc)
    {acc, state}
  end

  defp statement({:partial, {:path, _, _} = name, _indent}, %{unescaped: false} = state, acc),
    do: {expression(name, state, acc), state}

  defp statement({:mustache_block, _name, children, _source}, state, acc),
    do: {body(children, state, acc), state}

  defp statement({:mustache_parent, name, overrides, _indent}, state, acc) do
    acc = if state.unescaped, do: acc, else: expression(name, state, acc)

    acc =
      Enum.reduce(overrides, acc, fn {_name, {children, _source}}, acc ->
        body(children, state, acc)
      end)

    {acc, state}
  end

  defp statement({:block, _name, body}, state, acc), do: {body(body, state, acc), state}

  defp statement({:extends, name, body, _rest}, state, acc),
    do: statements(body, state, expression(name, state, acc))

  defp statement({:twig_embed, include, children}, state, acc) do
    {acc, _state} = statement(include, state, acc)
    {body(children, state, acc), state}
  end

  defp statement({:hubl_module, _name, _path, fields}, state, acc),
    do: expressions(Enum.map(fields, &elem(&1, 1)), state, acc)

  defp statement({:include, name, bindings, scope, :ignore_missing}, state, acc),
    do: statement({:include, name, bindings, scope}, state, acc)

  defp statement({:include, name, bindings, _scope}, state, acc) do
    acc = expression(name, state, acc)

    {Enum.reduce(bindings, acc, fn {_name, value}, acc -> expression(value, state, acc) end),
     state}
  end

  defp statement({:django_cycle, _key, values, _name, _silent, _escape}, state, acc),
    do: {expressions(values, state, acc), state}

  defp statement({:cycle, group, values, _escape}, state, acc),
    do: {Enum.reduce([group | values], acc, &expression(&1, state, &2)), state}

  defp statement(_statement, state, acc), do: {acc, state}

  defp body(body, state, acc) do
    {acc, _state} = statements(body, state, acc)
    acc
  end

  # A loop's list, and the path of each of its elements, or nil.
  defp enter(list, state, acc) do
    path = path(list, state)
    {expression(list, state, acc), path && path ++ ["[]"]}
  end

  defp bound(state, nil, path, context?), do: context(state, path, context?)

  defp bound(state, {:item, name}, path, context?),
    do: state |> set(name, path) |> context(path, context?)

  defp bound(state, {:pair, key, value}, path, context?),
    do: state |> set(key, nil) |> set(value, path) |> context(path, context?)

  defp context(state, path, true), do: %{state | contexts: [path | state.contexts]}
  defp context(state, _path, false), do: state

  defp set(state, name, path),
    do: %{
      state
      | env: Map.put(state.env, name, path),
        captured: MapSet.delete(state.captured, name),
        marked_safe: MapSet.delete(state.marked_safe, name)
    }

  defp bind_expression(state, name, value) do
    bound = set(state, name, path(value, state))

    if marked_safe?(value, state),
      do: %{bound | marked_safe: MapSet.put(bound.marked_safe, name)},
      else: bound
  end

  defp marked_safe?({:call, "safe", [_], []}, _state), do: true

  defp marked_safe?({:path, {:local, name}, []}, state),
    do: MapSet.member?(state.marked_safe, name)

  defp marked_safe?(_value, _state), do: false

  ## Expressions

  defp expression({:path, _base, segments} = path, state, acc) do
    acc = segments |> Enum.reject(&is_binary/1) |> Enum.reduce(acc, &expression(&1, state, &2))

    case path(path, state) do
      nil -> acc
      [] -> acc
      segments -> [segments | acc]
    end
  end

  defp expression({kind, list, bind, inner}, state, acc) when kind in [:select, :collect] do
    {acc, item} = enter(list, state, acc)
    expression(inner, bound(state, bind, item, false), acc)
  end

  defp expression({kind, _value}, _state, acc) when kind in [:literal, :data], do: acc
  defp expression({:loop, _field, _up}, _state, acc), do: acc

  defp expression({:macro_call, _name, args, kwargs, caller}, state, acc) do
    acc = expressions(args ++ Enum.map(kwargs, &elem(&1, 1)), state, acc)

    case caller do
      {params, body} ->
        inner =
          Enum.reduce(params, state, fn {param, _default}, inner -> set(inner, param, nil) end)

        body(body, inner, acc)

      nil ->
        acc
    end
  end

  defp expression({:django_library_call, _name, _target, args}, state, acc),
    do: expressions(args, state, acc)

  defp expression({:call, _name, args, kwargs}, state, acc),
    do: expressions(args ++ Enum.map(kwargs, &elem(&1, 1)), state, acc)

  defp expression({:map, pairs}, state, acc),
    do: expressions(Enum.flat_map(pairs, &Tuple.to_list/1), state, acc)

  defp expression(tuple, state, acc) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> expressions(state, acc)

  defp expression(list, state, acc) when is_list(list), do: expressions(list, state, acc)
  defp expression(_other, _state, acc), do: acc

  defp expressions(list, state, acc), do: Enum.reduce(list, acc, &expression(&1, state, &2))

  # The data's path an expression reads, or nil when it isn't one, or can't be known.
  defp path({:path, base, segments}, state) do
    with base when is_list(base) <- base(base, state),
         do: base ++ segments(segments, state)
  end

  defp path({:call, "safe", [input], []}, state), do: path(input, state)
  defp path(_expression, _state), do: nil

  defp base(:root, _state), do: []
  defp base(:this, state), do: hd(state.contexts)
  defp base(:search, state), do: hd(state.contexts)
  defp base({:up, n}, state), do: Enum.at(state.contexts, n, [])
  defp base({:local, name}, state), do: Map.get(state.env, name)

  # Segments up to the first one computed from the data. Liquid's .first and .last are an
  # element of the list, and .size its length.
  defp segments(segments, state) do
    segments
    |> Enum.take_while(&(is_binary(&1) or match?({:literal, _}, &1)))
    |> Enum.map(fn
      {:literal, value} -> to_string(value)
      segment -> segment
    end)
    |> then(fn segments -> if state.liquid?, do: liquid(segments), else: segments end)
  end

  defp liquid(segments) do
    segments
    |> Enum.map(&if(&1 in ["first", "last"], do: "[]", else: &1))
    |> then(&if(List.last(&1) == "size", do: Enum.drop(&1, -1), else: &1))
  end

  # The name of what an unescaped output writes, when it reads the data or a variable that
  # isn't captured text: the first path it reads, or nil.
  defp written({kind, _name, _args, _kwargs, _caller}, _state) when kind == :macro_call, do: nil
  defp written({:caller, _args}, _state), do: nil

  defp written(expression, state) do
    unknown =
      expression
      |> locals()
      |> Enum.reject(&(MapSet.member?(state.captured, &1) or Map.get(state.env, &1)))

    case {expression(expression, state, []), unknown} do
      {[], []} -> nil
      {[], [local | _rest]} -> local
      {paths, _unknown} -> paths |> List.last() |> format()
    end
  end

  defp locals({:path, {:local, name}, _segments}), do: [name]
  defp locals({:macro_call, _name, _args, _kwargs, _caller}), do: []
  defp locals({:caller, _args}), do: []
  defp locals(tuple) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> locals()
  defp locals(list) when is_list(list), do: Enum.flat_map(list, &locals/1)
  defp locals(_other), do: []

  @doc "A path as Braces.Handlebars.variables/2 writes it: `items[].name`."
  def format(segments) do
    Enum.reduce(segments, "", fn
      "[]", text -> text <> "[]"
      segment, "" -> segment(segment)
      segment, text -> text <> "." <> segment(segment)
    end)
  end

  defp segment(segment) do
    if segment =~ ~r/\A[^\s.\[\]]+\z/, do: segment, else: "[" <> segment <> "]"
  end
end
