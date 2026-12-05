defmodule Braces.HandlebarsJSCorpusTest do
  @moduledoc """
  Every template in handlebars.js's spec files and its Mustache spec, parsed by
  @handlebars/parser 2.2.4 and rendered by Handlebars.js 4.7.10, from
  test/fixtures/handlebars_js_corpus.json. See test/js/extract_handlebars_corpus.js to rebuild it.
  """
  use ExUnit.Case, async: true

  alias Braces.Handlebars.{Compiler, Printer, Renderer}
  alias Braces.{ASTCase, CorpusHelpers, RenderCase}

  @corpus "test/fixtures/handlebars_js_corpus.json"
  @external_resource @corpus
  %{"parses" => parses, "renders" => renders, "helper_renders" => helper_renders} =
    @corpus |> File.read!() |> JSON.decode!()

  setup_all do
    corpus = @corpus |> File.read!() |> JSON.decode!()

    %{
      parses: List.to_tuple(corpus["parses"]),
      renders: List.to_tuple(corpus["renders"]),
      helper_renders: List.to_tuple(corpus["helper_renders"])
    }
  end

  for {%{"template" => template}, index} <- Enum.with_index(parses) do
    @index index

    test "parse #{index}: #{inspect(String.slice(template, 0, 60))}", %{parses: parses} do
      assert_parse(elem(parses, @index))
    end
  end

  test "the corpus has the templates it was built from", %{parses: parses} do
    assert tuple_size(parses) > 700
  end

  describe "Braces.Handlebars.render/3" do
    {:ok, ordered} = @corpus |> File.read!() |> Braces.Handlebars.decode_json()
    {"renders", ordered_renders} = List.keyfind(ordered, "renders", 0)

    for {render, index} <- Enum.with_index(ordered_renders),
        List.keymember?(render, "output", 0) do
      @render Map.new(render)

      test "render #{index}: #{inspect(String.slice(@render["template"], 0, 60))}" do
        %{"template" => template, "input" => input, "output" => output} = @render
        rendered = Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(template), input)
        assert rendered == {:ok, output}
      end
    end
  end

  describe "Braces.Handlebars.render/3 with helpers and partials" do
    test "each JavaScript helper has an Elixir equivalent or a reason it has none" do
      for render <- unquote(Macro.escape(helper_renders)),
          {name, source} <- render["helpers"] do
        assert CorpusHelpers.equivalent(source) != :error or CorpusHelpers.skipped(source),
               "#{name}: #{source}"
      end
    end

    test "most renders have equivalents for all their helpers" do
      rendered =
        Enum.count(unquote(Macro.escape(helper_renders)), fn render ->
          Enum.all?(Map.values(render["helpers"]), &(CorpusHelpers.equivalent(&1) != :error))
        end)

      assert rendered > 130
    end

    helper_compiled =
      for {%{"template" => template} = render, index} <- Enum.with_index(helper_renders),
          Enum.all?(Map.values(render["helpers"]), &(CorpusHelpers.equivalent(&1) != :error)),
          into: %{} do
        helpers = render["helpers"] |> CorpusHelpers.elixir_helpers() |> Renderer.helpers()
        env = Compiler.env(helpers, Map.keys(render["partials"] || %{}))

        with {:ok, ast} <- Braces.Handlebars.parse(template),
             {:ok, {args, body}} <- Compiler.compile(ast, env) do
          def unquote(:"helper_compiled_#{index}")(unquote_splicing(args)), do: unquote(body)
          {index, :compiled}
        else
          {:error, %Braces.Handlebars.ParseError{}} -> {index, :parse_error}
          {:error, description, _loc} -> {index, {:compile_error, description}}
        end
      end

    test "all compile against their helpers and partials but those Handlebars.js can't render" do
      results = unquote(Macro.escape(helper_compiled))
      assert Enum.count(results, &(elem(&1, 1) == :compiled)) > 130

      for {index, {:compile_error, description}} <- results do
        assert %{"error" => error} = Enum.at(unquote(Macro.escape(helper_renders)), index)
        assert String.starts_with?(error, description)
      end
    end

    for {%{"template" => template} = render, index} <- Enum.with_index(helper_renders),
        Enum.all?(Map.values(render["helpers"]), &(CorpusHelpers.equivalent(&1) != :error)) do
      @index index
      @compiled Map.fetch!(helper_compiled, index)

      test "helper render #{index}: #{inspect(String.slice(template, 0, 60))}", ctx do
        render = elem(ctx.helper_renders, @index)

        opts = [
          helpers: CorpusHelpers.elixir_helpers(render["helpers"]),
          partials: render["partials"]
        ]

        rendered =
          with {:ok, template} <- Braces.Handlebars.compile(render["template"]),
               do: Braces.Handlebars.render_to_string(template, render["input"], opts)

        if @compiled == :compiled do
          compiled = Function.capture(__MODULE__, :"helper_compiled_#{@index}", 2)

          assert RenderCase.render_compiled(compiled, render["template"], render["input"], opts) ==
                   rendered
        end

        case render do
          %{"output" => output} ->
            assert rendered == {:ok, output}

          %{"error" => "Parse error" <> _rest} ->
            assert {:error, %Braces.Handlebars.RenderError{description: "The partial " <> _}} =
                     rendered

          %{"error" => error} ->
            assert {:error, %Braces.Handlebars.RenderError{description: description}} = rendered
            assert String.starts_with?(error, description)
        end
      end
    end
  end

  compiled =
    for {%{"template" => template} = render, index} <- Enum.with_index(renders),
        Map.has_key?(render, "output"),
        {:ok, ast} <- [Braces.Handlebars.parse(template)] do
      case Braces.Handlebars.Compiler.compile(ast) do
        {:ok, {args, body}} ->
          def unquote(:"compiled_#{index}")(unquote_splicing(args)), do: unquote(body)
          {index, :compiled}

        {:error, description, _loc} ->
          {index, {:compile_error, description}}
      end
    end

  describe "compiled to Elixir, as ~HBS compiles them" do
    for {index, result} <- compiled do
      @index index
      @result result

      test "render #{index}", %{renders: renders} do
        %{"template" => template, "input" => input} = elem(renders, @index)
        template = Braces.Handlebars.compile!(template)
        runtime = Braces.Handlebars.render_to_string(template, input)

        case @result do
          :compiled ->
            render = Function.capture(__MODULE__, :"compiled_#{@index}", 2)

            assert Braces.Handlebars.render_to_string(%{template | render: render}, input) ==
                     runtime

          {:compile_error, description} ->
            assert {:error, %Braces.Handlebars.RenderError{}} = runtime, description
        end
      end
    end

    test "every template that parses compiles, now that inline partials render" do
      compiled = unquote(Macro.escape(compiled))
      assert Enum.all?(compiled, &(elem(&1, 1) == :compiled)), inspect(compiled)
      assert length(compiled) > 200
    end
  end

  describe "to_liquid on what Handlebars.js rendered" do
    converted =
      for {%{"template" => template} = render, index} <- Enum.with_index(renders),
          Map.has_key?(render, "output"),
          {:ok, ast} <- [Braces.Handlebars.parse(template)],
          {:ok, _liquid} <- [Braces.Handlebars.to_liquid(ast)],
          do: {template, index}

    @objects ["{{#each goodbyes}}", "{{#each data}}", "{{value}}"]

    for {template, index} <- converted do
      @index index

      test "render #{index}: #{inspect(String.slice(template, 0, 60))}", %{renders: renders} do
        %{"template" => template, "input" => input, "output" => output} = elem(renders, @index)
        liquid = template |> Braces.Handlebars.parse!() |> Braces.Handlebars.to_liquid!()
        rendered = liquid |> Solid.parse!() |> Solid.render!(input) |> IO.iodata_to_binary()

        if String.starts_with?(template, @objects) and object?(input) do
          assert rendered != output, "#{inspect(template)} renders an object as Handlebars does"
        else
          assert rendered == output, liquid
        end
      end
    end

    test "there are enough of them to mean something" do
      assert unquote(length(converted)) > 100
    end
  end

  defp object?(input), do: Enum.any?(Map.values(input), &(is_map(&1) and not is_struct(&1)))

  defp assert_parse(%{
         "template" => template,
         "parse" => parse,
         "parse_without_processing" => raw
       }) do
    case parse do
      %{"error" => message} ->
        assert {:error, %Braces.Handlebars.ParseError{} = error} =
                 Braces.Handlebars.parse(template)

        case Regex.run(~r/\AParse error on line (\d+):/, message) do
          [_match, line] -> assert error.line == String.to_integer(line)
          nil -> assert error.description == message
        end

      %{"ast" => ast, "print" => print} ->
        assert {:ok, program} = Braces.Handlebars.parse(template)
        assert normalize(program) == normalize(ast)
        assert Printer.print(program) == print
    end

    case raw do
      %{"error" => _message} ->
        assert {:error, _error} = Braces.Handlebars.parse_without_processing(template)

      %{"print" => print} ->
        assert {:ok, program} = Braces.Handlebars.parse_without_processing(template)
        assert Printer.print(program) == print

        source = Braces.Handlebars.to_string(program)
        assert {:ok, reparsed} = Braces.Handlebars.parse_without_processing(source)
        assert ASTCase.comparable(reparsed) == ASTCase.comparable(program), source
    end
  end

  defp normalize(%{__struct__: module} = node) do
    type = module |> Module.split() |> List.last()

    node
    |> Map.from_struct()
    |> Map.put(:type, type)
    |> normalize()
  end

  defp normalize(map) when is_map(map) do
    for {key, value} <- map,
        value = normalize(value),
        value not in [nil, false, %{}],
        into: %{},
        do: {camelize(key), value}
  end

  defp normalize(list) when is_list(list), do: Enum.map(list, &normalize/1)
  defp normalize(infinity) when infinity in [:infinity, :negative_infinity], do: nil
  defp normalize(value), do: value

  defp camelize(key) do
    [first | rest] = key |> to_string() |> String.split("_")
    Enum.join([first | Enum.map(rest, &String.capitalize/1)])
  end
end
