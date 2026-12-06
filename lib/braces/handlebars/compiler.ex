defmodule Braces.Handlebars.Compiler do
  @moduledoc false

  # Turns a template's IR into Elixir code that renders it, for `~HBS` and
  # `embed_templates`. The code calls the same functions of `Braces.Handlebars.Renderer` that its
  # interpreter calls, with what the IR decides worked out here: which tags call helpers,
  # where each path starts, and the atom of each path segment. The helpers and partials of
  # `use Braces.Handlebars` are known here, so calling one that isn't defined is a compile error.

  alias Braces.Handlebars.Renderer
  alias Braces.IR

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

  defp arities({:imports, functions}), do: functions

  defp arities({module, function}),
    do: for({^function, arity} <- module.__info__(:functions), do: arity)

  @doc """
  Parses and compiles `source`, giving its IR and `{args, body}`. A template that doesn't parse
  or can't render whatever its data raises a `CompileError` in `file`, at the line
  `line.(template_line)`, with the template's line and a caret under the error.
  """
  def compile!(source, file, line, env \\ env()) do
    with {:ok, ir} <- Braces.Handlebars.parse(source),
         {:ok, function} <- compile(ir, env) do
      {ir, function}
    else
      {:error, %Braces.ParseError{} = error} ->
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
    |> Braces.RenderError.exception()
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
  def compile(%IR{} = program, env \\ env()) do
    with :ok <- program.validation,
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
    for {name, inline, _loc} <- inline_partials(program),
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

  defp block(%{params: names} = program, params, env) do
    {args, body} = function(program, params, [{names || [], nil} | params], env)
    quote do: {unquote(names || []), fn unquote_splicing(args) -> unquote(body) end}
  end

  defp statement({:text, text}, _params, _env), do: [text]

  defp statement({:inline_partials, _inlines}, _params, _env), do: []

  defp statement({:output, call, escaped}, params, env) do
    value = expression(call, params, env)
    [quote(do: Renderer.write(unquote(value), unquote(escaped), unquote(@state)))]
  end

  defp statement({:block_call, block, program, inverse}, params, env) do
    blocks =
      quote do
        %{
          fn: unquote(block(program, params, env)),
          inverse: unquote(block(inverse, params, env))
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

  defp statement({:partial_call, partial, indent}, params, env) do
    args = Enum.map(partial.params, &value(&1, params, env))
    hash = partial.hash && hash(partial.hash, params, env)

    call =
      if partial.name == :partial_block do
        quote do
          Renderer.partial_block_content(
            unquote(args),
            unquote(hash),
            unquote(indent),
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
            unquote(indent),
            unquote(loc(partial)),
            unquote(@scope),
            unquote(@state)
          )
        end
      end

    [call]
  end

  defp statement({:partial_block_call, partial, program, inline_partials}, params, env) do
    hash = partial.hash && hash(partial.hash, params, env)

    inlines =
      for {name, inline, _loc} <- inline_partials,
          do: quote(do: {unquote(value(name, params, env)), unquote(block(inline, params, env))})

    [
      quote do
        Renderer.partial_block(
          unquote(partial_name(partial, params, env)),
          unquote(Enum.map(partial.params, &value(&1, params, env))),
          unquote(hash),
          unquote(block(program, params, env)),
          unquote(inlines),
          unquote(@scope),
          unquote(@state)
        )
      end
    ]
  end

  defp expression(node, params, env) do
    case Renderer.classify(node, params) do
      :helper -> helper(node, params, env, nil)
      :ambiguous -> ambiguous(node, params, env, nil)
      :simple -> path(node.path, params, true)
    end
  end

  defp ambiguous(node, params, env, blocks) do
    name = hd(node.path.parts)

    if ambiguous_helper?(env.helpers, name) do
      custom_helper(name, [], Macro.escape(%{}), node, blocks, env)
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

  defp ambiguous_helper?(helpers, name) do
    Renderer.custom_helper?(helpers, name) and not is_map(Map.fetch!(helpers, name))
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
        custom_helper(custom, args, hash, node, blocks, env)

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

  defp custom_helper(name, args, hash, node, blocks, env) do
    arity = length(args) + 1

    case Map.fetch!(env.helpers, name) do
      imports when is_map(imports) ->
        [target] = Map.fetch!(imports, arity)
        function = Braces.HelperImports.capture(target, arity, env.caller.module)

        quote do
          Renderer.call_custom_helper(
            unquote(function),
            unquote(name),
            unquote(args),
            unquote(hash),
            unquote(loc(node)),
            unquote(@scope),
            unquote(@state),
            unquote(blocks)
          )
        end

      _arities ->
        registered_helper(name, args, hash, node, blocks)
    end
  end

  defp registered_helper(name, args, hash, node, blocks) do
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

  defp partial_name(%{name: {:dynamic, name}}, params, env),
    do: quote(do: Renderer.dynamic_partial_name(unquote(expression(name, params, env))))

  defp partial_name(%{name: {:path, %{original: original}}}, _params, _env), do: original
  defp partial_name(%{name: {:literal, name}}, _params, _env), do: name

  defp value({:handlebars_path, path}, params, _env), do: path(path, params, false)
  defp value({:handlebars_call, call}, params, env), do: expression(call, params, env)
  defp value({:literal, value}, _params, _env), do: Macro.escape(value)
  defp value(:undefined, _params, _env), do: nil

  defp hash(nil, _params, _env), do: Macro.escape(%{})

  defp hash(pairs, params, env) do
    pairs = Enum.map(pairs, fn {key, expression} -> {key, value(expression, params, env)} end)
    quote do: Map.new(unquote(pairs))
  end

  defp path(%{parts: parts, depth: depth} = path, params, strict) do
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
  def unknown_partials(%IR{} = program, known) do
    known = MapSet.union(MapSet.new(known), MapSet.new(inline_names(program)))

    for {:partial_call, partial, _indent} <- instructions(program),
        static_name <- List.wrap(static_partial_name(partial.name)),
        not MapSet.member?(known, static_name),
        do: {static_name, partial.loc}
  end

  @doc """
  The names of the inline partials a template defines with a literal name.
  """
  def inline_names(%IR{} = program) do
    for {:inline_partials, inlines} <- instructions(program),
        {name, _body, _loc} <- inlines,
        static_name <- List.wrap(static_partial_name(name)),
        do: static_name
  end

  defp static_partial_name({:path, %{original: original}}), do: original
  defp static_partial_name({:handlebars_path, %{original: original}}), do: original
  defp static_partial_name({:literal, name}), do: Renderer.js_string(name)
  defp static_partial_name(:undefined), do: "undefined"
  defp static_partial_name(_name), do: nil

  defp inline_partials(%{body: [{:inline_partials, inlines} | _rest]}), do: inlines
  defp inline_partials(_program), do: []

  defp instructions(:noop), do: []

  defp instructions(%{body: body}) do
    Enum.flat_map(body, fn
      {:block_call, _call, program, inverse} = instruction ->
        [instruction | instructions(program) ++ instructions(inverse)]

      {:partial_block_call, _partial, program, _inlines} = instruction ->
        [instruction | instructions(program)]

      {:inline_partials, inlines} = instruction ->
        [
          instruction
          | Enum.flat_map(inlines, fn {_name, program, _loc} -> instructions(program) end)
        ]

      instruction ->
        [instruction]
    end)
  end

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

  defp check_program(%{body: body}, outer, params, env),
    do: Enum.find_value(body, &check_statement(&1, outer, params, env))

  defp check_statement({:block_call, call, program, inverse}, _outer, params, env) do
    with nil <- check_call(call, params, true, env),
         nil <- check_block(program, params, env) do
      check_block(inverse, params, env)
    end
  end

  defp check_statement({:output, call, _escape}, _outer, params, env),
    do: check_call(call, params, false, env)

  defp check_statement({:partial_call, partial, _indent}, _outer, params, env),
    do: check_partial(partial, params, env)

  defp check_statement({:partial_block_call, partial, program, _inlines}, _outer, params, env) do
    with nil <- check_partial(partial, params, env),
         do: check_block(program, params, env)
  end

  defp check_statement({:inline_partials, inlines}, outer, params, env) do
    Enum.find_value(inlines, fn {name, program, _loc} ->
      with nil <- check_value(name, params, env),
           do: check_block(program, outer, env)
    end)
  end

  defp check_statement(_statement, _outer, _params, _env), do: nil

  defp check_block(:noop, _params, _env), do: nil

  defp check_block(%{params: names} = program, params, env),
    do: check_program(program, params, [{names, nil} | params], env)

  defp check_partial(partial, params, env) do
    name =
      case partial.name do
        {:dynamic, call} -> {:handlebars_call, call}
        name -> name
      end

    check_values([name | partial.params] ++ hash_values(partial.hash), params, env)
  end

  defp check_call(call, params, block?, env) do
    with nil <- check_values(call.params ++ hash_values(call.hash), params, env),
         do: helper_error(call, params, block?, env)
  end

  defp check_values(values, params, env),
    do: Enum.find_value(values, &check_value(&1, params, env))

  defp check_value({:handlebars_call, call}, params, env),
    do: check_call(call, params, false, env)

  defp check_value(_value, _params, _env), do: nil

  defp hash_values(nil), do: []
  defp hash_values(pairs), do: Enum.map(pairs, &elem(&1, 1))

  defp helper_error(%{path: %{parts: [name | _]} = path} = node, params, block?, env) do
    kind = Renderer.classify(node, params)
    custom = if kind == :helper, do: Renderer.helper_name(path), else: name

    custom? =
      if kind == :ambiguous,
        do: ambiguous_helper?(env.helpers, custom),
        else: Renderer.custom_helper?(env.helpers, custom)

    cond do
      custom? and kind in [:helper, :ambiguous] ->
        check_helper(custom, length(node.params), Map.fetch!(env.helpers, custom), node.loc, env)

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

  defp check_helper(name, count, imports, loc, %{caller: caller}) when is_map(imports) do
    arity = count + 1

    case Braces.HelperImports.resolve(name, arity, Map.get(imports, arity, []), caller) do
      {:ok, _target} -> nil
      {:error, description} -> {:error, description, loc}
    end
  end

  defp check_helper(name, count, arities, loc, _env) do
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
