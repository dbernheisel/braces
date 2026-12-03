[checkout] = System.argv()

defmodule WhitespaceTrimHelper do
  defmacro test_permutations(name, json \\ "{}", do: template) do
    quote do
      Process.put(:cases, [
        %{name: unquote(name), json: unquote(json), template: unquote(template)}
        | Process.get(:cases, [])
      ])
    end
  end
end

fixtures = "test/fixtures/solid"
scenarios = Path.join(checkout, "test/solid/integration/scenarios")
File.rm_rf!(fixtures)
File.mkdir_p!(fixtures)
File.cp!(Path.join(checkout, "LICENSE.md"), Path.join(fixtures, "LICENSE.md"))
File.cp_r!(scenarios, Path.join(fixtures, "scenarios"))

fixtures
|> Path.join("scenarios/**/_*.liquid")
|> Path.wildcard()
|> Enum.each(&File.rm!/1)

whitespace =
  checkout
  |> Path.join("test/solid/integration/whitespace/*_test.exs")
  |> Path.wildcard()
  |> Enum.sort()
  |> Enum.flat_map(fn file ->
    Process.put(:cases, [])
    Code.eval_file(file)
    Process.get(:cases) |> Enum.reverse() |> Enum.map(&Map.put(&1, :file, Path.basename(file)))
  end)

File.write!(Path.join(fixtures, "whitespace.json"), JSON.encode!(whitespace))

IO.puts(
  "Copied #{length(File.ls!(scenarios))} scenarios and #{length(whitespace)} whitespace cases"
)
