defmodule Braces.IR.Inline do
  @moduledoc false
  # Writes a template's variables where they're read, for a language without variables:
  # `{% assign x = a | upcase %}{{ x }}` is `{{ a | upcase }}`, and a captured block is written
  # where it's written out.
  #
  # A variable read inside blocks entered after its assignment reads its value from there:
  # its paths reach out past the contexts and loops in between. A variable whose value depends
  # on which way an if went, or on a loop's earlier turns, can't be written in place, and is a
  # Braces.ConversionError where it's read.

  alias Braces.IR

  def inline(%IR{} = ir) do
    {body, _state} = statements(ir.body, %{vars: %{}, contexts: 0, loops: 0})
    %{ir | body: body}
  end

  defp statements(body, state) do
    {statements, state} = Enum.map_reduce(body, state, &statement/2)
    {Enum.concat(statements), state}
  end

  defp statement({:at, loc, statement}, state) do
    {statements, state} = statement(statement, state)
    {Enum.map(statements, &{:at, loc, &1}), state}
  catch
    {:unsupported, description} -> throw({:unsupported, description, loc})
  end

  defp statement({:assign, name, value}, state),
    do: {[], put_var(state, name, {:value, expression(value, state), here(state)})}

  # A with's names, written where they're read in its body, and what they were after it.
  defp statement({:let, bindings, body}, state) do
    inner =
      Enum.reduce(bindings, state, fn {name, value}, inner ->
        put_var(inner, name, {:value, expression(value, state), here(state)})
      end)

    {body, inner} = statements(body, inner)
    {body, %{inner | vars: state.vars}}
  end

  defp statement({:capture, name, body}, state) do
    {body, state} = statements(body, state)
    {[], put_var(state, name, {:capture, body, here(state)})}
  end

  # Captured text is written as it was captured, escaped then.
  defp statement({:output, {:path, {:local, name}, []}, escape} = output, state) do
    case state.vars do
      %{^name => {:capture, body, at}} ->
        cond do
          escape -> unsupported("#{name} is captured text, escaped again where it's written")
          at != here(state) -> unsupported("#{name} is captured text, written inside a block")
          true -> {body, state}
        end

      _vars ->
        {[put_elem(output, 1, expression(elem(output, 1), state))], state}
    end
  end

  defp statement({:output, value, escape}, state),
    do: {[{:output, expression(value, state), escape}], state}

  defp statement({:if, branches, else_body} = original, state) do
    branches =
      Enum.map(branches, fn {condition, body} ->
        {expression(condition, state), block(body, state)}
      end)

    else_body = else_body && block(else_body, state)
    {[{:if, branches, else_body}], after_block(original, state)}
  end

  defp statement({:for, list, bind, body, else_body, context?} = original, state) do
    list = expression(list, state)

    # A variable set in the loop has its last turn's value when it's read before it's set.
    inner = state |> unknown(assigned(body)) |> enter(context?, true) |> shadow(bind)
    body = block(body, inner)
    else_body = else_body && block(else_body, state)
    {[{:for, list, bind, body, else_body, context?}], after_block(original, state)}
  end

  defp statement({:with, value, bind, body, else_body, context?} = original, state) do
    value = expression(value, state)
    body = block(body, state |> enter(context?, false) |> shadow(bind && {:item, bind}))
    else_body = else_body && block(else_body, state)

    {[{:with, value, bind, body, else_body, context?}], after_block(original, state)}
  end

  defp statement({:section, value, inverted, body} = original, state) do
    value = expression(value, state)
    inner = if inverted, do: state, else: state |> unknown(assigned(body)) |> enter(true, true)
    body = block(body, inner)
    {[{:section, value, inverted, body}], after_block(original, state)}
  end

  # A block's variables are the template's: a layout's blocks are written in its order.
  defp statement({:block, name, body}, state) do
    {body, state} = statements(body, state)
    {[{:block, name, body}], state}
  end

  defp statement({:extends, name, body, rest}, state) do
    {body, state} = statements(body, state)
    {[{:extends, name, body, rest}], state}
  end

  defp statement({:include, name, bindings, scope, :ignore_missing}, state) do
    bindings = Enum.map(bindings, fn {key, value} -> {key, expression(value, state)} end)
    {[{:include, name, bindings, scope, :ignore_missing}], state}
  end

  defp statement({:include, name, bindings, scope}, state) do
    bindings = Enum.map(bindings, fn {key, value} -> {key, expression(value, state)} end)
    {[{:include, name, bindings, scope}], state}
  end

  defp statement(statement, state), do: {[statement], state}

  defp block(body, state), do: body |> statements(state) |> elem(0)

  # After a block, what it set has the value of whichever way the block went.
  defp after_block(block, state), do: unknown(state, assigned(block))

  defp put_var(state, name, value), do: %{state | vars: Map.put(state.vars, name, value)}

  defp unknown(state, names),
    do: Enum.reduce(names, state, &put_var(&2, &1, :unknown))

  defp shadow(state, nil), do: state
  defp shadow(state, {:item, name}), do: %{state | vars: Map.delete(state.vars, name)}

  defp shadow(state, {:pair, key, name}),
    do: %{state | vars: Map.drop(state.vars, [key, name])}

  defp enter(state, context?, loop?) do
    %{
      state
      | contexts: if(context?, do: state.contexts + 1, else: state.contexts),
        loops: if(loop?, do: state.loops + 1, else: state.loops)
    }
  end

  defp here(state), do: {state.contexts, state.loops}

  # The names a body sets, anywhere in it.
  defp assigned(tuple) when elem(tuple, 0) in [:assign, :capture],
    do: [elem(tuple, 1) | assigned(Tuple.to_list(tuple) |> tl() |> tl())]

  defp assigned(tuple) when is_tuple(tuple), do: assigned(Tuple.to_list(tuple))
  defp assigned(list) when is_list(list), do: Enum.flat_map(list, &assigned/1)
  defp assigned(_other), do: []

  ## Expressions

  defp expression({:path, {:local, name}, segments} = path, state) do
    case state.vars do
      %{^name => :unknown} ->
        unsupported("#{name} has the value of whichever way an if or a loop went")

      %{^name => {:capture, _body, _at}} ->
        if String.starts_with?(name, "__filter"),
          do:
            unsupported("A {% filter %} block can't be converted to a language without variables"),
          else: unsupported("#{name} is captured text, which can only be written out")

      %{^name => {:value, value, {contexts, loops}}} ->
        value = IR.shift(value, state.contexts - contexts, state.loops - loops)

        case {value, segments} do
          {value, []} ->
            value

          {{:path, base, path}, segments} ->
            {:path, base, path ++ segments}

          _other ->
            unsupported("#{name}.#{Enum.join(segments, ".")} reads a key of a computed value")
        end

      _vars ->
        path
    end
  end

  defp expression(tuple, state) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.map(&expression(&1, state)) |> List.to_tuple()

  defp expression(list, state) when is_list(list), do: Enum.map(list, &expression(&1, state))
  defp expression(other, _state), do: other

  defp unsupported(description), do: throw({:unsupported, description})
end
