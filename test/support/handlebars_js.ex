defmodule Braces.HandlebarsJS do
  @moduledoc """
  Renders templates with Handlebars.js, the handlebars package pinned in test/js/package.json.
  Install it with `npm ci --prefix test/js`.

  A case is `{template, data}` or `{template, data, opts}`, where `data` may hold objects as
  lists of `{key, value}` pairs, as `Braces.Handlebars.decode_json/1` gives, and `opts` takes `strict`,
  `no_escape`, `data` and `partials` as `Braces.Handlebars.render/3` does, `helpers` as names to
  JavaScript function sources, `text_joins: true` to join a block's
  outputs as text, and `handlebars_parser: true` to render the AST @handlebars/parser gives
  (see test/js/render.js).
  """

  @script Path.expand("../js/render.js", __DIR__)
  @modules Path.expand("../js/node_modules/handlebars", __DIR__)

  def render_many([]), do: []

  def render_many(cases) do
    unless File.dir?(@modules) and System.find_executable("node") do
      raise "Handlebars.js isn't installed: run `npm ci --prefix test/js` with Node.js on the PATH"
    end

    name = "handlebars_js_#{System.pid()}_#{System.unique_integer([:positive])}.json"
    path = Path.join(System.tmp_dir!(), name)

    File.write!(path, JSON.encode!(Enum.map(cases, &encode_case/1), &encode/2), [:exclusive])

    try do
      {output, 0} = System.cmd("node", [@script, path])

      for result <- JSON.decode!(output) do
        case result do
          %{"output" => output} -> {:ok, output}
          %{"error" => error} -> {:error, error}
        end
      end
    after
      File.rm(path)
    end
  end

  defp encode_case({template, data}), do: encode_case({template, data, []})

  defp encode_case({template, data, opts}) do
    compile =
      Map.new(
        for {key, js_key} <- [strict: "strict", no_escape: "noEscape"],
            Keyword.has_key?(opts, key),
            do: {js_key, opts[key]}
      )

    runtime = if Keyword.has_key?(opts, :data), do: %{"data" => opts[:data]}, else: %{}

    options =
      Map.merge(
        %{
          compile: compile,
          runtime: runtime,
          textJoins: Keyword.get(opts, :text_joins, false),
          handlebarsParser: Keyword.get(opts, :braces_parser, false)
        },
        Map.new(Keyword.take(opts, [:partials, :helpers]))
      )

    %{template: template, data: data, options: options}
  end

  defp encode([{key, _value} | _rest] = pairs, encoder) when is_binary(key),
    do: :json.encode_key_value_list(pairs, encoder)

  defp encode(term, encoder), do: JSON.protocol_encode(term, encoder)
end
