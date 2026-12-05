defmodule Braces.RenderCase do
  @moduledoc """
  Checks that `Braces.Handlebars.render/3` renders as Handlebars.js does.
  """

  import ExUnit.Assertions

  alias Braces.HandlebarsJS

  @doc """
  Takes `{template, data}` or `{template, data, opts}` cases. A case's `helpers` maps names to
  `{javascript_source, elixir_helper}`, one for each renderer, where the Elixir helper is a
  function or a module that uses `Braces.Handlebars.Helpers`. Each must render to the same text
  as in Handlebars.js, or fail in both, and the template compiled to Elixir, as `~HBS`
  compiles it, must render as `render/3` renders its AST (see `assert_compiled_renders_same/1`).
  Handlebars.js renders the AST of @handlebars/parser, the
  parser `Braces.Handlebars.parse/2` ports, and joins outputs as text (see test/js/render.js). When both
  fail to render, Handlebars.js's message must start with the `RenderError`'s description,
  except where Handlebars.js reports a JavaScript `TypeError` from its generated code, and
  where it names the object a strict lookup missed `[object Object]`, which we name `data`.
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

        {{:error, %Braces.Handlebars.ParseError{}}, {:error, _js_message}} ->
          :ok

        {{:error, error}, {:error, js_message}} ->
          js_message =
            String.replace(js_message, "not defined in [object Object]", "not defined in data")

          assert String.starts_with?(js_message, error.description) or
                   js_message =~ ".call is not a function",
                 message <> "ours: #{inspect(error.description)}"

        {ours, _expected} ->
          flunk(message <> "ours: #{inspect(ours)}")
      end
    end)
  end

  @doc """
  Takes `{template, data, opts}` cases, with `helpers` as `assert_renders_like_js/1` takes them.
  Compiles each template into a function of a new module, as `~HBS` does, against the
  case's helpers and partials, and checks that it renders as `Braces.Handlebars.render/3` renders the
  AST: the same text, or the same error at the same place. A template that fails to compile
  must fail to render too, or call a helper or partial that isn't given.
  """
  def assert_compiled_renders_same(cases) do
    cases = Enum.map(cases, fn {template, data, opts} -> {template, data, elixir_opts(opts)} end)
    compiled = cases |> Enum.map(&compile_key/1) |> Enum.uniq() |> compile_all()

    for {template, data, opts} = render_case <- cases do
      runtime = render_elixir(template, data, opts)

      message =
        "template: #{inspect(template)}\ndata: #{inspect(data)}\noptions: #{inspect(opts)}"

      case Map.fetch!(compiled, compile_key(render_case)) do
        {:compiled, render} ->
          assert comparable(render_compiled(render, template, data, opts)) ==
                   comparable(runtime),
                 message

        :parse_error ->
          assert {:error, %Braces.Handlebars.ParseError{}} = runtime, message

        {:compile_error, description} ->
          assert match?({:error, %Braces.Handlebars.RenderError{}}, runtime) or
                   description =~ ~r/^(Missing helper|The partial .* could not be found)/,
                 message <> "\ncompile error: #{description}"
      end
    end
  end

  defp compile_key({template, _data, opts}) do
    helpers = Braces.Handlebars.Renderer.helpers(opts[:helpers])
    partials = opts |> Keyword.get(:partials, %{}) |> Map.keys() |> Enum.map(&to_string/1)
    {template, Braces.Handlebars.Compiler.env(helpers, partials)}
  end

  @doc """
  Compiles `{template, env}` pairs into one module, as `~HBS` does: a map of each to
  `{:compiled, render}`, `{:compile_error, description}` or `:parse_error`.
  """
  def compile_all(keys) do
    module = Module.concat(__MODULE__, "Compiled#{System.unique_integer([:positive])}")

    {defs, results} =
      keys
      |> Enum.with_index()
      |> Enum.map_reduce(%{}, fn {{template, env} = key, index}, results ->
        name = :"template_#{index}"

        with {:ok, ast} <- Braces.Handlebars.parse(template),
             {:ok, {args, body}} <- Braces.Handlebars.Compiler.compile(ast, env) do
          defn = quote do: def(unquote(name)(unquote_splicing(args)), do: unquote(body))
          {defn, Map.put(results, key, {:compiled, name})}
        else
          {:error, %Braces.Handlebars.ParseError{}} ->
            {[], Map.put(results, key, :parse_error)}

          {:error, description, _loc} ->
            {[], Map.put(results, key, {:compile_error, description})}
        end
      end)

    Code.compile_quoted(
      quote(do: defmodule(unquote(module), do: unquote({:__block__, [], defs})))
    )

    Map.new(results, fn
      {key, {:compiled, name}} -> {key, {:compiled, Function.capture(module, name, 2)}}
      other -> other
    end)
  end

  @doc """
  Renders a function compiled from `source` with `Braces.Handlebars.Renderer`, with `render/3`'s
  options and results, as a string.
  """
  def render_compiled(render, source, data, opts) do
    opts =
      Keyword.validate!(opts,
        strict: false,
        no_escape: false,
        data: nil,
        helpers: nil,
        partials: nil
      )

    case Braces.Handlebars.Renderer.render(render, data, [source: source] ++ opts) do
      {:ok, iodata} ->
        {:ok, IO.iodata_to_binary(iodata)}

      {:error, description, loc, {partial, source}} ->
        {:error,
         Braces.Handlebars.RenderError.exception(
           description: description,
           loc: loc,
           source: source,
           partial: partial
         )}
    end
  end

  defp comparable({:error, %Braces.Handlebars.RenderError{} = error}),
    do: {:error, error.description, error.line, error.column, error.message}

  defp comparable(result), do: result

  defp js_case({template, data, opts}) do
    opts =
      Keyword.update(opts, :helpers, %{}, &Map.new(&1, fn {name, {js, _ex}} -> {name, js} end))

    {template, data, [text_joins: true, handlebars_parser: true] ++ opts}
  end

  defp with_opts({template, data}), do: {template, data, []}
  defp with_opts({_template, _data, _opts} = render), do: render

  defp render(template, data, opts), do: render_elixir(template, data, elixir_opts(opts))

  defp render_elixir(template, data, opts) do
    with {:ok, template} <- Braces.Handlebars.compile(template) do
      Braces.Handlebars.render_to_string(template, data, opts)
    end
  end

  defp elixir_opts(opts), do: Keyword.update(opts, :helpers, %{}, &elixir_helpers/1)

  defp elixir_helpers(helpers) do
    {modules, functions} =
      helpers
      |> Enum.map(fn {name, {_js, helper}} -> {name, helper} end)
      |> Enum.split_with(fn {_name, helper} -> is_atom(helper) end)

    [Map.new(functions) | Enum.map(modules, &elem(&1, 1))]
  end
end
