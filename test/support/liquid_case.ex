defmodule Braces.LiquidCase do
  @moduledoc """
  Checks Braces' Liquid against LiquidJS, and Liquid converted from Handlebars against
  Handlebars.js.
  """

  import ExUnit.Assertions

  alias Braces.{HandlebarsJS, LiquidJS}

  def assert_same(liquid, datasets) do
    assert_same_many([{liquid, datasets}])
    :ok
  end

  @doc """
  Takes `{liquid, datasets}` pairs, and checks that Braces renders each as LiquidJS renders
  it, without escaping, as Liquid writes values. A template LiquidJS can't render can't be
  rendered either.
  """
  def assert_same_many(cases) do
    renders = for {liquid, datasets} <- cases, data <- datasets, do: {liquid, data}

    renders
    |> Enum.zip(LiquidJS.render_many(renders))
    |> Enum.each(fn {{liquid, data}, expected} ->
      actual = Braces.Liquid.render_to_string(liquid, data, escape: false)

      case expected do
        {:ok, expected} ->
          assert actual == {:ok, expected}, """
          Liquid:   #{inspect(liquid)}
          data:     #{inspect(data)}
          LiquidJS: #{inspect(expected)}
          Braces:   #{inspect(actual)}
          """

        {:error, message} ->
          assert {:error, _error} = actual,
                 "LiquidJS can't render #{inspect(liquid)} (#{message}), but Braces does"
      end
    end)
  end

  @doc """
  Takes `{handlebars, datasets}` pairs, converts each with `Braces.Handlebars.to_liquid/1`, and
  checks that Braces renders the Liquid as Handlebars.js renders the Handlebars. Handlebars
  that doesn't parse must fail in Handlebars.js too. Returns the Liquid, or `nil` for what
  doesn't parse.
  """
  def assert_to_liquid_many(cases) do
    converted =
      for {handlebars, datasets} <- cases do
        case Braces.Handlebars.parse(handlebars) do
          {:ok, ast} ->
            liquid = Braces.Handlebars.to_liquid!(ast)
            {handlebars, liquid, datasets}

          {:error, _error} ->
            {handlebars, nil, [%{}]}
        end
      end

    expected =
      HandlebarsJS.render_many(
        for {handlebars, _liquid, datasets} <- converted, data <- datasets, do: {handlebars, data}
      )

    converted
    |> Enum.flat_map(fn {handlebars, liquid, datasets} ->
      Enum.map(datasets, &{handlebars, liquid, &1})
    end)
    |> Enum.zip(expected)
    |> Enum.each(fn
      {{handlebars, nil, _data}, expected} ->
        assert {:error, _message} = expected,
               "#{inspect(handlebars)} doesn't parse, but Handlebars.js renders it"

      {{handlebars, liquid, data}, expected} ->
        # The Liquid escapes with `| escape` itself, as for an engine that doesn't.
        actual = render_liquid(liquid, data)

        assert actual == expected, """
        Handlebars: #{inspect(handlebars)}
        data:       #{inspect(data)}
        Liquid:     #{inspect(liquid)}
        """
    end)

    Enum.map(converted, &elem(&1, 1))
  end

  def assert_to_liquid(handlebars, datasets) do
    [liquid] = assert_to_liquid_many([{handlebars, datasets}])
    liquid
  end

  @doc "Renders Liquid as an engine that doesn't escape does."
  def render_liquid(liquid, data),
    do: Braces.Liquid.render_to_string(liquid, data, escape: false)
end
