defmodule Handlebars.HandlebarsJS do
  @moduledoc """
  Renders templates with Handlebars.js, the handlebars package pinned in test/js/package.json.
  Install it with `npm ci --prefix test/js`.
  """

  @script Path.expand("../js/render.js", __DIR__)
  @modules Path.expand("../js/node_modules/handlebars", __DIR__)

  def render_many([]), do: []

  def render_many(cases) do
    unless File.dir?(@modules) and System.find_executable("node") do
      raise "Handlebars.js isn't installed: run `npm ci --prefix test/js` with Node.js on the PATH"
    end

    path =
      Path.join(System.tmp_dir!(), "handlebars_js_#{System.unique_integer([:positive])}.json")

    File.write!(
      path,
      JSON.encode!(Enum.map(cases, fn {template, data} -> %{template: template, data: data} end))
    )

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
end
