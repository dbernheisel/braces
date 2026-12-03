defmodule Handlebars.RenderCase do
  @moduledoc """
  Checks that `Handlebars.render/3` renders as Handlebars.js does.
  """

  import ExUnit.Assertions

  alias Handlebars.HandlebarsJS

  @doc """
  Takes `{template, data}` or `{template, data, opts}` cases. Each must render to the same text
  as in Handlebars.js, or fail in both, and the template compiled to Elixir, as `~HANDLEBARS`
  compiles it, must render as `render/3` renders its AST (see `assert_compiled_renders_same/1`). Handlebars.js renders the AST of @handlebars/parser, the
  parser `Handlebars.parse/2` ports, and joins outputs as text (see test/js/render.js). When both
  fail to render, Handlebars.js's message must start with the `RenderError`'s description,
  except where Handlebars.js reports a JavaScript `TypeError` from its generated code.
  """
  def assert_renders_like_js(cases) do
    cases = Enum.map(cases, &with_opts/1)
    assert_compiled_renders_same(cases)

    cases
    |> Enum.zip(HandlebarsJS.render_many(Enum.map(cases, &js_case/1)))
    |> Enum.each(fn {{template, data, opts}, expected} ->
      message = """
      template: #{inspect(template)}
      data:     #{inspect(data)}
      options:  #{inspect(opts)}
      Handlebars.js: #{inspect(expected)}
      """

      case {render(template, data, opts), expected} do
        {{:ok, rendered}, {:ok, expected}} ->
          assert rendered == expected, message

        {{:error, %Handlebars.ParseError{}}, {:error, _js_message}} ->
          :ok

        {{:error, error}, {:error, js_message}} ->
          assert String.starts_with?(js_message, error.description) or
                   js_message =~ ".call is not a function",
                 message <> "ours: #{inspect(error.description)}"

        {ours, _expected} ->
          flunk(message <> "ours: #{inspect(ours)}")
      end
    end)
  end

  @doc """
  Takes `{template, data, opts}` cases. Compiles each template into a function of a new module,
  as `~HANDLEBARS` does, and checks that it renders as `Handlebars.render/3` renders the AST:
  the same text, or the same error at the same place. A template that fails to compile must
  fail to render too.
  """
  def assert_compiled_renders_same(cases) do
    templates = cases |> Enum.map(&elem(&1, 0)) |> Enum.uniq()
    compiled = compile_all(templates)

    for {template, data, opts} <- cases do
      runtime = render(template, data, opts)

      message =
        "template: #{inspect(template)}\ndata: #{inspect(data)}\noptions: #{inspect(opts)}"

      case Map.fetch!(compiled, template) do
        %Handlebars.Template{} = compiled ->
          assert comparable(Handlebars.render_to_string(compiled, data, opts)) ==
                   comparable(runtime),
                 message

        :parse_error ->
          assert {:error, %Handlebars.ParseError{}} = runtime, message

        {:compile_error, description} ->
          assert {:error, %Handlebars.RenderError{}} = runtime,
                 message <> "\ncompile error: #{description}"
      end
    end
  end

  @doc """
  Compiles templates into one module, as `~HANDLEBARS` does: a map of each source to its
  `Handlebars.Template`, `{:compile_error, description}` or `:parse_error`.
  """
  def compile_all(templates) do
    module = Module.concat(__MODULE__, "Compiled#{System.unique_integer([:positive])}")

    {defs, results} =
      templates
      |> Enum.with_index()
      |> Enum.map_reduce(%{}, fn {template, index}, results ->
        name = :"template_#{index}"

        with {:ok, ast} <- Handlebars.parse(template),
             {:ok, {args, body}} <- Handlebars.Compiler.compile(ast) do
          template_struct = %Handlebars.Template{source: template, ast: ast}
          defn = quote do: def(unquote(name)(unquote_splicing(args)), do: unquote(body))
          {defn, Map.put(results, template, {:compiled, template_struct, name})}
        else
          {:error, %Handlebars.ParseError{}} ->
            {[], Map.put(results, template, :parse_error)}

          {:error, description, _loc} ->
            {[], Map.put(results, template, {:compile_error, description})}
        end
      end)

    Code.compile_quoted(
      quote(do: defmodule(unquote(module), do: unquote({:__block__, [], defs})))
    )

    Map.new(results, fn
      {template, {:compiled, struct, name}} ->
        {template, %{struct | render: Function.capture(module, name, 2)}}

      other ->
        other
    end)
  end

  defp comparable({:error, %Handlebars.RenderError{} = error}),
    do: {:error, error.description, error.line, error.column, error.message}

  defp comparable(result), do: result

  defp js_case({template, data, opts}),
    do: {template, data, [text_joins: true, handlebars_parser: true] ++ opts}

  defp with_opts({template, data}), do: {template, data, []}
  defp with_opts({_template, _data, _opts} = render), do: render

  defp render(template, data, opts) do
    with {:ok, template} <- Handlebars.compile(template) do
      Handlebars.render_to_string(template, data, opts)
    end
  end
end
