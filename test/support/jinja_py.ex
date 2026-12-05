defmodule Braces.JinjaPy do
  @moduledoc """
  Renders Jinja with Jinja itself, the Jinja2 pinned in test/python/requirements.txt, with a
  default Environment. Install it with
  `uv venv test/python/.venv && uv pip install --python test/python/.venv -r test/python/requirements.txt`.

  A case is `{template, data}` or `{template, data, templates}`, where `templates` maps names
  to the sources `{% extends %}` and `{% include %}` load.
  """

  @script Path.expand("../python/jinja.py", __DIR__)
  @python Path.expand("../python/.venv/bin/python", __DIR__)

  def render_many([]), do: []

  def render_many(cases) do
    unless File.exists?(@python) do
      raise "Jinja isn't installed: run `uv venv test/python/.venv && " <>
              "uv pip install --python test/python/.venv -r test/python/requirements.txt`"
    end

    name = "jinja_py_#{System.pid()}_#{System.unique_integer([:positive])}.json"
    path = Path.join(System.tmp_dir!(), name)

    cases =
      Enum.map(cases, fn
        {template, data} -> %{template: template, data: data}
        {template, data, templates} -> %{template: template, data: data, templates: templates}
      end)

    File.write!(path, JSON.encode!(cases), [:exclusive])

    try do
      {output, 0} = System.cmd(@python, ["-I", @script, path])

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

  def render(template, data, templates \\ %{}),
    do: hd(render_many([{template, data, templates}]))
end
