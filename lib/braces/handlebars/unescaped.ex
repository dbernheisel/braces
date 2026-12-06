defmodule Braces.Handlebars.Unescaped do
  @moduledoc false

  alias Braces.Handlebars.Renderer
  alias Braces.IR

  # Built-in block helpers that only render their blocks, which escape their own outputs.
  @renders_blocks ~w(if unless each with log)

  def find(%Braces.Template{language: :handlebars, template: ir}, opts), do: find(ir, opts)

  def find(%IR{language: :handlebars} = program, opts) do
    opts = Keyword.validate!(opts, helpers: nil, no_escape: false)
    settings = %{helpers: Renderer.helpers(opts[:helpers]), no_escape: opts[:no_escape]}

    program
    |> walk(settings, [])
    |> Enum.sort_by(&{&1.line, &1.column})
  end

  defp walk(%{body: body}, helpers, acc),
    do: Enum.reduce(body, acc, &walk(&1, helpers, &2))

  defp walk(
         {:output, %{original: {:handlebars_path, _}, path: path} = call, escape},
         settings,
         acc
       )
       when not escape or settings.no_escape,
       do: [unescaped(call, path, settings.helpers) | acc]

  defp walk({:output, %{path: %{} = path} = call, escape}, settings, acc)
       when (not escape or settings.no_escape) and (call.params != [] or call.hash != nil),
       do: [unescaped(call, path, settings.helpers) | acc]

  defp walk({:block_call, %{path: %{}} = call, program, inverse}, settings, acc) do
    acc = block_helper(call, settings.helpers, acc)
    acc = walk(program, settings, acc)
    walk(inverse, settings, acc)
  end

  defp walk({:block_call, _call, program, inverse}, helpers, acc),
    do: walk(inverse, helpers, walk(program, helpers, acc))

  defp walk({:partial_block_call, _call, program, _inlines}, helpers, acc),
    do: walk(program, helpers, acc)

  defp walk({:inline_partials, inlines}, helpers, acc),
    do:
      Enum.reduce(inlines, acc, fn {_name, program, _loc}, acc -> walk(program, helpers, acc) end)

  defp walk(_node, _helpers, acc), do: acc

  defp unescaped(mustache, path, helpers) do
    name = Renderer.helper_name(path)
    call? = mustache.params != [] or mustache.hash != nil or (name && custom?(helpers, name))

    description =
      if call?,
        do: ~s(The value of the helper "#{name || path.original}" is written without escaping),
        else: ~s("#{path.original}" is written without escaping)

    entry(:unescaped, path.original, description, mustache.loc)
  end

  # What a block helper returns is written without escaping, as in Handlebars.js.
  defp block_helper(%{path: path} = block, helpers, acc) do
    name = Renderer.helper_name(path)
    call? = block.params != [] or block.hash != nil

    cond do
      name && custom?(helpers, name) ->
        [block_entry(name, block) | acc]

      name == "lookup" ->
        [block_entry(name, block) | acc]

      name in @renders_blocks ->
        acc

      call? and is_map_key(helpers, "helperMissing") ->
        [block_entry("helperMissing", block) | acc]

      not call? and is_map_key(helpers, "blockHelperMissing") ->
        [block_entry("blockHelperMissing", block) | acc]

      true ->
        acc
    end
  end

  defp block_entry(name, block) do
    description = ~s(The block helper "#{name}" returns a value that is written without escaping)
    entry(:block_helper, name, description, block.loc)
  end

  defp custom?(helpers, name), do: Renderer.custom_helper?(helpers, name)

  defp entry(kind, name, description, loc) do
    {line, column} =
      case loc do
        %{start: %{line: line, column: column}} -> {line, column}
        _no_loc -> {nil, nil}
      end

    %{kind: kind, name: name, description: description, line: line, column: column}
  end
end
