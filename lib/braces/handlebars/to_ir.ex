defmodule Braces.Handlebars.ToIR do
  @moduledoc false
  # Projects Handlebars rendering IR into portable Braces.IR: `#if`, `#unless`, `#each` and `#with` with their
  # `{{else}}`, block params, `@index`, `@key`, `@first` and `@last`, `{{#value}}` sections, and
  # helpers, which become calls by name. A mustache without arguments is a value: Handlebars
  # would call a helper of that name, so give the names of the helpers you call without
  # arguments as `helpers:`. Partials, decorators, raw blocks and other block helpers are a
  # Braces.ConversionError.

  alias Braces.{ConversionError, IR}

  @builtins ~w(if unless each with)
  @helpers @builtins ++ ~w(lookup log helperMissing blockHelperMissing)

  def convert(%IR{} = program, opts \\ []) do
    state = %{frames: [], helpers: MapSet.new(Keyword.get(opts, :helpers, []))}

    {:ok,
     %Braces.IR{body: statements(program.body, state), truth: :handlebars, language: :handlebars}}
  catch
    {:unsupported, description, node} ->
      {:error, ConversionError.exception(description: description, loc: node && node.loc)}
  end

  ## Statements

  defp statements(body, state), do: Enum.flat_map(body, &located(&1, state))

  defp located({:text, ""}, _state), do: []
  defp located({:text, text}, _state), do: [{:text, text}]

  defp located(node, state) do
    case instruction_loc(node) do
      %{start: %{line: line, column: column}} ->
        Enum.map(statement(node, state), &{:at, %{line: line, column: column}, &1})

      nil ->
        statement(node, state)
    end
  end

  defp instruction_loc({:output, call, _escaped}), do: call.loc
  defp instruction_loc({:block_call, call, _body, _inverse}), do: call.loc
  defp instruction_loc({:partial_call, call, _indent}), do: call.loc
  defp instruction_loc({:partial_block_call, call, _body, _inlines}), do: call.loc
  defp instruction_loc({:inline_partials, [{_name, _program, loc} | _]}), do: loc
  defp instruction_loc({:unsupported_decorator, loc}), do: loc

  defp statement({:output, %{path: %{original: helper}} = call, _escape}, _state)
       when helper in @helpers,
       do: unsupported("{{#{helper}}} calls Handlebars' #{helper} helper", call)

  defp statement({:output, node, escape}, state), do: [{:output, call(node, state), escape}]

  defp statement({:block_call, %{raw?: true} = call, _body, _inverse}, _state),
    do: unsupported("Raw blocks aren't supported", call)

  defp statement(
         {:block_call, %{original: {:handlebars_path, path}} = call, program, inverse},
         state
       ) do
    name = if simple?(path), do: hd(path.parts)
    block = %{program: program, inverse: inverse, loc: call.loc, path: path}

    cond do
      name in @builtins and (call.hash != nil or length(call.params) != 1) ->
        unsupported("{{##{name}}} takes one value and no options", call)

      name in @builtins ->
        [builtin(name, hd(call.params), block, state)]

      call.params == [] and call.hash == nil and not MapSet.member?(state.helpers, name) ->
        section(block, state)

      true ->
        unsupported("The block helper #{path.original} isn't supported", call)
    end
  end

  # The block with no name of a layout: the content of the partial block that calls it.
  defp statement({:partial_call, %{name: :partial_block, params: []}, _indent}, _state),
    do: [{:block, nil, []}]

  defp statement({:partial_call, %{params: params} = partial, _indent}, state)
       when params in [[], [{:literal, nil}]] do
    scope = if params == [], do: :context, else: :isolated
    [{:include, {:literal, partial_name(partial)}, hash(partial.hash, state), scope}]
  end

  defp statement(
         {:partial_block_call, %{params: [], hash: nil} = partial, program, inlines},
         state
       ) do
    name = partial_name(partial)

    case inlines do
      [] ->
        [{:block, name, program(program, state)}]

      inlines ->
        blocks =
          for {{:literal, block}, body, _loc} <- inlines,
              is_binary(block),
              do: {:block, block, program(body, state)}

        content = program(%{program | body: tl(program.body)}, state)
        [{:extends, {:literal, name}, blocks ++ content, :block}]
    end
  end

  defp statement({:partial_call, partial, _indent}, _state), do: unsupported_partial(partial)

  defp statement({:partial_block_call, partial, _body, _inlines}, _state),
    do: unsupported_partial(partial)

  defp statement(node, _state),
    do: unsupported("Decorators aren't supported", %{loc: instruction_loc(node)})

  defp unsupported_partial(partial),
    do:
      unsupported(
        "A partial with a context or arguments, or a dynamic name, isn't supported",
        partial
      )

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
      case block.program.params do
        [] -> {nil, %{}}
        [value] -> {{:item, value}, %{value => :value}}
        [value, key | _] -> {{:pair, key, value}, %{value => :value, key => :key}}
      end

    inner = push(state, true, params)
    {:for, list, bind, program(block.program, inner), else_body(block.inverse, state), true}
  end

  defp builtin("with", param, block, state) do
    value = expression(param, state)

    {bind, params} =
      case block.program.params do
        [] -> {nil, %{}}
        [name | _] -> {name, %{name => :value}}
      end

    # {{#with this}} keeps the context: Handlebars counts no change for ../.
    context? = value != {:path, :this, []}
    inner = push(state, false, params)
    {:with, value, bind, program(block.program, inner), else_body(block.inverse, state), context?}
  end

  # {{#value}}…{{else}}…{{/value}}, and {{^value}}…{{/value}}, as Mustache's sections.
  defp section(%{program: :noop} = block, state),
    do: [
      {:section, expression({:handlebars_path, block.path}, state), true,
       program(block.inverse, state)}
    ]

  defp section(block, state) do
    value = expression({:handlebars_path, block.path}, state)
    body = program(block.program, push(state, true, %{}))

    case else_body(block.inverse, state) do
      nil -> [{:section, value, false, body}]
      inverse -> [{:section, value, false, body}, {:section, value, true, inverse}]
    end
  end

  defp program(:noop, _state), do: []
  defp program(%{body: body}, state), do: statements(body, state)

  defp inverse(:noop, _state), do: nil

  defp inverse(%{chained?: true, body: [block]}, state),
    do: {:chained, hd(statement(block, state))}

  defp inverse(program, state), do: program(program, state)

  defp else_body(inverse, state) do
    case inverse(inverse, state) do
      {:chained, statement} -> [statement]
      body -> body
    end
  end

  # In a condition, Braces.Handlebars.ConversionHelpers' and, or and not are the IR's, with each side tested as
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
  defp call(%{original: {:handlebars_path, path}, params: [], hash: nil}, state) do
    name = List.first(path.parts)

    if simple?(path) and MapSet.member?(state.helpers, name),
      do: {:call, name, [], []},
      else: expression({:handlebars_path, path}, state)
  end

  defp call(%{original: {:handlebars_path, path}} = node, state) do
    unless simple?(path), do: unsupported("#{path.original} isn't a helper's name", node)

    case {hd(path.parts), node.params, node.hash} do
      {"lookup", [object, key], nil} ->
        lookup(object, key, node, state)

      {name, params, hash} ->
        {:call, name, Enum.map(params, &expression(&1, state)), hash(hash, state)}
    end
  end

  # {{"first name"}} reads the key, as {{[first name]}} does.
  defp call(%{original: {:literal, value}, params: [], hash: nil}, _state)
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

  defp hash(pairs, state),
    do: Enum.map(pairs, fn {key, value} -> {key, expression(value, state)} end)

  defp expression({:handlebars_call, call}, state), do: call(call, state)
  defp expression({:literal, _value} = literal, _state), do: literal
  defp expression(:undefined, _state), do: {:literal, nil}

  defp expression({:handlebars_path, %{dynamic?: true} = path}, _state),
    do: unsupported("A path on a helper's result, (helper).field, isn't supported", path)

  defp expression({:handlebars_path, %{data: true} = path}, state), do: data(path, state)

  defp expression({:handlebars_path, path}, state) do
    parts = path.parts

    case {path.depth, path.this, parts, param(state.frames, List.first(parts), 0)} do
      {0, false, [_name | rest], {:value, _up}} -> {:path, {:local, hd(parts)}, rest}
      {0, false, [_name], {:key, up}} -> {:loop, :key, up}
      {0, _this, parts, _param} -> {:path, :this, parts}
      {depth, _this, parts, _param} -> {:path, {:up, depth}, parts}
    end
  end

  defp expression(_node, _state), do: unsupported("This expression isn't supported", nil)

  @loop %{"index" => :index0, "first" => :first, "last" => :last, "key" => :key}

  defp data(%{parts: ["root" | parts], depth: 0}, _state),
    do: {:path, :root, parts}

  defp data(%{parts: [name], depth: depth} = path, state)
       when is_map_key(@loop, name) do
    if Enum.count(state.frames, & &1.loop) <= depth,
      do: unsupported("@#{name} is only set inside {{#each}}", path)

    {:loop, @loop[name], depth}
  end

  defp data(%{parts: [name], depth: 0}, _state), do: {:data, name}

  defp data(%{parts: ["root" | _]} = path, _state),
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

  defp simple?(%{data: false, depth: 0, this: false, parts: [_name], dynamic?: false}), do: true
  defp simple?(_path), do: false

  defp partial_name(%{name: {:path, %{data: false, parts: [name]}}}), do: name
  defp partial_name(%{name: {:literal, name}}), do: name

  defp partial_name(partial),
    do: unsupported("A partial named by a value isn't supported", partial)

  defp unsupported(description, node), do: throw({:unsupported, description, node})
end
