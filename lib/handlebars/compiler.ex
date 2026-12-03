defmodule Handlebars.Compiler do
  @moduledoc false

  # Turns a template's AST into Elixir code that renders it, for `~HANDLEBARS` and
  # `embed_templates`. The code calls the same functions of `Handlebars.Renderer` that its
  # interpreter calls, with what the AST decides worked out here: which tags call helpers,
  # where each path starts, and the atom of each path segment.

  alias Handlebars.{AST, Renderer}

  @scope Macro.var(:scope, __MODULE__)
  @state Macro.var(:state, __MODULE__)

  @doc """
  Parses and compiles `source`, giving its AST and `{args, body}`. A template that doesn't parse
  or can't render whatever its data raises a `CompileError` in `file`, at the line
  `line.(template_line)`, with the template's line and a caret under the error.
  """
  def compile!(source, file, line) do
    with {:ok, ast} <- Handlebars.parse(source),
         {:ok, function} <- compile(ast) do
      {ast, function}
    else
      {:error, %Handlebars.ParseError{} = error} ->
        compile_error!(error, file, line)

      {:error, description, loc} ->
        [description: description, loc: loc, source: source]
        |> Handlebars.RenderError.exception()
        |> compile_error!(file, line)
    end
  end

  defp compile_error!(error, file, line) do
    raise CompileError,
      file: file,
      line: line.(error.line || 1),
      description: "Handlebars template error: " <> error.message
  end

  @doc """
  Returns `{:ok, {args, body}}`, the arguments and body of a function of the render scope and
  state, or `{:error, description, loc}` for a template that can't render whatever its data.
  """
  def compile(%AST.Program{} = program) do
    with :ok <- Renderer.check(program),
         :ok <- check_builtins(program, []) do
      {:ok, function(program, [])}
    end
  end

  defp function(program, params) do
    body = Enum.flat_map(program.body, &statement(&1, params))
    {[arg(@scope, body), arg(@state, body)], body}
  end

  defp arg({name, meta, context} = var, body) do
    used? = Macro.prewalk(body, false, fn node, used? -> {node, used? or node == var} end)
    if elem(used?, 1), do: var, else: {:"_#{name}", meta, context}
  end

  defp block(nil, _params), do: :noop

  defp block(%AST.Program{block_params: names} = program, params) do
    {args, body} = function(program, [{names || [], nil} | params])
    quote do: {unquote(names || []), fn unquote_splicing(args) -> unquote(body) end}
  end

  defp statement(%AST.ContentStatement{value: value}, _params), do: [value]
  defp statement(%AST.CommentStatement{}, _params), do: []

  defp statement(%AST.MustacheStatement{} = mustache, params) do
    value = expression(mustache, params)
    [quote(do: Renderer.write(unquote(value), unquote(mustache.escaped), unquote(@state)))]
  end

  defp statement(%AST.BlockStatement{} = block, params) do
    block = Renderer.literal_path(block)

    blocks =
      quote do
        %{
          fn: unquote(block(block.program, params)),
          inverse: unquote(block(block.inverse, params))
        }
      end

    result =
      case Renderer.classify(block, params) do
        :helper ->
          helper(block, params, blocks)

        _simple_or_ambiguous ->
          quote do
            Renderer.section(
              unquote(path(block.path, params, true)),
              Renderer.options(unquote(loc(block)), unquote(@scope), %{}, unquote(blocks)),
              unquote(@scope),
              unquote(@state)
            )
          end
      end

    [quote(do: Renderer.append(unquote(result)))]
  end

  defp statement(%AST.PartialStatement{} = partial, params),
    do: [
      quote(
        do:
          Renderer.missing_partial(unquote(partial_name(partial, params)), unquote(loc(partial)))
      )
    ]

  defp statement(%AST.PartialBlockStatement{} = partial, params) do
    hash = if partial.hash, do: hash(partial.hash, params)

    [
      quote do
        Renderer.partial_block(
          unquote(partial_name(partial, params)),
          unquote(Enum.map(partial.params, &value(&1, params))),
          unquote(hash),
          unquote(block(partial.program, params)),
          unquote(@scope),
          unquote(@state)
        )
      end
    ]
  end

  defp expression(node, params) do
    node = Renderer.literal_path(node)

    case Renderer.classify(node, params) do
      :helper -> helper(node, params, nil)
      _simple_or_ambiguous -> path(node.path, params, true)
    end
  end

  defp helper(node, params, blocks) do
    args = Enum.map(node.params, &value(&1, params))
    hash = hash(node.hash, params)
    name = List.first(node.path.parts)

    if Renderer.known_helper?(name) do
      quote do
        Renderer.builtin(
          unquote(name),
          unquote(args),
          Renderer.options(unquote(loc(node)), unquote(@scope), unquote(hash), unquote(blocks)),
          unquote(@scope),
          unquote(@state)
        )
      end
    else
      quote do
        Renderer.unknown_helper(
          unquote(args),
          unquote(hash),
          fn -> unquote(path(node.path, params, true)) end,
          unquote(node.path.original),
          unquote(loc(node)),
          unquote(@state)
        )
      end
    end
  end

  defp partial_name(%{name: %AST.SubExpression{} = name}, params),
    do: quote(do: Renderer.dynamic_partial_name(unquote(expression(name, params))))

  defp partial_name(%{name: %AST.PathExpression{original: original}}, _params), do: original
  defp partial_name(%{name: literal}, _params), do: Renderer.literal_original(literal)

  defp value(%AST.PathExpression{} = path, params), do: path(path, params, false)
  defp value(%AST.SubExpression{} = sexpr, params), do: expression(sexpr, params)

  defp value(%struct{value: value}, _params)
       when struct in [AST.StringLiteral, AST.NumberLiteral, AST.BooleanLiteral],
       do: Macro.escape(value)

  defp value(%struct{}, _params) when struct in [AST.NullLiteral, AST.UndefinedLiteral], do: nil

  defp hash(nil, _params), do: Macro.escape(%{})

  defp hash(%AST.Hash{pairs: pairs}, params) do
    pairs = Enum.map(pairs, &{&1.key, value(&1.value, params)})
    quote do: Map.new(unquote(pairs))
  end

  defp path(%AST.PathExpression{parts: parts, depth: depth} = path, params, strict) do
    loc = loc(path)

    case Renderer.path_kind(path, params) do
      :block_param ->
        quote do
          Renderer.block_param_path(
            unquote(hd(parts)),
            unquote(keys(tl(parts))),
            unquote(loc),
            unquote(@scope),
            unquote(@state)
          )
        end

      :this ->
        quote do: Renderer.this_path(unquote(depth), unquote(@scope))

      kind ->
        function = if kind == :data, do: :data_path, else: :context_path

        quote do
          Renderer.unquote(function)(
            unquote(depth),
            unquote(keys(parts)),
            unquote(strict),
            unquote(loc),
            unquote(@scope),
            unquote(@state)
          )
        end
    end
  end

  defp keys(parts), do: Enum.map(parts, &key/1)

  defp key(part) do
    if length(String.to_charlist(part)) > 255,
      do: part,
      else: {part, String.to_atom(part)}
  end

  defp loc(%{loc: %{start: start}}), do: Macro.escape(%{start: start})
  defp loc(_node), do: nil

  defp check_builtins(%AST.Program{body: body}, params),
    do: Enum.find_value(body, :ok, &check_builtins_in(&1, params))

  defp check_builtins_in(%AST.BlockStatement{} = block, params) do
    block = Renderer.literal_path(block)

    with nil <- builtin_error(block, params, true),
         nil <- check_values([block.path | block.params] ++ hash_values(block.hash), params),
         nil <- check_block(block.program, params) do
      check_block(block.inverse, params)
    end
  end

  defp check_builtins_in(%AST.MustacheStatement{} = mustache, params) do
    mustache = Renderer.literal_path(mustache)

    with nil <- builtin_error(mustache, params, false),
         do: check_values(mustache.params ++ hash_values(mustache.hash), params)
  end

  defp check_builtins_in(%struct{} = partial, params)
       when struct in [AST.PartialStatement, AST.PartialBlockStatement] do
    values = [partial.name | partial.params] ++ hash_values(partial.hash)

    with nil <- check_values(values, params),
         do: check_block(Map.get(partial, :program), params)
  end

  defp check_builtins_in(_statement, _params), do: nil

  defp check_block(nil, _params), do: nil

  defp check_block(%AST.Program{block_params: names} = program, params) do
    case check_builtins(program, [{names || [], nil} | params]) do
      :ok -> nil
      error -> error
    end
  end

  defp check_values(values, params) do
    Enum.find_value(values, fn
      %AST.SubExpression{} = sexpr ->
        sexpr = Renderer.literal_path(sexpr)

        with nil <- builtin_error(sexpr, params, false),
             do: check_values(sexpr.params ++ hash_values(sexpr.hash), params)

      _value ->
        nil
    end)
  end

  defp hash_values(nil), do: []
  defp hash_values(%AST.Hash{pairs: pairs}), do: Enum.map(pairs, & &1.value)

  defp builtin_error(%{path: %AST.PathExpression{parts: [name | _]}} = node, params, block?) do
    if Renderer.classify(node, params) == :helper and Renderer.known_helper?(name),
      do: builtin_usage(name, length(node.params), block?, node.loc)
  end

  defp builtin_error(_node, _params, _block?), do: nil

  defp builtin_usage(name, count, _block?, loc) when name in ~w(if unless with) and count != 1,
    do: {:error, "##{name} requires exactly one argument", loc}

  defp builtin_usage("each", 0, _block?, loc),
    do: {:error, "Must pass iterator to #each", loc}

  defp builtin_usage(name, _count, false, loc) when name in ~w(if unless with each),
    do: {:error, "##{name} needs a block: {{##{name} …}}…{{/#{name}}}", loc}

  defp builtin_usage("lookup", 0, _block?, loc),
    do: {:error, "Cannot read properties of undefined (reading 'lookupProperty')", loc}

  defp builtin_usage(name, _count, _block?, loc)
       when name in ~w(helperMissing blockHelperMissing),
       do: {:error, "Cannot read properties of undefined (reading 'call')", loc}

  defp builtin_usage(_name, _count, _block?, _loc), do: nil
end
