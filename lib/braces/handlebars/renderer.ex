defmodule Braces.Handlebars.Renderer do
  @moduledoc false

  require Logger

  alias Braces.Handlebars.{AST, Printer, SafeString}
  alias Braces.Handlebars.Helpers.Options

  @known_helpers ~w(if unless each with lookup log helperMissing blockHelperMissing)
  @hooks ~w(helperMissing blockHelperMissing)
  @log_methods [:debug, :info, :warning, :error]
  @log_levels ~w(debug info warn error)
  @null_context %{}
  @max_array_index 4_294_967_295
  @top_level %{depths: [], params: []}

  defguardp is_pairs(value)
            when is_list(value) and value != [] and is_tuple(hd(value)) and
                   tuple_size(hd(value)) == 2 and is_binary(elem(hd(value), 0))

  @doc """
  Renders an AST, or a function compiled from one (see `Braces.Handlebars.Compiler`), with `context`.
  Returns `{:ok, iodata}` or `{:error, description, loc, {partial, source}}`, where the partial
  is `nil` for the template itself.
  """
  def render(template, context, opts) do
    state = %{
      strict: opts[:strict],
      escape: not opts[:no_escape],
      helpers: helpers(opts[:helpers])
    }

    scope = %{
      context: context,
      depths: [context],
      data: init_data(context, opts[:data]),
      params: [],
      partials: partials(opts[:partials]),
      origin: {nil, opts[:source]},
      outer: @top_level
    }

    {:ok, in_origin(scope.origin, fn -> template(template, scope, state) end)}
  catch
    {:render_error, description, loc, origin} -> {:error, description, loc, origin}
  end

  @doc """
  Checks what makes a template fail whatever its data, before any of it renders.
  """
  def check(program) do
    check!(program)
  catch
    {:render_error, description, loc} -> {:error, description, loc}
  end

  @doc """
  Helpers as `render/3` takes them, `helpers:`, as a map of names to functions or
  `{module, function}`.
  """
  def helpers(nil), do: %{}

  def helpers(helpers) when is_list(helpers),
    do: helpers |> Enum.map(&helpers/1) |> Enum.reduce(%{}, &Map.merge(&2, &1))

  def helpers(helpers) when is_map(helpers) and not is_struct(helpers) do
    Map.new(helpers, fn
      {name, fun} when is_function(fun) ->
        {to_string(name), fun}

      {name, other} ->
        raise ArgumentError, "helper #{inspect(name)} isn't a function: #{inspect(other)}"
    end)
  end

  def helpers(module) when is_atom(module) do
    if Code.ensure_loaded?(module) and function_exported?(module, :__braces_helpers__, 0),
      do:
        Map.new(module.__braces_helpers__(), fn {name, function} ->
          {name, {module, function}}
        end),
      else: raise(ArgumentError, "#{inspect(module)} doesn't use Braces.Handlebars.Helpers")
  end

  defp partials(nil), do: %{}

  defp partials(partials) do
    Map.new(partials, fn {name, partial} ->
      name = to_string(name)
      {name, partial(name, partial)}
    end)
  end

  defp partial(name, %Braces.Handlebars.Template{ast: ast, source: source}),
    do: partial(name, ast, source)

  defp partial(name, %AST.Program{} = ast), do: partial(name, ast, nil)

  defp partial(name, source) when is_binary(source) do
    case Braces.Handlebars.parse(source) do
      {:ok, ast} ->
        partial(name, ast, source)

      {:error, error} ->
        {:error, "The partial #{name} doesn't parse: #{error.message}", nil, {nil, nil}}
    end
  end

  defp partial(name, ast, source) do
    check!(ast)
    {:template, ast, {name, source}}
  catch
    {:render_error, description, loc} -> {:error, description, loc, {name, source}}
  end

  defp template(%AST.Program{} = program, scope, state) do
    check!(program)
    program(program, %{scope | outer: @top_level}, state)
  end

  defp template(compiled, scope, state) when is_function(compiled, 2),
    do: compiled.(%{scope | outer: @top_level}, state)

  defp in_origin(origin, render) do
    render.()
  catch
    {:render_error, description, loc} -> throw({:render_error, description, loc, origin})
  end

  @doc """
  Gives a compiled template its module's helpers and partials, in place of any given to
  `render/3`.
  """
  def with_module(scope, state, helpers, partials),
    do: {%{scope | partials: partials}, %{state | helpers: helpers}}

  defp check!(program) do
    AST.Program
    |> struct(body: [program])
    |> nodes()
    |> Enum.each(fn
      %AST.DecoratorBlock{path: %AST.PathExpression{original: "inline"}} ->
        :ok

      %struct{path: path} = node when struct in [AST.Decorator, AST.DecoratorBlock] ->
        error(~s(Missing decorator: "#{path.original}"), node)

      %struct{params: [_, _ | _] = params} = node
      when struct in [AST.PartialStatement, AST.PartialBlockStatement] ->
        error("Unsupported number of partial arguments: #{length(params)}", node)

      %struct{path: %AST.HashLiteral{}} = node
      when struct in [AST.MustacheStatement, AST.BlockStatement, AST.SubExpression] ->
        error("Hash literals aren't supported", node)

      %AST.PathExpression{head: %AST.SubExpression{}} = node ->
        error("Paths that start with a subexpression aren't supported", node)

      %struct{path: %AST.SubExpression{}} = node
      when struct in [AST.MustacheStatement, AST.BlockStatement, AST.SubExpression] ->
        error("A subexpression as a helper name isn't supported", node)

      _node ->
        :ok
    end)
  end

  @doc """
  The nodes of an AST, each before its children.
  """
  def nodes(%AST.Program{body: body}), do: Enum.flat_map(body, &nodes/1)

  def nodes(%_{} = node) do
    children =
      for key <- [:path, :name, :params, :hash, :program, :inverse, :pairs, :value, :head],
          child <- node |> Map.get(key) |> List.wrap(),
          is_struct(child),
          do: child

    [node | Enum.flat_map(children, &nodes/1)]
  end

  defp program(%AST.Program{body: body}, scope, state) do
    scope = body |> inline_partials(scope, state) |> register_inline(scope, scope.outer)
    Enum.map(body, &statement(&1, scope, state))
  end

  @doc """
  The `{{#*inline}}` partials of a block's body: `{name, program}`, the name a node of the AST.
  """
  def inline_decorators(nil), do: []

  def inline_decorators(%AST.Program{body: body}) do
    for %AST.DecoratorBlock{path: %AST.PathExpression{original: "inline"}} = decorator <- body,
        do: {hd(decorator.params), decorator.program || :noop}
  end

  defp inline_partials(body, scope, state) do
    for {name, program} <- inline_decorators(%AST.Program{body: body}),
        do: {value(name, scope, state), program}
  end

  @doc """
  Registers `{{#*inline}}` partials, `{name, block}`, in `scope` before its block renders. They
  render with the depths and block params of `outer`, the scope the block was called from.
  """
  def register_inline([], scope, _outer), do: scope

  def register_inline(inlines, scope, outer) do
    captured = outer |> Map.take([:depths, :params]) |> Map.put(:origin, scope.origin)

    Enum.reduce(inlines, scope, fn {name, block}, scope ->
      put_in(scope.partials[js_string(name)], {:inline, block, captured})
    end)
  end

  defp invoke(:noop, _scope, _context, _call, _state), do: []

  defp invoke(%AST.Program{} = program, scope, context, call, state) do
    render = &program(program, &1, &2)
    invoke({program.block_params || [], render}, scope, context, call, state)
  end

  defp invoke({block_params, render}, scope, context, call, state) do
    current = List.first(scope.depths, :undefined)

    depths =
      if same_context?(context, current) or (context == @null_context and current == nil),
        do: scope.depths,
        else: [context | scope.depths]

    params = [{block_params, call[:block_params]} | scope.params]
    data = Keyword.get(call, :data, scope.data)
    outer = %{depths: scope.depths, params: scope.params}

    render.(
      %{scope | context: context, depths: depths, data: data, params: params, outer: outer},
      state
    )
  end

  defp statement(%AST.ContentStatement{value: value}, _scope, _state), do: value
  defp statement(%AST.CommentStatement{}, _scope, _state), do: []

  defp statement(%struct{}, _scope, _state) when struct in [AST.Decorator, AST.DecoratorBlock],
    do: []

  defp statement(%AST.MustacheStatement{} = mustache, scope, state),
    do: write(expression(mustache, scope, state), mustache.escaped, state)

  defp statement(%AST.BlockStatement{} = block, scope, state) do
    block = literal_path(block)
    blocks = %{fn: block.program || :noop, inverse: block.inverse || :noop}

    result =
      case classify(block, scope.params) do
        :helper ->
          helper(block, scope, state, blocks)

        :ambiguous ->
          ambiguous(block, scope, state, blocks)

        :simple ->
          block.path
          |> path(scope, state, true)
          |> block_value(block.path.original, block.loc, scope, state, blocks)
      end

    append(result)
  end

  defp statement(%AST.PartialStatement{} = partial, scope, state) do
    name = partial_name(partial, scope, state)
    params = Enum.map(partial.params, &value(&1, scope, state))
    hash = if partial.hash, do: hash(partial.hash, scope, state)

    if partial_block_name?(partial.name),
      do: partial_block_content(params, hash, partial.indent, partial.loc, scope, state),
      else: partial(name, params, hash, partial.indent, partial.loc, scope, state)
  end

  defp statement(%AST.PartialBlockStatement{} = partial, scope, state) do
    name = partial_name(partial, scope, state)
    params = Enum.map(partial.params, &value(&1, scope, state))
    hash = if partial.hash, do: hash(partial.hash, scope, state)
    program = partial.program || :noop

    inlines =
      inline_partials(if(partial.program, do: partial.program.body, else: []), scope, state)

    partial_block(name, params, hash, program, inlines, scope, state)
  end

  def write(value, escaped, state),
    do: if(escaped and state.escape, do: escape(value), else: append(value))

  @doc """
  Whether a partial's name is `@partial-block`, the block of the partial block it's in.
  """
  def partial_block_name?(%AST.PathExpression{original: "@partial-block"}), do: true
  def partial_block_name?(_name), do: false

  def partial(name, params, hash, indent, loc, scope, state),
    do: render_found(Map.get(scope.partials, name), name, params, hash, indent, loc, scope, state)

  def partial_block_content(params, hash, indent, loc, scope, state) do
    scope.data
    |> own("partial-block")
    |> render_found("@partial-block", params, hash, indent, loc, scope, state)
  end

  defp render_found(nil, name, _params, _hash, _indent, loc, _scope, _state),
    do: error("The partial #{name} could not be found", loc)

  defp render_found(found, _name, params, hash, indent, loc, scope, state) do
    context = at_loc(loc, fn -> partial_context(params, hash, scope) end)

    found
    |> render_partial(context, scope.data, scope, state)
    |> indent(indent)
  end

  def partial_block(name, params, hash, program, inlines, scope, state) do
    captured = Map.take(scope, [:depths, :params, :partials, :origin])
    block = {:partial_block, program, captured, own(scope.data, "partial-block")}
    %{partials: partials} = register_inline(inlines, scope, captured)
    data = scope.data |> create_frame() |> Map.put("partial-block", block)

    partials
    |> Map.get(name, block)
    |> render_partial(
      partial_context(params, hash, scope),
      data,
      %{scope | partials: partials},
      state
    )
  end

  defp partial_context(params, hash, scope) do
    context =
      case params do
        [] -> scope.context
        [context] -> context
      end

    if hash, do: extend(context, hash), else: context
  end

  defp render_partial({:template, template, origin}, context, data, scope, state) do
    scope = %{scope | context: context, depths: [context], data: data, params: [], origin: origin}
    in_origin(origin, fn -> template(template, scope, state) end)
  end

  defp render_partial({:inline, block, captured}, context, data, scope, state) do
    scope = %{scope | depths: captured.depths, params: captured.params, origin: captured.origin}
    in_origin(captured.origin, fn -> invoke(block, scope, context, [data: data], state) end)
  end

  defp render_partial({:partial_block, block, captured, outer}, context, data, scope, state) do
    data = data |> create_frame() |> Map.put("partial-block", outer)
    scope = Map.merge(scope, captured)
    in_origin(captured.origin, fn -> invoke(block, scope, context, [data: data], state) end)
  end

  defp render_partial({:error, description, loc, origin}, _context, _data, _scope, _state),
    do: throw({:render_error, description, loc, origin})

  defp indent(iodata, indent) when indent in [nil, ""], do: iodata

  defp indent(iodata, indent) do
    lines = iodata |> IO.iodata_to_binary() |> String.split("\n")
    {last, lines} = List.pop_at(lines, -1)
    indented = Enum.map(lines, &[indent, &1, ?\n])
    if last == "", do: indented, else: [indented, indent, last]
  end

  defp expression(node, scope, state) do
    node = literal_path(node)

    case classify(node, scope.params) do
      :helper -> helper(node, scope, state, nil)
      :ambiguous -> ambiguous(node, scope, state, nil)
      :simple -> path(node.path, scope, state, true)
    end
  end

  defp ambiguous(node, scope, state, blocks) do
    name = hd(node.path.parts)

    if custom_helper?(state.helpers, name) do
      custom_helper(name, [], %{}, node.loc, scope, state, blocks)
    else
      value =
        node.path
        |> path(scope, state, true)
        |> missing_value(name, node.loc, scope, state, blocks)

      if blocks,
        do: block_value(value, node.path.original, node.loc, scope, state, blocks),
        else: value
    end
  end

  @doc """
  Whether `helpers` has a custom helper `name` that a tag calls by that name.
  """
  def custom_helper?(_helpers, name) when name in @hooks, do: false
  def custom_helper?(helpers, name), do: is_map_key(helpers, name)

  def custom_helper(name, params, hash, loc, scope, state, blocks) do
    options = helper_options(name, loc, hash, scope, state, blocks)
    call_helper(Map.fetch!(state.helpers, name), params, options, loc)
  end

  @doc """
  A value that may name a missing helper, `{{name}}`: `helperMissing` gives it when it's missing.
  """
  def missing_value(nil, name, loc, scope, %{strict: false} = state, blocks),
    do: helper_missing(name, loc, [], %{}, scope, state, blocks)

  def missing_value(value, _name, _loc, _scope, _state, _blocks), do: value

  defp helper_missing(name, loc, params, hash, scope, state, blocks) do
    case Map.get(state.helpers, "helperMissing") do
      nil when params == [] ->
        nil

      nil ->
        error(~s(Missing helper: "#{name}"), loc)

      helper ->
        options = helper_options(name, loc, hash, scope, state, blocks)
        call_helper(helper, params, options, loc)
    end
  end

  @doc """
  Renders a block named after a value, `{{#name}}…{{/name}}`, as a section, or with the
  `blockHelperMissing` helper.
  """
  def block_value(value, name, loc, scope, state, blocks) do
    case Map.get(state.helpers, "blockHelperMissing") do
      nil ->
        section(value, options(loc, scope, %{}, blocks), scope, state)

      helper ->
        options = helper_options(name, loc, %{}, scope, state, blocks)
        call_helper(helper, [value], options, loc)
    end
  end

  defp call_helper({module, function}, params, options, loc) do
    arity = length(params) + 1

    if function_exported?(module, function, arity) or
         (Code.ensure_loaded?(module) and function_exported?(module, function, arity)),
       do: apply(module, function, params ++ [options]),
       else: arity_error(options, params, loc)
  end

  defp call_helper(fun, params, options, _loc) when is_function(fun, length(params) + 1),
    do: apply(fun, params ++ [options])

  defp call_helper(_fun, params, options, loc), do: arity_error(options, params, loc)

  defp arity_error(options, params, loc),
    do: error(~s(Helper "#{options.name}" can't take #{length(params)} arguments), loc)

  defp helper_options(name, loc, hash, scope, state, blocks) do
    render = &render_block(blocks, &1, &2, &3, loc, scope, state)

    %Options{
      name: name,
      hash: hash,
      data: scope.data,
      this: this(scope),
      loc: loc,
      render: render,
      fn: blocks && (&render.(:fn, &1, [])),
      inverse: blocks && (&render.(:inverse, &1, [])),
      block_params: block_param_count(blocks)
    }
  end

  defp block_param_count(%{fn: %AST.Program{block_params: [_ | _] = params}}), do: length(params)
  defp block_param_count(%{fn: {[_ | _] = params, _render}}), do: length(params)
  defp block_param_count(_blocks), do: 0

  defp render_block(nil, key, _context, _opts, loc, _scope, _state),
    do: error("options.#{key} is not a function", loc)

  defp render_block(blocks, key, context, opts, _loc, scope, state) do
    data =
      case Keyword.fetch(opts, :data) do
        {:ok, data} -> scope.data |> create_frame() |> Map.merge(data)
        :error -> scope.data
      end

    blocks
    |> Map.fetch!(key)
    |> invoke(scope, context, [data: data, block_params: opts[:block_params]], state)
    |> IO.iodata_to_binary()
  end

  defp this(%{context: nil}), do: @null_context
  defp this(scope), do: scope.context

  def literal_path(%{path: %AST.PathExpression{}} = node), do: node

  def literal_path(%{path: literal} = node) do
    original = literal_original(literal)

    path = %AST.PathExpression{
      original: original,
      head: original,
      parts: [original],
      loc: literal.loc
    }

    %{node | path: path}
  end

  def literal_original(%AST.StringLiteral{value: value}), do: value
  def literal_original(%AST.NumberLiteral{original: original}), do: Printer.js_number(original)
  def literal_original(%AST.BooleanLiteral{value: value}), do: Atom.to_string(value)
  def literal_original(%AST.NullLiteral{}), do: "null"
  def literal_original(%AST.UndefinedLiteral{}), do: "undefined"

  @doc """
  Whether a mustache or block calls a helper, looks up a value, or does either. `params` are the
  block params in scope, innermost first, as `{names, values}`.
  """
  def classify(node, params) do
    simple = simple_id?(node.path)
    block_param = simple and block_param?(params, hd(node.path.parts))
    helper = not block_param and helper_expression?(node)
    eligible = not block_param and (helper or simple)

    cond do
      helper or (eligible and hd(node.path.parts) in @known_helpers) -> :helper
      eligible -> :ambiguous
      true -> :simple
    end
  end

  def simple_id?(%AST.PathExpression{parts: [_part], depth: 0} = path), do: not scoped?(path)
  def simple_id?(_path), do: false

  def scoped?(%AST.PathExpression{original: original}) do
    String.starts_with?(original, ".") or
      original
      |> :binary.matches("this")
      |> Enum.any?(fn {at, length} -> not word_char?(original, at + length) end)
  end

  defp word_char?(text, at) when at >= byte_size(text), do: false

  defp word_char?(text, at) do
    char = :binary.at(text, at)
    char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char == ?_
  end

  defp helper_expression?(%AST.SubExpression{}), do: true
  defp helper_expression?(%{params: params, hash: hash}), do: params != [] or hash != nil

  @doc """
  The custom helper a helper call looks up, as Handlebars.js's `helperSexpr` does: a built-in's
  name for any path that starts with one, then `nil` for a path that can't name one, and
  `"@name"` for a data path.
  """
  def helper_name(path) do
    cond do
      known_helper?(List.first(path.parts)) -> hd(path.parts)
      not simple_id?(path) -> nil
      path.data -> path.original
      true -> hd(path.parts)
    end
  end

  defp helper(node, scope, state, blocks) do
    params = Enum.map(node.params, &value(&1, scope, state))
    hash = hash(node.hash, scope, state)
    name = List.first(node.path.parts)
    custom = helper_name(node.path)

    cond do
      custom_helper?(state.helpers, custom) ->
        custom_helper(custom, params, hash, node.loc, scope, state, blocks)

      known_helper?(name) ->
        builtin(name, params, options(node.loc, scope, hash, blocks), scope, state)

      true ->
        callee = fn -> path(node.path, scope, state, true) end
        unknown_helper(params, hash, callee, node.path.original, node.loc, scope, state, blocks)
    end
  end

  def known_helper?(name), do: name in @known_helpers

  def unknown_helper(params, hash, callee, name, loc, scope, state, blocks) do
    if not falsy?(callee.()) or state.strict,
      do: error("#{name} is not a function", loc),
      else: helper_missing(name, loc, params, hash, scope, state, blocks)
  end

  def options(loc, scope, hash, blocks) do
    %{
      fn: blocks && blocks.fn,
      inverse: blocks && blocks.inverse,
      hash: hash,
      data: scope.data,
      this: this(scope),
      loc: loc
    }
  end

  def builtin("if", [condition], options, scope, state) do
    if (not truthy?(options.hash["includeZero"]) and falsy?(condition)) or empty?(condition),
      do: call(options, :inverse, options.this, [], scope, state),
      else: call(options, :fn, options.this, [], scope, state)
  end

  def builtin("unless", [condition], options, scope, state) do
    options = %{options | fn: options.inverse, inverse: options.fn}
    builtin("if", [condition], options, scope, state)
  end

  def builtin("with", [context], options, scope, state) do
    if empty?(context),
      do: call(options, :inverse, options.this, [], scope, state),
      else:
        call_local(
          options,
          :fn,
          context,
          [data: options.data, block_params: [context]],
          scope,
          state
        )
  end

  def builtin(name, _params, options, _scope, _state) when name in ~w(if unless with),
    do: error("##{name} requires exactly one argument", options.loc)

  def builtin("each", [context], options, scope, state), do: each(context, options, scope, state)

  def builtin("each", [], options, _scope, _state),
    do: error("Must pass iterator to #each", options.loc)

  def builtin("lookup", [object, field], options, _scope, _state) do
    if falsy?(object),
      do: object,
      else: at_loc(options.loc, fn -> property_value(object, js_string(field)) end)
  end

  def builtin("lookup", [object], _options, _scope, _state) when object in [nil, false, "", 0],
    do: object

  def builtin("lookup", params, options, _scope, _state) when length(params) < 2,
    do: error("Cannot read properties of undefined (reading 'lookupProperty')", options.loc)

  def builtin("log", params, options, _scope, _state) do
    level =
      cond do
        options.hash["level"] != nil ->
          options.hash["level"]

        is_map(options.data) and property_value(options.data, "level") != nil ->
          property_value(options.data, "level")

        true ->
          1
      end

    case log_level(level) do
      level when is_number(level) and level >= 1 ->
        method = Enum.at(@log_methods, trunc(level), :info)
        Logger.log(method, Enum.map_join(params, " ", &log_text/1))

      _level ->
        :ok
    end

    nil
  end

  def builtin(name, _params, options, _scope, _state)
      when name in ~w(helperMissing blockHelperMissing),
      do: error("Cannot read properties of undefined (reading 'call')", options.loc)

  def builtin("each", [_context, iterator | _rest], options, _scope, _state) do
    if falsy?(iterator),
      do: error("Must pass iterator to #each", options.loc),
      else: error("fn is not a function", options.loc)
  end

  def builtin("lookup", _params, options, _scope, _state),
    do: error("options.lookupProperty is not a function", options.loc)

  defp each(context, options, scope, state) do
    case entries(context) do
      [] ->
        call_local(options, :inverse, options.this, [], scope, state)

      entries ->
        frame = create_frame(options.data)
        last = length(entries) - 1

        rendered =
          entries
          |> Enum.with_index()
          |> Enum.map(fn {{key, value}, index} ->
            data =
              Map.merge(frame, %{
                "key" => key,
                "index" => index,
                "first" => index == 0,
                "last" => index == last
              })

            call_local(
              options,
              :fn,
              value,
              [data: data, block_params: [value, key]],
              scope,
              state
            )
          end)

        {:rendered, Enum.map(rendered, fn {:rendered, iodata} -> iodata end)}
    end
  end

  defp entries(pairs) when is_pairs(pairs) do
    {indexes, keys} =
      pairs
      |> Enum.filter(&match?({key, _value} when is_binary(key), &1))
      |> Enum.split_with(fn {key, _value} -> array_index(key) end)

    Enum.sort_by(indexes, fn {key, _value} -> array_index(key) end) ++ keys
  end

  defp entries(list) when is_list(list),
    do: list |> Enum.with_index(fn value, index -> {index, value} end)

  defp entries(%SafeString{}), do: []
  defp entries(%_{} = struct), do: struct |> Map.from_struct() |> entries()

  defp entries(map) when is_map(map) do
    map
    |> Enum.map(fn {key, value} -> {key_string(key), value} end)
    |> Enum.sort_by(fn {key, _value} ->
      case array_index(key) do
        nil -> {1, key}
        index -> {0, index}
      end
    end)
  end

  defp entries(_value), do: []

  def section(true, options, scope, state),
    do: call_local(options, :fn, options.this, [], scope, state)

  def section(value, options, scope, state) when value in [false, nil],
    do: call_local(options, :inverse, options.this, [], scope, state)

  def section(pairs, options, scope, state) when is_pairs(pairs),
    do: call_local(options, :fn, pairs, [data: options.data], scope, state)

  def section([], options, scope, state),
    do: call_local(options, :inverse, options.this, [], scope, state)

  def section(list, options, scope, state) when is_list(list),
    do: each(list, options, scope, state)

  def section(value, options, scope, state),
    do: call_local(options, :fn, value, [data: options.data], scope, state)

  defp call(options, key, context, call, scope, state) do
    case Map.fetch!(options, key) do
      nil -> error("options.#{key} is not a function", options.loc)
      program -> {:rendered, invoke(program, scope, context, call, state)}
    end
  end

  defp call_local(options, key, context, call, scope, state) do
    case Map.fetch!(options, key) do
      nil -> error("#{key} is not a function", options.loc)
      program -> {:rendered, invoke(program, scope, context, call, state)}
    end
  end

  defp partial_name(%{name: %AST.SubExpression{} = name}, scope, state),
    do: name |> expression(scope, state) |> dynamic_partial_name()

  defp partial_name(%{name: %AST.PathExpression{original: original}}, _scope, _state),
    do: original

  defp partial_name(%{name: literal}, _scope, _state), do: literal_original(literal)

  def dynamic_partial_name(value) when value in [nil, false, "", 0], do: "undefined"
  def dynamic_partial_name(value), do: js_string(value)

  defp value(%AST.PathExpression{} = path, scope, state), do: path(path, scope, state, false)
  defp value(%AST.SubExpression{} = sexpr, scope, state), do: expression(sexpr, scope, state)
  defp value(%AST.StringLiteral{value: value}, _scope, _state), do: value
  defp value(%AST.NumberLiteral{value: value}, _scope, _state), do: value
  defp value(%AST.BooleanLiteral{value: value}, _scope, _state), do: value

  defp value(%struct{}, _scope, _state) when struct in [AST.NullLiteral, AST.UndefinedLiteral],
    do: nil

  defp hash(nil, _scope, _state), do: %{}

  defp hash(%AST.Hash{pairs: pairs}, scope, state),
    do: Map.new(pairs, &{&1.key, value(&1.value, scope, state)})

  defp path(%AST.PathExpression{parts: parts, depth: depth} = path, scope, state, strict) do
    case path_kind(path, scope.params) do
      :block_param -> block_param_path(hd(parts), tl(parts), path.loc, scope, state)
      :this -> this_path(depth, scope)
      :data -> data_path(depth, parts, strict, path.loc, scope, state)
      :context -> context_path(depth, parts, strict, path.loc, scope, state)
    end
  end

  @doc """
  What a path starts from: a block param, the context itself (`this`, `..`), `@data` or the
  context. Paths look up `parts`, each a string or, in compiled templates, a `{string, atom}`
  pair.
  """
  def path_kind(%AST.PathExpression{parts: parts, depth: depth} = path, params) do
    name = List.first(parts)

    cond do
      depth == 0 and name != nil and not scoped?(path) and block_param?(params, name) ->
        :block_param

      name == nil ->
        :this

      path.data ->
        :data

      true ->
        :context
    end
  end

  def block_param_path(name, parts, loc, scope, state),
    do: scope |> block_param(name, loc) |> resolve(parts, state, false, loc)

  def this_path(depth, scope), do: scope |> context(depth) |> defined()

  def data_path(depth, parts, strict, loc, scope, state),
    do: scope.data |> data(depth) |> resolve(parts, state, strict, loc)

  def context_path(depth, parts, strict, loc, scope, state),
    do: scope |> context(depth) |> resolve(parts, state, strict, loc)

  defp context(scope, 0), do: scope.context
  defp context(scope, depth), do: Enum.at(scope.depths, depth, :undefined)

  defp data(data, 0), do: data

  defp data(data, depth) when is_map(data),
    do: data |> Map.get("_parent", :undefined) |> data(depth - 1)

  defp data(data, _depth), do: data

  defp block_param?(params, name),
    do: Enum.any?(params, fn {names, _values} -> name in names end)

  defp block_param(scope, name, loc) do
    {names, values} = Enum.find(scope.params, fn {names, _values} -> name in names end)
    index = Enum.find_index(names, &(&1 == name))

    if values == nil,
      do: error("Cannot read properties of undefined (reading '#{index}')", loc),
      else: Enum.at(values, index)
  end

  defp resolve(value, parts, state, strict, loc),
    do: at_loc(loc, fn -> resolve_parts(value, parts, state, strict, loc) end)

  # Fills in the location of an error thrown where it isn't known, such as reading a string
  # that isn't valid UTF-8.
  defp at_loc(loc, fun) do
    fun.()
  catch
    {:render_error, description, nil} -> error(description, loc)
  end

  defp resolve_parts(value, parts, %{strict: false}, _strict, _loc) do
    Enum.reduce(parts, defined(value), fn
      _part, nil -> nil
      part, value -> property_value(value, part)
    end)
  end

  defp resolve_parts(value, parts, %{strict: true}, strict, loc) do
    {walked, terminal} = if strict, do: Enum.split(parts, -1), else: {parts, []}

    value =
      Enum.reduce(walked, value, fn part, value ->
        if value in [nil, :undefined],
          do: error("Cannot read properties of #{js_string(value)} (reading '#{key(part)}')", loc)

        case property(value, part) do
          {:ok, value} -> value
          :error -> :undefined
        end
      end)

    case terminal do
      [] -> defined(value)
      [name] -> value |> strict_check(name, loc) |> property_value(name)
    end
  end

  defp strict_check(value, part, loc) do
    name = key(part)

    cond do
      falsy?(value) ->
        error(~s("#{name}" not defined in #{container_string(value)}), loc)

      not object?(value) ->
        error("Cannot use 'in' operator to search for '#{name}' in #{js_string(value)}", loc)

      property(value, part) == :error ->
        error(~s("#{name}" not defined in #{container_string(value)}), loc)

      true ->
        value
    end
  end

  defp defined(:undefined), do: nil
  defp defined(value), do: value

  defp object?(value), do: is_map(value) or is_list(value)

  @doc false
  # A key of a value, as a path reads it, or nil.
  def __property__(container, key) when is_binary(key), do: property_value(container, key)
  def __property__(container, key), do: property_value(container, key_string(key))

  @doc false
  # The keys and values of a map, in the order #each takes them.
  def __entries__(map), do: entries(map)

  defp property_value(container, key) do
    case property(container, key) do
      {:ok, value} -> value
      :error -> nil
    end
  end

  defp property(%SafeString{}, _key), do: :error
  defp property(%_{}, {_key, :__struct__}), do: :error
  defp property(%_{} = struct, {_key, atom}), do: Map.fetch(struct, atom)

  defp property(map, {key, atom}) when is_map(map) do
    with :error <- Map.fetch(map, key), do: Map.fetch(map, atom)
  end

  defp property(value, {key, _atom}), do: property(value, key)

  defp property(%_{} = struct, key) do
    case existing_atom(key) do
      atom when atom in [nil, :__struct__] -> :error
      atom -> Map.fetch(struct, atom)
    end
  end

  defp property(map, key) when is_map(map) do
    with :error <- Map.fetch(map, key),
         atom when atom != nil <- existing_atom(key) do
      Map.fetch(map, atom)
    else
      nil -> :error
      found -> found
    end
  end

  defp property(pairs, key) when is_pairs(pairs) do
    case List.keyfind(pairs, key, 0) do
      {^key, value} -> {:ok, value}
      nil -> :error
    end
  end

  defp property(list, "length") when is_list(list), do: {:ok, length(list)}

  defp property(list, key) when is_list(list) do
    case array_index(key) do
      nil -> :error
      index -> Enum.fetch(list, index)
    end
  end

  defp property(text, key) when is_binary(text) do
    if key == "length" or array_index(key) do
      unless String.valid?(text),
        do: error(~s("#{key}" can't be read from a string that isn't valid UTF-8), nil)

      string_property(text, key)
    else
      :error
    end
  end

  defp property(_value, _key), do: :error

  defp string_property(text, "length"), do: {:ok, utf16_length(text)}

  defp string_property(text, key) do
    case array_index(key) do
      nil -> :error
      index -> utf16_unit(text, index)
    end
  end

  defp existing_atom(key) do
    String.to_existing_atom(key)
  rescue
    ArgumentError -> nil
  end

  defp array_index(key) do
    case Integer.parse(key) do
      {index, ""} when index >= 0 and index < @max_array_index ->
        if Integer.to_string(index) == key, do: index

      _other ->
        nil
    end
  end

  defp utf16_length(text) do
    for <<codepoint::utf8 <- text>>, reduce: 0 do
      length -> length + utf16_units(codepoint)
    end
  end

  defp utf16_unit(text, index) do
    text
    |> String.to_charlist()
    |> Enum.reduce_while(0, fn codepoint, at ->
      units = utf16_units(codepoint)

      cond do
        at == index and units == 1 -> {:halt, {:ok, <<codepoint::utf8>>}}
        index < at + units -> {:halt, {:ok, "�"}}
        true -> {:cont, at + units}
      end
    end)
    |> case do
      {:ok, unit} -> {:ok, unit}
      _length -> :error
    end
  end

  defp utf16_units(codepoint) when codepoint > 0xFFFF, do: 2
  defp utf16_units(_codepoint), do: 1

  defp init_data(context, nil), do: %{"root" => context}

  defp init_data(context, data) when is_map(data) do
    if Map.has_key?(data, "root") or Map.has_key?(data, :root),
      do: data,
      else: data |> create_frame() |> Map.put("root", context)
  end

  defp create_frame(data) when is_map(data), do: Map.put(data, "_parent", data)
  defp create_frame(data), do: %{"_parent" => data}

  defp own(data, key) when is_map(data), do: Map.get(data, key)
  defp own(_data, _key), do: nil

  defp extend(pairs, hash) when is_pairs(pairs) do
    replaced = Enum.map(pairs, fn {key, value} -> {key, Map.get(hash, key, value)} end)
    replaced ++ Enum.reject(hash, fn {key, _value} -> List.keymember?(pairs, key, 0) end)
  end

  defp extend(context, hash) do
    base =
      case context do
        %SafeString{} ->
          %{}

        %_{} = struct ->
          Map.from_struct(struct)

        map when is_map(map) ->
          map

        list when is_list(list) ->
          list |> Enum.with_index(&{Integer.to_string(&2), &1}) |> Map.new()

        text when is_binary(text) ->
          unless String.valid?(text),
            do: error("A string that isn't valid UTF-8 can't take a partial's hash", nil)

          for index <- 0..(utf16_length(text) - 1)//1, into: %{} do
            {:ok, unit} = utf16_unit(text, index)
            {Integer.to_string(index), unit}
          end

        _other ->
          %{}
      end

    Map.merge(base, hash)
  end

  defp same_context?(same, same), do: true
  defp same_context?(left, right) when left in [nil, :undefined], do: right in [nil, :undefined]
  defp same_context?(_left, right) when right in [nil, :undefined], do: false
  defp same_context?(left, right) when is_number(left) and is_number(right), do: left == right
  defp same_context?(left, right) when is_boolean(left), do: same_context?(js_number(left), right)

  defp same_context?(left, right) when is_boolean(right),
    do: same_context?(left, js_number(right))

  defp same_context?(left, right) when is_number(left) and is_binary(right),
    do: left == js_number(right)

  defp same_context?(left, right) when is_binary(left) and is_number(right),
    do: js_number(left) == right

  defp same_context?(left, right) when is_binary(left) or is_number(left),
    do: object?(right) and same_context?(left, js_string(right))

  defp same_context?(left, right) when is_binary(right) or is_number(right),
    do: object?(left) and same_context?(js_string(left), right)

  defp same_context?(_left, _right), do: false

  defp js_number(true), do: 1
  defp js_number(false), do: 0

  defp js_number(text) when is_binary(text) do
    case String.trim(text) do
      "" ->
        0

      trimmed ->
        case Float.parse(trimmed) do
          {number, ""} -> number
          _other -> :nan
        end
    end
  end

  defp falsy?(value),
    do: value in [nil, false, "", :undefined] or (is_number(value) and value == 0)

  defp truthy?(value), do: not falsy?(value)
  defp empty?(value), do: value == [] or (falsy?(value) and not is_number(value))

  defp log_level(level) when is_binary(level) do
    case Enum.find_index(@log_levels, &(&1 == String.downcase(level))) do
      nil ->
        case Integer.parse(level) do
          {level, _rest} -> level
          :error -> nil
        end

      index ->
        index
    end
  end

  defp log_level(level), do: level

  defp log_text(text) when is_binary(text), do: String.replace_invalid(text)
  defp log_text(value) when is_map(value) and not is_struct(value), do: inspect(value)
  defp log_text(pairs) when is_pairs(pairs), do: inspect(pairs)
  defp log_text(value), do: value |> js_string() |> String.replace_invalid()

  def append({:rendered, iodata}), do: iodata
  def append(nil), do: []
  def append(value), do: js_string(value)

  def escape({:rendered, iodata}), do: iodata |> IO.iodata_to_binary() |> escape_text()
  def escape(%SafeString{value: value}), do: value
  def escape({:safe, iodata}), do: iodata
  def escape(nil), do: []
  def escape(value), do: value |> js_string() |> escape_text()

  defp escape_text(text), do: escape_text(text, text, 0, 0, [])

  defp escape_text(<<char, rest::binary>>, text, start, length, acc)
       when char in [?&, ?<, ?>, ?", ?', ?`, ?=] do
    acc = [acc, binary_part(text, start, length), escape_char(char)]
    escape_text(rest, text, start + length + 1, 0, acc)
  end

  defp escape_text(<<_char, rest::binary>>, text, start, length, acc),
    do: escape_text(rest, text, start, length + 1, acc)

  defp escape_text(<<>>, text, start, length, acc), do: [acc, binary_part(text, start, length)]

  defp escape_char(?&), do: "&amp;"
  defp escape_char(?<), do: "&lt;"
  defp escape_char(?>), do: "&gt;"
  defp escape_char(?"), do: "&quot;"
  defp escape_char(?'), do: "&#x27;"
  defp escape_char(?`), do: "&#x60;"
  defp escape_char(?=), do: "&#x3D;"

  def js_string(nil), do: "null"
  def js_string(:undefined), do: "undefined"
  def js_string(boolean) when is_boolean(boolean), do: Atom.to_string(boolean)
  def js_string(text) when is_binary(text), do: text
  def js_string(number) when is_number(number), do: Printer.js_number(number)

  def js_string(infinity) when infinity in [:infinity, :negative_infinity],
    do: Printer.js_number(infinity)

  def js_string({:rendered, iodata}), do: IO.iodata_to_binary(iodata)
  def js_string({:safe, iodata}), do: IO.iodata_to_binary(iodata)
  def js_string(%SafeString{value: value}), do: IO.iodata_to_binary(value)

  def js_string(pairs) when is_pairs(pairs), do: "[object Object]"

  def js_string(list) when is_list(list) do
    Enum.map_join(list, ",", fn
      element when element in [nil, :undefined] -> ""
      element -> js_string(element)
    end)
  end

  def js_string(%_{} = struct) do
    if String.Chars.impl_for(struct), do: Kernel.to_string(struct), else: "[object Object]"
  end

  def js_string(atom) when is_atom(atom), do: Atom.to_string(atom)
  def js_string(_value), do: "[object Object]"

  # Handlebars.js writes the object a strict lookup missed as "[object Object]"; name it "data".
  defp container_string(value) do
    case js_string(value) do
      "[object Object]" -> "data"
      string -> string
    end
  end

  defp key_string(key) when is_binary(key), do: key
  defp key_string(key), do: js_string(key)

  defp key({key, _atom}), do: key
  defp key(key), do: key

  defp error(description, %{loc: loc}), do: throw({:render_error, description, loc})
  defp error(description, loc), do: throw({:render_error, description, loc})
end
