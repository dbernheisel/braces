defmodule Braces.LiquidCase do
  @moduledoc """
  Checks that Liquid converted with `escape: false` renders as Solid renders the Liquid: in
  Handlebars.js, and with `Braces.Handlebars.render/3`.
  """

  import ExUnit.Assertions

  alias Braces.{ASTCase, HandlebarsJS, Liquid}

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
    # Solid doesn't escape, so the Handlebars renders the same only without escaping.
    convert_opts = Keyword.put_new(convert_opts, :escape, false)

    checks =
      Enum.map(cases, fn {liquid, datasets} ->
        case Solid.parse(liquid) do
          {:ok, template} ->
            conversion = Braces.Handlebars.from_liquid!(liquid, convert_opts)

            assert ASTCase.comparable(conversion.ast) ==
                     ASTCase.comparable(Braces.Handlebars.parse!(conversion.handlebars)),
                   "the AST of #{inspect(liquid)} isn't what its source parses to"

            renders =
              for data <- datasets do
                expected = template |> Solid.render!(data, solid_opts) |> IO.iodata_to_binary()
                {:ok, variables} = Liquid.render_variables(conversion, data, solid_opts)
                {data, variables, expected}
              end

            {liquid, conversion, renders}

          {:error, _error} ->
            assert {:error, %Liquid.Error{}} = Braces.Handlebars.from_liquid(liquid, convert_opts),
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
      template = Braces.Handlebars.compile!(conversion.handlebars)
      assert Braces.Handlebars.render_to_string(template, variables) == {:ok, expected}, message
    end)

    Enum.map(checks, &elem(&1, 1))
  end

  @doc """
  Takes `{handlebars, datasets}` pairs, converts each with `Braces.Handlebars.to_liquid/1`, and checks
  that Solid renders the Liquid as Handlebars.js renders the Handlebars. Handlebars that doesn't
  parse must fail in Handlebars.js too. Returns the Liquid, or `nil` for what doesn't parse.
  """
  def assert_to_liquid_many(cases) do
    converted =
      for {handlebars, datasets} <- cases do
        case Braces.Handlebars.parse(handlebars) do
          {:ok, ast} ->
            liquid = Braces.Handlebars.to_liquid!(ast)
            assert {:ok, template} = Solid.parse(liquid), "Solid can't parse #{inspect(liquid)}"
            {handlebars, liquid, template, datasets}

          {:error, _error} ->
            {handlebars, nil, nil, [%{}]}
        end
      end

    expected =
      HandlebarsJS.render_many(
        for {handlebars, _liquid, _template, datasets} <- converted,
            data <- datasets,
            do: {handlebars, data}
      )

    converted
    |> Enum.flat_map(fn {handlebars, liquid, template, datasets} ->
      Enum.map(datasets, &{handlebars, liquid, template, &1})
    end)
    |> Enum.zip(expected)
    |> Enum.each(fn
      {{handlebars, nil, nil, _data}, expected} ->
        assert {:error, _message} = expected,
               "#{inspect(handlebars)} doesn't parse, but Handlebars.js renders it"

      {{handlebars, liquid, template, data}, expected} ->
        actual = template |> Solid.render!(data) |> IO.iodata_to_binary()

        assert {:ok, actual} == expected, """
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
end
