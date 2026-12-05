defmodule Braces.Handlebars.Unescaped do
  @moduledoc false

  alias Braces.Handlebars.{AST, Renderer}

  # Built-in block helpers that only render their blocks, which escape their own outputs.
  @renders_blocks ~w(if unless each with log)

  def find(%Braces.Handlebars.Template{ast: ast}, opts), do: find(ast, opts)

  def find(%AST.Program{} = program, opts) do
    opts = Keyword.validate!(opts, helpers: nil)
    helpers = Renderer.helpers(opts[:helpers])

    program
    |> walk(helpers, [])
    |> Enum.sort_by(&{&1.line, &1.column})
  end

  defp walk(%AST.Program{body: body}, helpers, acc),
    do: Enum.reduce(body, acc, &walk(&1, helpers, &2))

  defp walk(%AST.MustacheStatement{escaped: false} = mustache, helpers, acc) do
    case mustache do
      # Text written in the template, such as {{{"<br>"}}}.
      %{path: %struct{}, params: [], hash: nil} when struct != AST.PathExpression ->
        acc

      mustache ->
        [unescaped(mustache, Renderer.literal_path(mustache).path, helpers) | acc]
    end
  end

  defp walk(%AST.BlockStatement{} = block, helpers, acc) do
    block = Renderer.literal_path(block)
    acc = block_helper(block, helpers, acc)
    acc = if block.program, do: walk(block.program, helpers, acc), else: acc
    if block.inverse, do: walk(block.inverse, helpers, acc), else: acc
  end

  defp walk(%struct{program: %AST.Program{} = program}, helpers, acc)
       when struct in [AST.DecoratorBlock, AST.PartialBlockStatement],
       do: walk(program, helpers, acc)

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
