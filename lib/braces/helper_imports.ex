defmodule Braces.HelperImports do
  @moduledoc false

  def collect(caller) do
    imports =
      for {module, functions} <- caller.functions,
          module != Kernel,
          {name, arity} <- functions,
          helper_candidate?(name, arity),
          do: {name, arity, module}

    local =
      if caller.module && Module.open?(caller.module) do
        for {name, arity} <- local_definitions(caller.module),
            helper_candidate?(name, arity),
            do: {name, arity, caller.module}
      else
        []
      end

    Map.merge(by_name(imports), by_name(local))
  end

  defp local_definitions(module),
    do: Module.definitions_in(module, :def) ++ Module.definitions_in(module, :defp)

  def capture({module, function}, arity, caller_module) do
    target =
      if module == caller_module,
        do: {function, [], nil},
        else: {{:., [], [module, function]}, [no_parens: true], []}

    {:&, [], [{:/, [], [target, arity]}]}
  end

  defp helper_candidate?(name, arity),
    do: arity >= 1 and not String.starts_with?(Atom.to_string(name), "__")

  defp by_name(functions) do
    functions
    |> Enum.group_by(fn {name, _, _} -> Atom.to_string(name) end)
    |> Map.new(fn {name, functions} ->
      {name,
       {:imports, Enum.group_by(functions, &elem(&1, 1), fn {fun, _, mod} -> {mod, fun} end)}}
    end)
  end

  def calls(%Braces.IR{body: body}), do: calls(body, 1, [])

  defp calls({:at, %{line: row}, statement}, _row, found), do: calls(statement, row, found)

  defp calls({:call, name, args, kwargs}, row, found),
    do: calls(args ++ kwargs, row, [{name, {length(args) + 1, row}} | found])

  defp calls(tuple, row, found) when is_tuple(tuple), do: calls(Tuple.to_list(tuple), row, found)

  defp calls(list, row, found) when is_list(list),
    do: Enum.reduce(list, found, &calls(&1, row, &2))

  defp calls(_node, _row, found), do: found

  def for_calls(calls, caller, path) do
    imports = collect(caller)

    for {name, {arity, row}} <- Enum.reverse(calls),
        {:ok, {:imports, functions}} <- [Map.fetch(imports, name)],
        reduce: %{} do
      found ->
        case resolve(name, arity, Map.get(functions, arity, []), caller) do
          {:ok, target} ->
            function = capture(target, arity, caller.module)
            Map.update(found, name, %{arity => function}, &Map.put(&1, arity, function))

          {:error, description} ->
            raise CompileError, file: path, line: row, description: description
        end
    end
  end

  def quoted_map(map) do
    {:%{}, [],
     Enum.map(map, fn {key, value} ->
       {key, if(is_map(value), do: quoted_map(value), else: value)}
     end)}
  end

  def resolve(name, arity, candidates, caller) do
    case candidates do
      [{module, _function} = target] when module == caller.module ->
        {:ok, target}

      [{module, function} = target] ->
        case Macro.Env.expand_import(caller, [], function, arity, allow_locals: false) do
          {:function, ^module, ^function} -> {:ok, target}
          _ -> {:error, ~s(Cannot resolve the import for helper "#{name}/#{arity}")}
        end

      [] ->
        {:error, ~s(Helper "#{name}" can't take #{arity - 1} arguments)}

      modules ->
        from = Enum.map_join(modules, ", ", fn {module, _} -> inspect(module) end)
        {:error, ~s(Helper "#{name}" with #{arity - 1} arguments is imported from #{from})}
    end
  end
end
