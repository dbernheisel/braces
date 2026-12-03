defmodule Handlebars.RenderCase do
  @moduledoc """
  Checks that `Handlebars.render/3` renders as Handlebars.js does.
  """

  import ExUnit.Assertions

  alias Handlebars.HandlebarsJS

  @doc """
  Takes `{template, data}` or `{template, data, opts}` cases. Each must render to the same text
  as in Handlebars.js, or fail in both. Handlebars.js renders the AST of @handlebars/parser, the
  parser `Handlebars.parse/2` ports, and joins outputs as text (see test/js/render.js). When both
  fail to render, Handlebars.js's message must start with the `RenderError`'s description,
  except where Handlebars.js reports a JavaScript `TypeError` from its generated code.
  """
  def assert_renders_like_js(cases) do
    cases = Enum.map(cases, &with_opts/1)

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
