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
        expected = Braces.ReferenceCorpus.render_reference(unquote(reference), cases)
        %{expected: Map.new(Enum.zip(Enum.map(cases, & &1["key"]), expected))}
      end

      def __render__(template, data, opts), do: unquote(render).(template, data, opts)

      for %{"key" => key, "name" => name, "template" => template} = c <- cases do
        @case c
        if MapSet.member?(pending, key), do: @tag(:pending)

        test "#{key} #{Braces.ReferenceCorpus.title(name)}: #{inspect(String.slice(template, 0, 40))}",
             %{expected: expected} do
          Braces.ReferenceCorpus.assert_same(@case, expected[@case["key"]], &__render__/3)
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
  # The LiquidJS sample case draws one of these values independently in each engine.
  def same?(%{"key" => "e8bf4317cd"}, {:ok, expected}, {:ok, actual}),
    do: expected in ["hello", "world"] and actual in ["hello", "world"]

  def same?(%{"key" => "a59198e7eb"}, {:ok, expected}, {:ok, actual}) do
    digits = String.codepoints("1234567890")
    expected in digits and actual in digits
  end

  def same?(%{"key" => "c8c38c2071"}, {:clock, first_minute, {:ok, expected}}, {:ok, actual}) do
    last_minute = div(System.system_time(:second), 60)
    format = "%A, %B %-d, %Y at %-I:%M %P %z"

    valid =
      MapSet.new(first_minute..last_minute, fn minute ->
        Calendar.strftime(DateTime.from_unix!(minute * 60), format)
      end)

    MapSet.member?(valid, expected) and MapSet.member?(valid, actual)
  end

  def same?(_case, expected, actual) do
    case {expected, actual} do
      {{:ok, output}, {:ok, output}} -> true
      {{:error, _}, {:error, _}} -> true
      _other -> false
    end
  end

  def render_reference(reference, cases) do
    first_minute = div(System.system_time(:second), 60)
    expected = reference.render_many(Enum.map(cases, &reference_case(reference, &1)))

    Enum.zip_with(cases, expected, fn
      %{"key" => "c8c38c2071"}, output -> {:clock, first_minute, output}
      _case, output -> output
    end)
  end

  def render(render, %{"template" => template, "data" => data} = c) do
    render.(template, data, test_options(c))
  rescue
    error -> {:error, error}
  end

  def render_jinja(template, data, opts) do
    Braces.Jinja.render_to_string(template, data, [escape: false] ++ opts)
  end

  def render_liquid(template, data, opts) do
    Braces.Liquid.render_to_string(template, data, [escape: false] ++ opts)
  end

  defp test_options(%{"file" => "test/integration/liquid/operators-option.spec.ts"}) do
    [operators: %{"isFooBar" => fn a, b -> a == "foo" and b == "bar" end}]
  end

  defp test_options(%{"name" => "tests/test_regression.py::TestBug::test_extends_output_bugs"}) do
    [templates: %{"parent.html" => "(({% block title %}{% endblock %}))"}]
  end

  defp test_options(_case), do: []

  defp reference_case(Braces.LiquidJS, %{
         "template" => template,
         "data" => data,
         "file" => "test/integration/liquid/operators-option.spec.ts"
       }) do
    {template, data, operators: %{"isFooBar" => "(a, b) => a === 'foo' && b === 'bar'"}}
  end

  defp reference_case(Braces.JinjaPy, %{"template" => template, "data" => data} = c) do
    {template, data, test_options(c)[:templates] || %{}}
  end

  defp reference_case(_reference, %{"template" => template, "data" => data}), do: {template, data}

  def assert_same(c, expected, render) do
    actual = render(render, c)

    unless same?(c, expected, actual) do
      ExUnit.Assertions.flunk("""
      template: #{inspect(c["template"])}
      data:     #{inspect(c["data"])}
      expected: #{inspect(expected)}
      actual:   #{inspect(actual)}
      """)
    end
  end
end
