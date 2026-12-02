defmodule Handlebars.LiquidCase do
  @moduledoc """
  Checks that converted Liquid renders as Solid renders the Liquid: in Handlebars.js, and in
  `Handlebars.TestRenderer`.
  """

  import ExUnit.Assertions

  alias Handlebars.{HandlebarsJS, Liquid, TestRenderer}

  def assert_same(liquid, datasets, opts \\ []) do
    [conversion] = assert_same_many([{liquid, datasets}], opts)
    conversion
  end

  @doc """
  Takes `{liquid, datasets}` pairs. A template Solid can't parse must fail to convert too.
  Returns each template's conversion, or `nil` for those that don't parse.
  """
  def assert_same_many(cases, opts \\ []) do
    {convert_opts, solid_opts} = Keyword.split(opts, [:filters])

    checks =
      Enum.map(cases, fn {liquid, datasets} ->
        case Solid.parse(liquid) do
          {:ok, template} ->
            conversion = Liquid.convert!(liquid, convert_opts)

            renders =
              for data <- datasets do
                expected = template |> Solid.render!(data, solid_opts) |> IO.iodata_to_binary()
                {:ok, variables} = Liquid.render_variables(conversion, data, solid_opts)
                {data, variables, expected}
              end

            {liquid, conversion, renders}

          {:error, _error} ->
            assert {:error, %Liquid.Error{}} = Liquid.convert(liquid, convert_opts),
                   "Solid can't parse #{inspect(liquid)}, but it converts"

            {liquid, nil, []}
        end
      end)

    renders =
      for {_liquid, conversion, renders} <- checks,
          {_data, variables, _expected} <- renders,
          do: {conversion.handlebars, variables}

    handlebars_js = HandlebarsJS.render_many(renders)

    checks
    |> Enum.flat_map(fn {liquid, conversion, renders} ->
      Enum.map(renders, &{liquid, conversion, &1})
    end)
    |> Enum.zip(handlebars_js)
    |> Enum.each(fn {{liquid, conversion, {data, variables, expected}}, handlebars_js} ->
      message = """
      Liquid:     #{inspect(liquid)}
      data:       #{inspect(data)}
      Handlebars: #{inspect(conversion.handlebars)}
      variables:  #{inspect(variables)}
      """

      assert handlebars_js == {:ok, expected}, "Handlebars.js\n" <> message
      assert TestRenderer.render(conversion.handlebars, variables) == expected, message
    end)

    Enum.map(checks, &elem(&1, 1))
  end
end
