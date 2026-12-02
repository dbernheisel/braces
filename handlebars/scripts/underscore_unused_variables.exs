for path <- System.argv() do
  {_result, diagnostics} =
    Code.with_diagnostics(fn ->
      Code.put_compiler_option(:ignore_module_conflict, true)
      Code.compile_file(path)
    end)

  positions =
    for %{severity: :warning, message: "variable \"" <> _ = message, position: {line, column}} <-
          diagnostics,
        message =~ "is unused",
        do: {line, column}

  lines =
    positions
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Map.new(fn {line, columns} -> {line, Enum.sort(columns, :desc)} end)

  path
  |> File.read!()
  |> String.split("\n")
  |> Enum.with_index(1)
  |> Enum.map_join("\n", fn {text, line} ->
    lines
    |> Map.get(line, [])
    |> Enum.reduce(text, fn column, text ->
      {before, rest} = String.split_at(text, column - 1)
      before <> "_" <> rest
    end)
  end)
  |> then(&File.write!(path, &1))

  IO.puts("Prefixed #{length(positions)} unused variables in #{path}")
end
