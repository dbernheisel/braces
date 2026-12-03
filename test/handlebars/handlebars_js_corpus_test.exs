defmodule Handlebars.HandlebarsJSCorpusTest do
  @moduledoc """
  Every template in handlebars.js's spec files and its Mustache spec, parsed by
  @handlebars/parser 2.2.4 and rendered by Handlebars.js 4.7.10, from
  test/fixtures/handlebars_js_corpus.json. See test/js/extract_handlebars_corpus.js to rebuild it.
  """
  use ExUnit.Case, async: true

  alias Handlebars.{ASTCase, Printer}

  @corpus "test/fixtures/handlebars_js_corpus.json"
  @external_resource @corpus
  %{"parses" => parses, "renders" => renders} = @corpus |> File.read!() |> JSON.decode!()

  setup_all do
    %{"parses" => parses, "renders" => renders} = @corpus |> File.read!() |> JSON.decode!()
    %{parses: List.to_tuple(parses), renders: List.to_tuple(renders)}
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

  describe "Handlebars.render/3" do
    {:ok, ordered} = @corpus |> File.read!() |> Handlebars.decode_json()
    {"renders", ordered_renders} = List.keyfind(ordered, "renders", 0)

    for {render, index} <- Enum.with_index(ordered_renders),
        List.keymember?(render, "output", 0) do
      @render Map.new(render)
      @kind if(@render["template"] =~ "{{#*inline", do: :inline_partials, else: :render)

      test "render #{index}: #{inspect(String.slice(@render["template"], 0, 60))}" do
        %{"template" => template, "input" => input, "output" => output} = @render
        rendered = Handlebars.render_to_string(Handlebars.compile!(template), input)

        case @kind do
          :render ->
            assert rendered == {:ok, output}

          :inline_partials ->
            assert {:error,
                    %Handlebars.RenderError{description: "Inline partials aren't supported"}} =
                     rendered
        end
      end
    end
  end

  compiled =
    for {%{"template" => template} = render, index} <- Enum.with_index(renders),
        Map.has_key?(render, "output"),
        {:ok, ast} <- [Handlebars.parse(template)] do
      case Handlebars.Compiler.compile(ast) do
        {:ok, {args, body}} ->
          def unquote(:"compiled_#{index}")(unquote_splicing(args)), do: unquote(body)
          {index, :compiled}

        {:error, description, _loc} ->
          {index, {:compile_error, description}}
      end
    end

  describe "compiled to Elixir, as ~HANDLEBARS compiles them" do
    for {index, result} <- compiled do
      @index index
      @result result

      test "render #{index}", %{renders: renders} do
        %{"template" => template, "input" => input} = elem(renders, @index)
        template = Handlebars.compile!(template)
        runtime = Handlebars.render_to_string(template, input)

        case @result do
          :compiled ->
            render = Function.capture(__MODULE__, :"compiled_#{@index}", 2)
            assert Handlebars.render_to_string(%{template | render: render}, input) == runtime

          {:compile_error, description} ->
            assert {:error, %Handlebars.RenderError{}} = runtime, description
        end
      end
    end

    test "compile errors are only the templates that can't render" do
      rejected = Enum.reject(unquote(Macro.escape(compiled)), &(elem(&1, 1) == :compiled))
      assert length(rejected) == 10

      assert Enum.all?(
               rejected,
               &(elem(&1, 1) == {:compile_error, "Inline partials aren't supported"})
             )

      assert length(unquote(Macro.escape(compiled))) > 200
    end
  end

  describe "to_liquid on what Handlebars.js rendered" do
    converted =
      for {%{"template" => template} = render, index} <- Enum.with_index(renders),
          Map.has_key?(render, "output"),
          {:ok, ast} <- [Handlebars.parse(template)],
          {:ok, _liquid} <- [Handlebars.to_liquid(ast)],
          do: {template, index}

    @objects ["{{#each goodbyes}}", "{{#each data}}", "{{value}}"]

    for {template, index} <- converted do
      @index index

      test "render #{index}: #{inspect(String.slice(template, 0, 60))}", %{renders: renders} do
        %{"template" => template, "input" => input, "output" => output} = elem(renders, @index)
        liquid = template |> Handlebars.parse!() |> Handlebars.to_liquid!()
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
        assert {:error, %Handlebars.ParseError{} = error} = Handlebars.parse(template)

        case Regex.run(~r/\AParse error on line (\d+):/, message) do
          [_match, line] -> assert error.line == String.to_integer(line)
          nil -> assert error.description == message
        end

      %{"ast" => ast, "print" => print} ->
        assert {:ok, program} = Handlebars.parse(template)
        assert normalize(program) == normalize(ast)
        assert Printer.print(program) == print
    end

    case raw do
      %{"error" => _message} ->
        assert {:error, _error} = Handlebars.parse_without_processing(template)

      %{"print" => print} ->
        assert {:ok, program} = Handlebars.parse_without_processing(template)
        assert Printer.print(program) == print

        source = Handlebars.to_string(program)
        assert {:ok, reparsed} = Handlebars.parse_without_processing(source)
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
