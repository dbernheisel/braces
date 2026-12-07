defmodule Braces.LiquidJS do
  @moduledoc """
  Renders Liquid with LiquidJS, the liquidjs package pinned in test/js/package.json, with its
  default options in UTC. Install it with `npm ci --prefix test/js`.

  A case is `{template, data}` or `{template, data, opts}`, where `opts` takes `filters:`, a
  map of filter names to JavaScript function sources (see test/js/liquid.js), and
  `templates:`, a map of names to the sources layouts and includes load.
  """

  @script Path.expand("../js/liquid.js", __DIR__)
  @modules Path.expand("../js/node_modules/liquidjs", __DIR__)

  def render_many([]), do: []

  def render_many(cases) do
    unless File.dir?(@modules) and System.find_executable("node") do
      raise "LiquidJS isn't installed: run `npm ci --prefix test/js` with Node.js on the PATH"
    end

    name = "liquid_js_#{System.pid()}_#{System.unique_integer([:positive])}.json"
    path = Path.join(System.tmp_dir!(), name)
    File.write!(path, JSON.encode!(Enum.map(cases, &encode_case/1)), [:exclusive])

    try do
      {output, 0} = System.cmd("node", [@script, path], env: [{"TZ", "UTC"}])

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

  def render(template, data, opts \\ []), do: hd(render_many([{template, data, opts}]))

  defp encode_case({template, data}), do: encode_case({template, data, []})

  defp encode_case({template, data, opts}),
    do: %{
      template: template,
      data: data,
      options: %{
        operators: opts[:operators],
        filters: Map.new(opts[:filters] || %{}),
        templates: if(opts[:templates], do: Map.new(opts[:templates]))
      }
    }
end
