defmodule Braces.Handlebars.Compiler do
  @moduledoc false

  # Turns a template's AST into Elixir code that renders it, for `~HBS` and
  # `embed_templates`. The code calls the same functions of `Braces.Handlebars.Renderer` that its
  # interpreter calls, with what the AST decides worked out here: which tags call helpers,
  # where each path starts, and the atom of each path segment. The helpers and partials of
  # `use Braces.Handlebars` are known here, so calling one that isn't defined is a compile error.

  alias Braces.Handlebars.{AST, Renderer}

  @scope Macro.var(:scope, __MODULE__)
  @state Macro.var(:state, __MODULE__)

  @doc """
  What a template compiles against: `helpers`, each name's arities; `partials`, the
  names of the partials it may call, or `:any` to leave them unchecked; and `module`, quoted
  `{helpers, partials}` that the compiled template renders with, or `nil` to render with those
  given to `Braces.Handlebars.Renderer.render/3`.
  """
  def env(helpers \\ %{}, partials \\ [], module \\ nil) do
    %{
      helpers: Map.new(helpers, fn {name, helper} -> {name, arities(helper)} end),
      partials: if(partials == :any, do: :any, else: MapSet.new(partials)),
      module: module
    }
  end

  defp arities(fun) when is_function(fun), do: [elem(Function.info(fun, :arity), 1)]

  defp arities({module, function}),
    do: for({^function, arity} <- module.__info__(:functions), do: arity)

  @doc """
  Parses and compiles `source`, giving its AST and `{args, body}`. A template that doesn't parse
  or can't render whatever its data raises a `CompileError` in `file`, at the line
  `line.(template_line)`, with the template's line and a caret under the error.
  """
  def compile!(source, file, line, env \\ env()) do
    with {:ok, ast} <- Braces.Handlebars.parse(source),
         {:ok, function} <- compile(ast, env) do
      {ast, function}
    else
      {:error, %Braces.Handlebars.ParseError{} = error} ->
        compile_error!(error, file, line)

      {:error, description, loc} ->
        compile_error!(source, description, loc, file, line)
    end
  end

  @doc """
  Raises a `CompileError` for an error at `loc` in `source`, as `compile!/4` does.
  """
  def compile_error!(source, description, loc, file, line) do
    [description: description, loc: loc, source: source]
    |> Braces.Handlebars.RenderError.exception()
    |> compile_error!(file, line)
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
  def compile(%AST.Program{} = program, env \\ env()) do
    with :ok <- Renderer.check(program),
         :ok <- check(program, env),
         :ok <- check_partials(program, env) do
      {:ok, program |> function([], [], env) |> with_module(env.module)}
    end
  end

  defp with_module({args, body}, nil), do: {args, body}

  defp with_module({_args, body}, {helpers, partials}) do
    body =
      quote do
        {unquote(arg(@scope, body)), unquote(arg(@state, body))} =
          Renderer.with_module(
            unquote(@scope),
            unquote(@state),
            unquote(helpers),
            unquote(partials)
          )

        unquote(body)
      end

    {[@scope, @state], body}
  end

  defp function(program, outer, params, env) do
    statements = Enum.flat_map(program.body, &statement(&1, params, env))
    body = register_inline(program, outer, params, env, statements)
    {[arg(@scope, body), arg(@state, body)], body}
  end

  defp register_inline(program, outer, params, env, statements) do
    inlines = inlines(program, outer, params, env)

    if inlines == [] or not uses?(statements, @scope) do
      statements
    else
      quote do
        unquote(@scope) =
          Renderer.register_inline(unquote(inlines), unquote(@scope), unquote(@scope).outer)

        unquote(statements)
      end
    end
  end

  defp inlines(program, outer, params, env) do
    for {name, inline} <- Renderer.inline_decorators(program),
        do: quote(do: {unquote(value(name, params, env)), unquote(block(inline, outer, env))})
  end

  defp arg({name, meta, context} = var, body),
    do: if(uses?(body, var), do: var, else: {:"_#{name}", meta, context})

  defp uses?(body, var) do
    {_body, used?} =
      Macro.prewalk(body, false, fn node, used? -> {node, used? or node == var} end)

    used?
  end

  defp block(:noop, _params, _env), do: :noop
  defp block(nil, _params, _env), do: :noop

  defp block(%AST.Program{block_params: names} = program, params, env) do
    {args, body} = function(program, params, [{names || [], nil} | params], env)
    quote do: {unquote(names || []), fn unquote_splicing(args) -> unquote(body) end}
  end

  defp statement(%AST.ContentStatement{value: value}, _params, _env), do: [value]
  defp statement(%AST.CommentStatement{}, _params, _env), do: []

  defp statement(%struct{}, _params, _env) when struct in [AST.Decorator, AST.DecoratorBlock],
    do: []

  defp statement(%AST.MustacheStatement{} = mustache, params, env) do
    value = expression(mustache, params, env)
    [quote(do: Renderer.write(unquote(value), unquote(mustache.escaped), unquote(@state)))]
  end

  defp statement(%AST.BlockStatement{} = block, params, env) do
    block = Renderer.literal_path(block)

    blocks =
      quote do
        %{
          fn: unquote(block(block.program, params, env)),
          inverse: unquote(block(block.inverse, params, env))
        }
      end

    result =
      case Renderer.classify(block, params) do
        :helper -> helper(block, params, env, blocks)
        :ambiguous -> ambiguous(block, params, env, blocks)
        :simple -> block_value(path(block.path, params, true), block, blocks)
      end

    [quote(do: Renderer.append(unquote(result)))]
  end

  defp statement(%AST.PartialStatement{} = partial, params, env) do
    args = Enum.map(partial.params, &value(&1, params, env))
    hash = partial.hash && hash(partial.hash, params, env)

    call =
      if Renderer.partial_block_name?(partial.name) do
        quote do
          Renderer.partial_block_content(
            unquote(args),
            unquote(hash),
            unquote(partial.indent),
            unquote(loc(partial)),
            unquote(@scope),
            unquote(@state)
          )
        end
      else
        quote do
          Renderer.partial(
            unquote(partial_name(partial, params, env)),
            unquote(args),
            unquote(hash),
            unquote(partial.indent),
            unquote(loc(partial)),
            unquote(@scope),
            unquote(@state)
          )
        end
      end

    [call]
  end

  defp statement(%AST.PartialBlockStatement{} = partial, params, env) do
    hash = partial.hash && hash(partial.hash, params, env)

    inlines =
      for {name, inline} <- Renderer.inline_decorators(partial.program),
          do: quote(do: {unquote(value(name, params, env)), unquote(block(inline, params, env))})

    [
      quote do
        Renderer.partial_block(
          unquote(partial_name(partial, params, env)),
          unquote(Enum.map(partial.params, &value(&1, params, env))),
          unquote(hash),
          unquote(block(partial.program, params, env)),
          unquote(inlines),
          unquote(@scope),
          unquote(@state)
        )
      end
    ]
  end

  defp expression(node, params, env) do
    node = Renderer.literal_path(node)

    case Renderer.classify(node, params) do
      :helper -> helper(node, params, env, nil)
      :ambiguous -> ambiguous(node, params, env, nil)
      :simple -> path(node.path, params, true)
    end
  end

  defp ambiguous(node, params, env, blocks) do
    name = hd(node.path.parts)

    if Renderer.custom_helper?(env.helpers, name) do
      custom_helper(name, [], Macro.escape(%{}), node, blocks)
    else
      value = path(node.path, params, true)

      value =
        if Map.has_key?(env.helpers, "helperMissing") do
          quote do
            Renderer.missing_value(
              unquote(value),
              unquote(name),
              unquote(loc(node)),
              unquote(@scope),
              unquote(@state),
              unquote(blocks)
            )
          end
        else
          value
        end

      if blocks, do: block_value(value, node, blocks), else: value
    end
  end

  defp block_value(value, node, blocks) do
    quote do
      Renderer.block_value(
        unquote(value),
        unquote(node.path.original),
        unquote(loc(node)),
        unquote(@scope),
        unquote(@state),
        unquote(blocks)
      )
    end
  end

  defp helper(node, params, env, blocks) do
    args = Enum.map(node.params, &value(&1, params, env))
    hash = hash(node.hash, params, env)
    name = List.first(node.path.parts)
    custom = Renderer.helper_name(node.path)

    cond do
      Renderer.custom_helper?(env.helpers, custom) ->
        custom_helper(custom, args, hash, node, blocks)

      Renderer.known_helper?(name) ->
        quote do
          Renderer.builtin(
            unquote(name),
            unquote(args),
            Renderer.options(unquote(loc(node)), unquote(@scope), unquote(hash), unquote(blocks)),
            unquote(@scope),
            unquote(@state)
          )
        end

      true ->
        quote do
          Renderer.unknown_helper(
            unquote(args),
            unquote(hash),
            fn -> unquote(path(node.path, params, true)) end,
            unquote(node.path.original),
            unquote(loc(node)),
            unquote(@scope),
            unquote(@state),
            unquote(blocks)
          )
        end
    end
  end

  defp custom_helper(name, args, hash, node, blocks) do
    quote do
      Renderer.custom_helper(
        unquote(name),
        unquote(args),
        unquote(hash),
        unquote(loc(node)),
        unquote(@scope),
        unquote(@state),
        unquote(blocks)
      )
    end
  end

  defp partial_name(%{name: %AST.SubExpression{} = name}, params, env),
    do: quote(do: Renderer.dynamic_partial_name(unquote(expression(name, params, env))))

  defp partial_name(%{name: %AST.PathExpression{original: original}}, _params, _env),
    do: original

  defp partial_name(%{name: literal}, _params, _env), do: Renderer.literal_original(literal)

  defp value(%AST.PathExpression{} = path, params, _env), do: path(path, params, false)
  defp value(%AST.SubExpression{} = sexpr, params, env), do: expression(sexpr, params, env)

  defp value(%struct{value: value}, _params, _env)
       when struct in [AST.StringLiteral, AST.NumberLiteral, AST.BooleanLiteral],
       do: Macro.escape(value)

  defp value(%struct{}, _params, _env) when struct in [AST.NullLiteral, AST.UndefinedLiteral],
    do: nil

  defp hash(nil, _params, _env), do: Macro.escape(%{})

  defp hash(%AST.Hash{pairs: pairs}, params, env) do
    pairs = Enum.map(pairs, &{&1.key, value(&1.value, params, env)})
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

  @doc """
  The partials a template calls by a name written in it, `{name, loc}`, that aren't its own
  `{{#*inline}}` partials or `@partial-block`, and aren't in `known`.
  """
  def unknown_partials(%AST.Program{} = program, known) do
    known = MapSet.union(MapSet.new(known), MapSet.new(inline_names(program)))

    for %AST.PartialStatement{name: name} = partial <- Renderer.nodes(program),
        not Renderer.partial_block_name?(name),
        static_name <- List.wrap(static_partial_name(name)),
        not MapSet.member?(known, static_name),
        do: {static_name, partial.loc}
  end

  @doc """
  The names of the `{{#*inline}}` partials a template defines with a literal name.
  """
  def inline_names(%AST.Program{} = program) do
    for %AST.DecoratorBlock{path: %AST.PathExpression{original: "inline"}} = decorator <-
          Renderer.nodes(program),
        name <- List.wrap(static_partial_name(hd(decorator.params))),
        do: name
  end

  defp static_partial_name(%AST.PathExpression{original: original}), do: original
  defp static_partial_name(%AST.SubExpression{}), do: nil
  defp static_partial_name(literal), do: Renderer.literal_original(literal)

  defp check_partials(_program, %{partials: :any}), do: :ok

  defp check_partials(program, env) do
    case unknown_partials(program, env.partials) do
      [] -> :ok
      [{name, loc} | _rest] -> {:error, "The partial #{name} could not be found", loc}
    end
  end

  defp check(program, env) do
    case check_program(program, [], [], env) do
      nil -> :ok
      error -> error
    end
  end

  defp check_program(%AST.Program{body: body}, outer, params, env),
    do: Enum.find_value(body, &check_statement(&1, outer, params, env))

  defp check_statement(%AST.BlockStatement{} = block, _outer, params, env) do
    block = Renderer.literal_path(block)

    with nil <- check_values([block.path | block.params] ++ hash_values(block.hash), params, env),
         nil <- helper_error(block, params, true, env),
         nil <- check_block(block.program, params, env) do
      check_block(block.inverse, params, env)
    end
  end

  defp check_statement(%AST.MustacheStatement{} = mustache, _outer, params, env) do
    mustache = Renderer.literal_path(mustache)

    with nil <- check_values(mustache.params ++ hash_values(mustache.hash), params, env),
         do: helper_error(mustache, params, false, env)
  end

  defp check_statement(%struct{} = partial, _outer, params, env)
       when struct in [AST.PartialStatement, AST.PartialBlockStatement] do
    values = [partial.name | partial.params] ++ hash_values(partial.hash)

    with nil <- check_values(values, params, env),
         do: check_block(Map.get(partial, :program), params, env)
  end

  defp check_statement(%AST.DecoratorBlock{} = decorator, outer, params, env) do
    with nil <- check_values(decorator.params, params, env),
         do: check_block(decorator.program, outer, env)
  end

  defp check_statement(_statement, _outer, _params, _env), do: nil

  defp check_block(nil, _params, _env), do: nil

  defp check_block(%AST.Program{block_params: names} = program, params, env),
    do: check_program(program, params, [{names || [], nil} | params], env)

  defp check_values(values, params, env) do
    Enum.find_value(values, fn
      %AST.SubExpression{} = sexpr ->
        sexpr = Renderer.literal_path(sexpr)

        with nil <- check_values(sexpr.params ++ hash_values(sexpr.hash), params, env),
             do: helper_error(sexpr, params, false, env)

      _value ->
        nil
    end)
  end

  defp hash_values(nil), do: []
  defp hash_values(%AST.Hash{pairs: pairs}), do: Enum.map(pairs, & &1.value)

  defp helper_error(
         %{path: %AST.PathExpression{parts: [name | _]} = path} = node,
         params,
         block?,
         env
       ) do
    kind = Renderer.classify(node, params)
    custom = if kind == :helper, do: Renderer.helper_name(path), else: name
    custom? = Renderer.custom_helper?(env.helpers, custom)

    cond do
      custom? and kind in [:helper, :ambiguous] ->
        arity_error(custom, length(node.params), Map.fetch!(env.helpers, custom), node.loc)

      kind != :helper ->
        nil

      Renderer.known_helper?(name) ->
        builtin_usage(name, length(node.params), block?, node.loc)

      Map.has_key?(env.helpers, "helperMissing") ->
        nil

      true ->
        {:error, ~s(Missing helper: "#{path.original}"), node.loc}
    end
  end

  defp helper_error(_node, _params, _block?, _env), do: nil

  defp arity_error(name, count, arities, loc) do
    if (count + 1) in arities,
      do: nil,
      else: {:error, ~s(Helper "#{name}" can't take #{count} arguments), loc}
  end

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
