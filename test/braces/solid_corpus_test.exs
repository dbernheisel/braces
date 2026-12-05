defmodule Braces.SolidCorpusTest do
  @moduledoc """
  Solid v1.5.0's integration scenarios and whitespace cases, from test/fixtures/solid (MIT,
  see its LICENSE.md). Each converted template must render in Handlebars.js as Solid renders the
  Liquid. scripts/extract_solid_corpus.exs rebuilds the fixtures from a Solid checkout.
  """
  use ExUnit.Case, async: true

  import Braces.LiquidCase

  alias Braces.{Liquid, SolidCustomFilters}

  @fixtures "test/fixtures/solid"
  @filters SolidCustomFilters.__info__(:functions) |> Keyword.keys() |> Enum.uniq()
  @opts [filters: @filters, custom_filters: SolidCustomFilters, escape: false]

  scenarios =
    "#{@fixtures}/scenarios/**/input.liquid"
    |> Path.wildcard()
    |> Enum.map(&Path.dirname/1)
    |> Enum.sort()

  @unconverted %{
    "render" => "The 'render' tag isn't supported",
    "for-render" => "The 'render' tag isn't supported",
    "ifchanged" => "The 'render' tag isn't supported",
    "size-first-last" => "The 'render' tag isn't supported",
    "filter" => "Unknown filter 'xyzzy'",
    "object" => "Unknown filter 'unknown_function'",
    "products" => "Unknown filter 'product_img_url'",
    "shop" => "Unknown filter 'product_img_url'",
    "shopping-cart" => "Unknown filter 'pluralize'"
  }

  @render_errors %{
    "for" => "Liquid error (line 174): invalid integer",
    "if" => "Liquid error (line 7): comparison of String with 1 failed"
  }

  for dir <- scenarios, name = Path.relative_to(dir, "#{@fixtures}/scenarios") do
    @name name
    @liquid Path.join(dir, "input.liquid")
    @json Path.join(dir, "input.json")
    @external_resource @liquid
    @external_resource @json

    if name in ~w(cycle if ifchanged), do: @tag(solid: "1.5")

    test "scenario #{name}" do
      liquid = File.read!(@liquid)
      data = @json |> File.read!() |> JSON.decode!()

      cond do
        description = @unconverted[@name] ->
          assert {:error, %Liquid.Error{description: ^description}} =
                   Braces.Handlebars.from_liquid(liquid, @opts)

        error = @render_errors[@name] ->
          rendered =
            liquid |> Solid.parse!() |> Solid.render!(data, @opts) |> IO.iodata_to_binary()

          assert rendered =~ error

          assert {:error, ^error} =
                   liquid
                   |> Braces.Handlebars.from_liquid!(@opts)
                   |> Liquid.render_variables(data, @opts)

        true ->
          assert_same(liquid, [data], @opts)
      end
    end
  end

  test "has Solid's scenarios" do
    assert unquote(length(scenarios)) >= 38
  end

  @whitespace "#{@fixtures}/whitespace.json"
  @external_resource @whitespace

  for %{"name" => name, "json" => json, "template" => template} <-
        @whitespace |> File.read!() |> JSON.decode!() do
    @json json
    @template template

    test "whitespace: #{name}, with each tag trimmed in turn" do
      data = JSON.decode!(@json)
      assert_same_many(Enum.map(permutations(@template), &{&1, [data]}), @opts)
    end
  end

  defp permutations(template) do
    parts = Regex.split(~r/(?=({{|}}|{%|%}))|(?<=({{|}}|{%|%}))/, template)
    tags = for {part, index} <- Enum.with_index(parts), part in ~w({{ }} {% %}), do: index

    one_at_a_time = Enum.map(tags, &List.update_at(parts, &1, fn tag -> trimmed(tag) end))
    all = Enum.map(parts, &if(&1 in ~w({{ }} {% %}), do: trimmed(&1), else: &1))
    Enum.map(one_at_a_time ++ [all, parts], &Enum.join/1)
  end

  defp trimmed("{{"), do: "{{-"
  defp trimmed("}}"), do: "-}}"
  defp trimmed("{%"), do: "{%-"
  defp trimmed("%}"), do: "-%}"
end
