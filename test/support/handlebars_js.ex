defmodule Handlebars.HandlebarsJS do
  @moduledoc """
  Renders templates with Handlebars.js, the handlebars package pinned in test/js/package.json.
  Install it with `npm ci --prefix test/js`.

  A case is `{template, data}` or `{template, data, opts}`, where `opts` takes `strict`,
  `no_escape` and `data` as `Handlebars.render/3` does, `text_joins: true` to join a block's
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

    path =
      Path.join(System.tmp_dir!(), "handlebars_js_#{System.unique_integer([:positive])}.json")

    File.write!(
      path,
      JSON.encode!(Enum.map(cases, &encode_case/1))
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

  defp encode_case({template, data}), do: encode_case({template, data, []})

  defp encode_case({template, data, opts}) do
    compile =
      Map.new(
        for {key, js_key} <- [strict: "strict", no_escape: "noEscape"],
            Keyword.has_key?(opts, key),
            do: {js_key, opts[key]}
      )

    runtime = if Keyword.has_key?(opts, :data), do: %{"data" => opts[:data]}, else: %{}

    options = %{
      compile: compile,
      runtime: runtime,
      textJoins: Keyword.get(opts, :text_joins, false),
      handlebarsParser: Keyword.get(opts, :handlebars_parser, false)
    }

    %{template: template, data: data, options: options}
  end

  @doc """
  Whether JSON decoded with `object_finish: &{{:object, Enum.reverse(&1)}, &2}` has an object
  whose keys, other than array indexes, aren't in sorted order. Handlebars.js's `#each` walks
  such an object in that order, and `Handlebars.render/3` in sorted order.
  """
  def keys_unsorted?({:object, pairs}) do
    keys = for {key, _value} <- pairs, not match?({_index, ""}, Integer.parse(key)), do: key
    keys != Enum.sort(keys) or Enum.any?(pairs, fn {_key, value} -> keys_unsorted?(value) end)
  end

  def keys_unsorted?(list) when is_list(list), do: Enum.any?(list, &keys_unsorted?/1)
  def keys_unsorted?(_value), do: false
end
