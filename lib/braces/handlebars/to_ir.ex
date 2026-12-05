defmodule Braces.Handlebars.ToIR do
  @moduledoc false
  # Reads a Handlebars AST into a Braces.IR: `#if`, `#unless`, `#each` and `#with` with their
  # `{{else}}`, block params, `@index`, `@key`, `@first` and `@last`, `{{#value}}` sections, and
  # helpers, which become calls by name. A mustache without arguments is a value: Handlebars
  # would call a helper of that name, so give the names of the helpers you call without
  # arguments as `helpers:`. Partials, decorators, raw blocks and other block helpers are a
  # Braces.ConversionError.

  alias Braces.ConversionError
  alias Braces.Handlebars.AST

  @builtins ~w(if unless each with)
  @helpers @builtins ++ ~w(lookup log helperMissing blockHelperMissing)

  def convert(%AST.Program{} = program, opts \\ []) do
    state = %{frames: [], helpers: MapSet.new(Keyword.get(opts, :helpers, []))}

    {:ok,
     %Braces.IR{body: statements(program.body, state), truth: :handlebars, language: :handlebars}}
  catch
    {:unsupported, description, node} ->
      {:error, ConversionError.exception(description: description, loc: node && node.loc)}
  end

  ## Statements

  defp statements(body, state), do: Enum.flat_map(body, &located(&1, state))

  defp located(%{loc: %{start: start}} = node, state)
       when node.__struct__ != AST.ContentStatement,
       do: Enum.map(statement(node, state), &{:at, %{line: start.line, column: start.column}, &1})

  defp located(node, state), do: statement(node, state)

  defp statement(%AST.ContentStatement{value: ""}, _state), do: []
  defp statement(%AST.ContentStatement{value: value}, _state), do: [{:text, value}]
  defp statement(%AST.CommentStatement{}, _state), do: []

  defp statement(
         %AST.MustacheStatement{path: %AST.PathExpression{original: helper}} = mustache,
         _state
       )
       when helper in @helpers,
       do: unsupported("{{#{helper}}} calls Handlebars' #{helper} helper", mustache)

  defp statement(%AST.MustacheStatement{} = mustache, state) do
    [{:output, call(mustache, state), mustache.escaped}]
  end

  defp statement(%AST.BlockStatement{inverse: nil, inverse_strip: %{}} = block, _state),
    do: unsupported("Raw blocks aren't supported", block)

  defp statement(%AST.BlockStatement{path: %AST.PathExpression{} = path} = block, state) do
    name = if simple?(path), do: path.head

    cond do
      name in @builtins and (block.hash != nil or length(block.params) != 1) ->
        unsupported("{{##{name}}} takes one value and no options", block)

      name in @builtins ->
        [builtin(name, hd(block.params), block, state)]

      block.params == [] and block.hash == nil and not MapSet.member?(state.helpers, name) ->
        section(block, state)

      true ->
        unsupported("The block helper #{path.original} isn't supported", block)
    end
  end

  # The block with no name of a layout: the content of the partial block that calls it.
  defp statement(
         %AST.PartialStatement{
           name: %AST.PathExpression{data: true, parts: ["partial-block"]},
           params: []
         },
         _state
       ),
       do: [{:block, nil, []}]

  # {{> name hash}}, seeing the context, or {{> name null hash}}, only the hash.
  defp statement(%AST.PartialStatement{params: params} = partial, state)
       when params == [] or (length(params) == 1 and is_struct(hd(params), AST.NullLiteral)) do
    scope = if params == [], do: :context, else: :isolated
    [{:include, {:literal, partial_name(partial)}, hash(partial.hash, state), scope}]
  end

  # {{#> layout}}{{#*inline "name"}}…{{/inline}}…{{/layout}}: the layout, with the inline
  # partials as its blocks and the rest as its block with no name, {{> @partial-block}}.
  # Without inline partials, {{#> name}}default{{/name}} is a layout's block.
  defp statement(%AST.PartialBlockStatement{params: [], hash: nil} = partial, state) do
    name = partial_name(partial)
    body = partial.program.body

    if Enum.any?(body, &inline?/1) do
      blocks =
        for %AST.DecoratorBlock{params: [%AST.StringLiteral{value: block}]} = inline <- body,
            do: {:block, block, program(inline.program, state)}

      content = body |> Enum.reject(&inline?/1) |> statements(state)
      [{:extends, {:literal, name}, blocks ++ content, :block}]
    else
      [{:block, name, statements(body, state)}]
    end
  end

  defp statement(%struct{} = node, _state)
       when struct in [AST.PartialStatement, AST.PartialBlockStatement],
       do:
         unsupported(
           "A partial with a context or arguments, or a dynamic name, isn't supported",
           node
         )

  defp statement(node, _state), do: unsupported("Decorators aren't supported", node)

  defp builtin(helper, param, block, state) when helper in ["if", "unless"] do
    condition = logic(expression(param, state))
    condition = if helper == "unless", do: {:not, condition}, else: condition
    body = program(block.program, state)

    case inverse(block.inverse, state) do
      {:chained, {:if, branches, else_body}} -> {:if, [{condition, body} | branches], else_body}
      {:chained, other} -> {:if, [{condition, body}], [other]}
      inverse -> {:if, [{condition, body}], inverse}
    end
  end

  defp builtin("each", param, block, state) do
    list = expression(param, state)

    {bind, params} =
      case block.program.block_params do
        nil -> {nil, %{}}
        [value] -> {{:item, value}, %{value => :value}}
        [value, key | _] -> {{:pair, key, value}, %{value => :value, key => :key}}
      end

    inner = push(state, true, params)
    {:for, list, bind, program(block.program, inner), else_body(block.inverse, state), true}
  end

  defp builtin("with", param, block, state) do
    value = expression(param, state)

    {bind, params} =
      case block.program.block_params do
        nil -> {nil, %{}}
        [name | _] -> {name, %{name => :value}}
      end

    # {{#with this}} keeps the context: Handlebars counts no change for ../.
    context? = value != {:path, :this, []}
    inner = push(state, false, params)
    {:with, value, bind, program(block.program, inner), else_body(block.inverse, state), context?}
  end

  # {{#value}}…{{else}}…{{/value}}, and {{^value}}…{{/value}}, as Mustache's sections.
  defp section(%AST.BlockStatement{program: nil} = block, state),
    do: [{:section, expression(block.path, state), true, program(block.inverse, state)}]

  defp section(block, state) do
    value = expression(block.path, state)
    body = program(block.program, push(state, true, %{}))

    case else_body(block.inverse, state) do
      nil -> [{:section, value, false, body}]
      inverse -> [{:section, value, false, body}, {:section, value, true, inverse}]
    end
  end

  defp program(nil, _state), do: []
  defp program(%AST.Program{body: body}, state), do: statements(body, state)

  defp inverse(nil, _state), do: nil

  defp inverse(%AST.Program{chained: true, body: [block]}, state),
    do: {:chained, hd(statement(block, state))}

  defp inverse(program, state), do: program(program, state)

  defp else_body(inverse, state) do
    case inverse(inverse, state) do
      {:chained, statement} -> [statement]
      body -> body
    end
  end

  # In a condition, Braces.Filters' and, or and not are the IR's, with each side tested as
  # Python tests it, as the helpers do.
  defp logic({:call, op, [a, b], []}) when op in ["and", "or"],
    do: {String.to_atom(op), python(a), python(b)}

  defp logic({:call, "not", [a], []}), do: {:not, python(a)}
  defp logic(expression), do: expression

  defp python({:call, op, _args, []} = call) when op in ["and", "or", "not"] do
    case logic(call) do
      ^call -> {:call, "truthy", [call], []}
      logic -> logic
    end
  end

  defp python({:call, op, _args, _kwargs} = call) when op in ~w(eq ne gt gte lt lte in is truthy),
    do: call

  defp python({:literal, value} = literal) when is_boolean(value), do: literal
  defp python(expression), do: {:call, "truthy", [expression], []}

  ## Expressions

  # {{name}} is a value, {{name args}} a call.
  defp call(%{path: %AST.PathExpression{} = path, params: [], hash: nil}, state) do
    if simple?(path) and MapSet.member?(state.helpers, path.head),
      do: {:call, path.head, [], []},
      else: expression(path, state)
  end

  defp call(%{path: %AST.PathExpression{} = path} = node, state) do
    unless simple?(path), do: unsupported("#{path.original} isn't a helper's name", node)

    case {path.head, node.params, node.hash} do
      {"lookup", [object, key], nil} ->
        lookup(object, key, node, state)

      {name, params, hash} ->
        {:call, name, Enum.map(params, &expression(&1, state)), hash(hash, state)}
    end
  end

  # {{"first name"}} reads the key, as {{[first name]}} does.
  defp call(%{path: %{value: value}, params: [], hash: nil}, _state)
       when is_binary(value) or is_number(value),
       do: {:path, :this, [to_string(value)]}

  defp call(node, _state), do: unsupported("A literal can't be called", node)

  defp lookup(object, key, node, state) do
    case expression(object, state) do
      {:path, base, segments} -> {:path, base, segments ++ [segment(expression(key, state))]}
      _other -> unsupported("lookup takes a path", node)
    end
  end

  defp segment({:literal, value}) when is_binary(value) or is_integer(value), do: to_string(value)
  defp segment(expression), do: expression

  defp hash(nil, _state), do: []

  defp hash(%AST.Hash{pairs: pairs}, state),
    do: Enum.map(pairs, &{&1.key, expression(&1.value, state)})

  defp expression(%AST.SubExpression{} = sub, state), do: call(sub, state)
  defp expression(%AST.StringLiteral{value: value}, _state), do: {:literal, value}

  defp expression(%AST.NumberLiteral{value: value}, _state) when is_number(value),
    do: {:literal, value}

  defp expression(%AST.BooleanLiteral{value: value}, _state), do: {:literal, value}
  defp expression(%AST.NullLiteral{}, _state), do: {:literal, nil}
  defp expression(%AST.UndefinedLiteral{}, _state), do: {:literal, nil}

  defp expression(%AST.PathExpression{head: %AST.SubExpression{}} = path, _state),
    do: unsupported("A path on a helper's result, (helper).field, isn't supported", path)

  defp expression(%AST.PathExpression{data: true} = path, state), do: data(path, state)

  defp expression(%AST.PathExpression{} = path, state) do
    parts = path.parts

    case {path.depth, path.this, parts, param(state.frames, List.first(parts), 0)} do
      {0, false, [_name | rest], {:value, _up}} -> {:path, {:local, hd(parts)}, rest}
      {0, false, [_name], {:key, up}} -> {:loop, :key, up}
      {0, _this, parts, _param} -> {:path, :this, parts}
      {depth, _this, parts, _param} -> {:path, {:up, depth}, parts}
    end
  end

  defp expression(node, _state), do: unsupported("This expression isn't supported", node)

  @loop %{"index" => :index0, "first" => :first, "last" => :last, "key" => :key}

  defp data(%AST.PathExpression{parts: ["root" | parts], depth: 0}, _state),
    do: {:path, :root, parts}

  defp data(%AST.PathExpression{parts: [name], depth: depth} = path, state)
       when is_map_key(@loop, name) do
    if Enum.count(state.frames, & &1.loop) <= depth,
      do: unsupported("@#{name} is only set inside {{#each}}", path)

    {:loop, @loop[name], depth}
  end

  defp data(%AST.PathExpression{parts: [name], depth: 0}, _state), do: {:data, name}

  defp data(%AST.PathExpression{parts: ["root" | _]} = path, _state),
    do: unsupported("@root has no ../", path)

  defp data(path, _state), do: unsupported("The data path #{path.original} isn't supported", path)

  ## Frames: one for each #each, #with and section, with its block params.

  defp push(state, loop?, params),
    do: %{state | frames: [%{loop: loop?, params: params} | state.frames]}

  # A block param's kind, and how many loops out its loop is.
  defp param([frame | frames], name, loops) do
    case frame.params do
      %{^name => kind} -> {kind, loops}
      _params -> param(frames, name, if(frame.loop, do: loops + 1, else: loops))
    end
  end

  defp param([], _name, _loops), do: nil

  defp simple?(%AST.PathExpression{
         data: false,
         depth: 0,
         this: false,
         parts: [_name],
         head: head
       }),
       do: is_binary(head)

  defp simple?(_path), do: false

  defp partial_name(%{name: %AST.PathExpression{data: false, parts: [name]}}), do: name
  defp partial_name(%{name: %AST.StringLiteral{value: name}}), do: name

  defp partial_name(partial),
    do: unsupported("A partial named by a value isn't supported", partial)

  defp inline?(%AST.DecoratorBlock{path: %AST.PathExpression{original: "inline"}}), do: true
  defp inline?(_node), do: false

  defp unsupported(description, node), do: throw({:unsupported, description, node})
end
