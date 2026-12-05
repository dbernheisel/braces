defmodule Braces.ReferenceCorpus do
  @moduledoc """
  A corpus of templates taken from a language's own test suite, checked against that
  language's reference engine (see `Braces.LiquidJS` and `Braces.JinjaPy`).

  Each case of `cases.json` is a test that renders the template with Braces and with the
  reference, and expects the same output, or an error from both. The cases Braces doesn't yet
  render the same are listed by key in `pending.json` and tagged `:pending`, excluded unless
  `mix test --include pending`; `mix run scripts/update_pending.exs` rewrites the lists.
  """

  defmacro __using__(opts) do
    fixtures = Keyword.fetch!(opts, :fixtures)
    reference = Keyword.fetch!(opts, :reference)
    render = Keyword.fetch!(opts, :render)

    quote bind_quoted: [fixtures: fixtures, reference: reference, render: Macro.escape(render)] do
      use ExUnit.Case, async: true

      @cases_path Path.join(fixtures, "cases.json")
      @pending_path Path.join(fixtures, "pending.json")
      @external_resource @cases_path
      @external_resource @pending_path

      cases = Braces.ReferenceCorpus.cases(fixtures)
      pending = Braces.ReferenceCorpus.pending(fixtures)

      setup_all do
        cases = Braces.ReferenceCorpus.cases(unquote(fixtures))
        expected = unquote(reference).render_many(Enum.map(cases, &{&1["template"], &1["data"]}))
        %{expected: Map.new(Enum.zip(Enum.map(cases, & &1["key"]), expected))}
      end

      def __render__(template, data), do: unquote(render).(template, data)

      for %{"key" => key, "name" => name, "template" => template} = c <- cases do
        @case c
        if MapSet.member?(pending, key), do: @tag(:pending)

        test "#{key} #{Braces.ReferenceCorpus.title(name)}: #{inspect(String.slice(template, 0, 40))}",
             %{expected: expected} do
          Braces.ReferenceCorpus.assert_same(@case, expected[@case["key"]], &__render__/2)
        end
      end
    end
  end

  def cases(fixtures) do
    fixtures
    |> Path.join("cases.json")
    |> File.read!()
    |> JSON.decode!()
    |> Enum.map(&Map.put(&1, "key", key(&1)))
  end

  def pending(fixtures) do
    path = Path.join(fixtures, "pending.json")

    if File.exists?(path),
      do: path |> File.read!() |> JSON.decode!() |> MapSet.new(& &1["key"]),
      else: MapSet.new()
  end

  @doc false
  def title(name), do: name |> String.replace(~r/\s+/, " ") |> String.slice(0, 80)

  @doc "A case's key: a hash of its template and data."
  def key(%{"template" => template, "data" => data}) do
    :crypto.hash(:sha256, :erlang.term_to_binary({template, data}))
    |> Base.encode16(case: :lower)
    |> binary_part(0, 10)
  end

  @doc "Whether Braces renders the case as the reference did."
  def same?(expected, actual) do
    case {expected, actual} do
      {{:ok, output}, {:ok, output}} -> true
      {{:error, _}, {:error, _}} -> true
      _other -> false
    end
  end

  def render(render, %{"template" => template, "data" => data}) do
    render.(template, data)
  rescue
    error -> {:error, error}
  end

  def assert_same(c, expected, render) do
    actual = render(render, c)

    unless same?(expected, actual) do
      ExUnit.Assertions.flunk("""
      template: #{inspect(c["template"])}
      data:     #{inspect(c["data"])}
      expected: #{inspect(expected)}
      actual:   #{inspect(actual)}
      """)
    end
  end
end
