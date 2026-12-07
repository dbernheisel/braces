defmodule Braces.IR.Templates do
  @moduledoc false
  # Puts a template's layout and the templates it includes into it, so it renders on its
  # own: Braces.Template compiles a template with the `templates:` it's given this way.
  #
  # A template that extends a layout, `{:extends, name, body, rest}`, becomes the layout, with
  # each of its blocks replaced by the template's block of that name, if it has one, through
  # as many layouts as extend others. `:super` in a block is the block it replaces. What the
  # template has outside its blocks is, with `rest: :ignore`, dropped but for the variables it
  # sets, which the layout sees, as in Jinja; with `rest: :block`, the layout's block with no
  # name, as in LiquidJS.
  #
  # `{:include, name, bindings, scope}` becomes the template it names, with its variables
  # renamed apart from the including template's, and `bindings` set first. By `scope`, it
  # sees:
  #
  #   * `:context`: the including template's data and variables; the variables it sets are
  #     its own, as in Jinja.
  #   * `:shared`: the same, and the variables it sets are set after it, as Liquid's include.
  #   * `:isolated`: only its bindings, as Liquid's render, and Jinja's `without context`.
  #
  # A template that the including one reads a variable from wasn't read knowing it was set,
  # so the reading is a path into the data, `{:path, :root, [name | _]}`: such a path, for a
  # variable set where the template is included, becomes the variable.

  alias Braces.IR

  @doc """
  The template with its layout and includes resolved, each template named by a literal
  string loaded with `load`, a function of a name giving `{:ok, %Braces.IR{}}` or
  `{:error, description}`, or `:missing`.
  """
  def resolve(%IR{} = ir, load) do
    state = %{load: load, truth: ir.truth, stack: [], count: 0, loc: nil}

    try do
      {body, _env, _state} = statements(ir.body, %{visible: %{}, isolated: false}, state)
      mutable_lists = ir.language == :jinja and Braces.Jinja.MutableList.used?(body)
      {:ok, %{ir | body: body, mutable_lists: mutable_lists}}
    catch
      {:template_error, description, loc} ->
        loc = if loc, do: %{start: loc}
        {:error, Braces.ParseError.exception(description: description, loc: loc)}
    end
  end

  @doc "Whether a template extends a layout, includes one, or has blocks."
  def templates?(%IR{body: body}), do: templates?(body)
  def templates?({:extends, _name, _body, _rest}), do: true
  def templates?({:macro_import, _name, _bindings, _context}), do: true
  def templates?({:twig_embed, _include, _body}), do: true
  def templates?({:hubl_module, _name, _path, _fields}), do: true
  def templates?({:include, _name, _bindings, _scope}), do: true
  def templates?({:include, _name, _bindings, _scope, :ignore_missing}), do: true
  def templates?({:liquid_render_for, _name, _collection, _alias, _bindings}), do: true
  def templates?({:block, _name, _body}), do: true
  def templates?(:super), do: true
  def templates?(list) when is_list(list), do: Enum.any?(list, &templates?/1)

  def templates?(tuple) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.any?(&templates?/1)

  def templates?(_other), do: false

  ## Statements, with the variables a template included here reads as data: `env.visible`,
  ## each name to the variable it is.

  defp statements(body, env, state) do
    {body, env, state} =
      Enum.reduce(body, {[], env, state}, fn statement, {acc, env, state} ->
        {statements, env, state} = statement(statement, env, state)
        {Enum.reverse(statements, acc), env, state}
      end)

    {Enum.reverse(body), env, state}
  end

  defp statement({:at, loc, statement}, env, state) do
    {statements, env, inner} = statement(statement, env, %{state | loc: loc})

    case statements do
      [single] -> {[{:at, loc, single}], env, %{inner | loc: state.loc}}
      many -> {many, env, %{inner | loc: state.loc}}
    end
  end

  # A block is written in place; the variables it sets are its own.
  defp statement({:block, _name, body}, env, state) do
    {body, _env, state} = statements(body, env, state)
    {body, env, state}
  end

  defp statement({:extends, name, body, rest}, env, state) do
    name = template_name(name, "extends", state)
    {before, blocks} = child(body, rest)
    {layout, state} = layout(name, blocks, state)
    {before, env, state} = statements(before, env, state)
    {layout, env, state} = statements(layout, env, state)
    {before ++ layout, env, state}
  end

  defp statement({:twig_embed, {:include, name, bindings, scope}, body}, env, state) do
    name = template_name(name, "embeds", state)
    {ir, state} = load(name, state)
    embed(ir, name, bindings, scope, body, env, state)
  end

  defp statement(
         {:twig_embed, {:include, names, bindings, scope, :ignore_missing}, body},
         env,
         state
       ) do
    case load_optional(names, state) do
      :missing -> {[], env, state}
      {ir, name, state} -> embed(ir, name, bindings, scope, body, env, state)
    end
  end

  defp statement({:hubl_module, _name, path, fields}, env, state) do
    fields = Enum.map(fields, fn {name, expression} -> {{:literal, name}, expression} end)
    statement({:include, {:literal, path}, [{"module", {:map, fields}}], :context}, env, state)
  end

  defp statement({:include, name, bindings, scope}, env, state) do
    name = template_name(name, "includes", state)
    {ir, state} = load(name, state)
    include(ir, name, bindings, scope, env, state)
  end

  defp statement({:include, names, bindings, scope, :ignore_missing}, env, state) do
    case load_optional(names, state) do
      :missing -> {[], env, state}
      {ir, name, state} -> include(ir, name, bindings, scope, env, state)
    end
  end

  defp statement({:macro_import, path, bindings, context?}, env, state) do
    name = template_name(path, "imports", state)
    {ir, state} = load(name, state)
    inner = %{visible: if(context?, do: env.visible, else: %{}), isolated: false}
    {body, _inner, state} = statements(ir.body, inner, %{state | stack: [name | state.stack]})
    {[{:macro_module, body, bindings, context?}], env, %{state | stack: tl(state.stack)}}
  end

  defp statement({:liquid_render_for, path, collection, alias_name, bindings}, env, state) do
    name = template_name(path, "renders", state)
    {ir, state} = load(name, state)
    count = state.count + 1
    item = "__render_item_#{count}"
    loop = "__render_loop_#{count}"

    assigns =
      for {{key, value}, index} <- Enum.with_index(bindings),
          do: {key, "__render_arg_#{count}_#{index}", visible(value, env)}

    inputs =
      assigns
      |> Map.new(fn {key, local, _value} -> {key, local} end)
      |> Map.put(alias_name, item)
      |> Map.put("forloop", loop)

    renames = renames(ir.body, "_render#{count}")
    visible = Map.merge(renames, inputs)
    inner = %{visible: visible, isolated: true}
    renames = Map.merge(renames, Map.take(inputs, Map.keys(renames)))
    body = ir.body |> rename(renames) |> relocate(state.loc)

    {body, _inner, state} =
      statements(body, inner, %{state | count: count, stack: [name | state.stack]})

    body = [{:assign, loop, {:loop, :object, 0}} | body]
    bindings = Enum.map(assigns, fn {_key, local, value} -> {local, value} end)
    node = {:liquid_render_loop, visible(collection, env), {:item, item}, bindings, body}
    {[node], env, %{state | stack: tl(state.stack)}}
  end

  defp statement({:liquid_ifchanged, body}, env, state) do
    {body, env, state} = statements(body, env, state)
    {[{:liquid_ifchanged, body}], env, state}
  end

  defp statement({:macro, name, params, body}, env, state) do
    inner = Enum.reduce(params, env, fn {param, _default}, env -> set(env, param) end)
    {body, _inner, state} = statements(body, inner, state)
    {[{:macro, name, params, body}], env, state}
  end

  defp statement(:super, _env, state),
    do: throw({:template_error, "super() is outside a block that replaces another", state.loc})

  defp statement({:if, branches, else_body}, env, state) do
    {branches, state} =
      Enum.map_reduce(branches, state, fn {condition, body}, state ->
        {body, _env, state} = statements(body, env, state)
        {{visible(condition, env), body}, state}
      end)

    {else_body, state} = optional(else_body, env, state)
    {[{:if, branches, else_body}], env, state}
  end

  defp statement({:for, list, bind, body, else_body, context?}, env, state) do
    {body, _env, state} = statements(body, bound(env, bind), state)
    {else_body, state} = optional(else_body, env, state)
    {[{:for, visible(list, env), bind, body, else_body, context?}], env, state}
  end

  defp statement({:with, value, bind, body, else_body, context?}, env, state) do
    {body, _env, state} = statements(body, bound(env, bind), state)
    {else_body, state} = optional(else_body, env, state)
    {[{:with, visible(value, env), bind, body, else_body, context?}], env, state}
  end

  defp statement({:section, value, inverted, body}, env, state) do
    {body, _env, state} = statements(body, env, state)
    {[{:section, visible(value, env), inverted, body}], env, state}
  end

  defp statement({:assign, name, value}, env, state),
    do: {[{:assign, name, visible(value, env)}], set(env, name), state}

  defp statement({:capture, name, body}, env, state) do
    {body, _env, state} = statements(body, env, state)
    {[{:capture, name, body}], set(env, name), state}
  end

  defp statement({:autoescape, value, body}, env, state) do
    {body, _env, state} = statements(body, env, state)
    {[{:autoescape, visible(value, env), body}], env, state}
  end

  defp statement({:output, value, escape}, env, state),
    do: {[{:output, visible(value, env), escape}], env, state}

  defp statement(other, env, state), do: {[other], env, state}

  defp embed(ir, name, bindings, scope, body, env, state) do
    {before, blocks} = child(body, :ignore)
    {layout, state} = layout(name, blocks, state, ir)
    include(%{ir | body: before ++ layout}, name, bindings, scope, env, state)
  end

  defp include(ir, name, bindings, scope, env, state) do
    count = state.count + 1
    state = %{state | count: count}

    assigns =
      for {{binding, value}, i} <- Enum.with_index(bindings),
          do: {binding, "#{binding}_with#{count}_#{i}", visible(value, env)}

    renames = if scope == :shared, do: %{}, else: renames(ir.body, "_include#{count}")
    body = ir.body |> rename(renames) |> relocate(state.loc)

    visible =
      if(scope == :isolated, do: %{}, else: env.visible)
      |> Map.merge(Map.new(assigns, fn {binding, local, _value} -> {binding, local} end))

    inner = %{visible: visible, isolated: scope == :isolated}
    {body, inner, state} = statements(body, inner, %{state | stack: [name | state.stack]})
    state = %{state | stack: tl(state.stack)}

    env =
      if scope == :shared,
        do: %{env | visible: Map.merge(env.visible, Map.take(inner.visible, set_names(ir.body)))},
        else: env

    {Enum.map(assigns, fn {_binding, local, value} -> {:assign, local, value} end) ++ body, env,
     state}
  end

  defp optional(nil, _env, state), do: {nil, state}

  defp optional(body, env, state) do
    {body, _env, state} = statements(body, env, state)
    {body, state}
  end

  # A variable set here is seen by name by a template included after it. Jinja's reader names
  # a variable set in a loop `name_loopN`.
  defp set(env, name),
    do: %{env | visible: Map.put(env.visible, String.replace(name, ~r/_loop\d+\z/, ""), name)}

  defp bound(env, {:item, name}), do: set(env, name)
  defp bound(env, {:pair, key, value}), do: env |> set(key) |> set(value)
  defp bound(env, _bind), do: env

  # An expression with the paths into the data for variables made the variables, and, in an
  # isolated template, other paths into the data and contexts nothing.
  defp visible({:path, :root, [name | segments]} = path, env) when is_binary(name) do
    case env.visible do
      %{^name => local} -> {:path, {:local, local}, visible(segments, env)}
      _visible -> if env.isolated, do: {:literal, nil}, else: path
    end
  end

  defp visible({:path, base, _segments}, %{isolated: true})
       when base in [:root, :this, :search] or (is_tuple(base) and elem(base, 0) == :up),
       do: {:literal, nil}

  defp visible(tuple, env) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.map(&visible(&1, env)) |> List.to_tuple()

  defp visible(list, env) when is_list(list), do: Enum.map(list, &visible(&1, env))
  defp visible(other, _env), do: other

  ## Layouts

  # What a template that extends a layout has outside its blocks, to render before the
  # layout, and its blocks, by name, the outside as the block with no name when `rest` says.
  defp child(body, rest) do
    blocks = blocks(body)
    outside = outside(body)

    case rest do
      :ignore -> {Enum.filter(outside, &sets?/1), blocks}
      :block -> {[], Map.put_new(blocks, nil, outside)}
    end
  end

  defp sets?({:at, _loc, statement}), do: sets?(statement)
  defp sets?({kind, _name, _value}), do: kind in [:assign, :capture]
  defp sets?(_statement), do: false

  # Each block of a body, nested ones too, by name: the first of a name.
  defp blocks(body) do
    body
    |> Enum.flat_map(&block_list/1)
    |> Enum.reverse()
    |> Map.new()
  end

  defp block_list({:at, _loc, statement}), do: block_list(statement)

  defp block_list({:twig_embed, _, _}), do: []

  defp block_list({:block, name, body}), do: [{name, body} | Enum.flat_map(body, &block_list/1)]

  defp block_list(tuple) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.flat_map(&block_list/1)

  defp block_list(list) when is_list(list), do: Enum.flat_map(list, &block_list/1)
  defp block_list(_other), do: []

  defp outside(body), do: Enum.reject(body, &block?/1)

  defp block?({:at, _loc, statement}), do: block?(statement)
  defp block?({:block, _name, _body}), do: true
  defp block?(_statement), do: false

  # A layout, with `blocks` in place of its own. A layout that extends another gives that one
  # its blocks with these in their place, `:super` in these being its own.
  defp layout(name, blocks, state) do
    {ir, state} = load(name, state)
    layout(name, blocks, state, ir)
  end

  defp layout(name, blocks, state, ir) do
    case Enum.split_while(ir.body, &(not extends?(&1))) do
      {before, [extends | after_extends]} ->
        {:extends, parent, body, rest} = strip_at(extends)
        parent = template_name(parent, "extends", state)
        {outside, own} = child(body ++ after_extends, rest)
        blocks = combine(own, blocks)
        {layout, state} = layout(parent, blocks, %{state | stack: [name | state.stack]})
        {before ++ outside ++ layout, %{state | stack: tl(state.stack)}}

      {body, []} ->
        {fill(body, blocks), state}
    end
  end

  defp extends?(statement), do: match?({:extends, _, _, _}, strip_at(statement))

  defp strip_at({:at, _loc, statement}), do: strip_at(statement)
  defp strip_at(statement), do: statement

  # A layout's blocks, `own`, with the ones that replace them.
  defp combine(own, blocks) do
    Map.merge(own, blocks, fn _name, own, block -> supers(block, own) end)
  end

  # Replaces each block of `body` with the one of its name in `blocks`, if there's one.
  defp fill(body, blocks) when is_list(body), do: Enum.flat_map(body, &fill_statement(&1, blocks))

  defp fill_statement({:at, loc, statement}, blocks) do
    case fill_statement(statement, blocks) do
      [single] -> [{:at, loc, single}]
      many -> many
    end
  end

  defp fill_statement({:block, name, default}, blocks) do
    default = fill(default, blocks)

    case Map.fetch(blocks, name) do
      {:ok, block} -> [{:block, name, block |> supers(default) |> fill(Map.delete(blocks, name))}]
      :error -> [{:block, name, default}]
    end
  end

  defp fill_statement({:twig_embed, _, _} = embed, _blocks), do: [embed]

  defp fill_statement(tuple, blocks) when is_tuple(tuple),
    do: [tuple |> Tuple.to_list() |> Enum.map(&fill_any(&1, blocks)) |> List.to_tuple()]

  defp fill_statement(other, _blocks), do: [other]

  defp fill_any(list, blocks) when is_list(list) do
    if Enum.all?(list, &statement?/1), do: fill(list, blocks), else: list
  end

  defp fill_any(other, _blocks), do: other

  # Whether a term is a statement of a body, rather than a branch, binding or expression.
  defp statement?({:at, _loc, _statement}), do: true
  defp statement?({kind, _}) when kind in [:text], do: true

  defp statement?(tuple) when is_tuple(tuple),
    do:
      elem(tuple, 0) in [
        :output,
        :if,
        :for,
        :with,
        :section,
        :assign,
        :capture,
        :block,
        :extends,
        :include
      ]

  defp statement?(control), do: control in [:break, :continue, :super]

  # `body` with :super as `default`.
  defp supers(body, default) when is_list(body),
    do: Enum.flat_map(body, &super_statement(&1, default))

  defp super_statement(:super, default), do: default

  defp super_statement({:at, loc, :super}, default),
    do: Enum.map(default, &{:at, loc, strip_at(&1)})

  defp super_statement({:block, _name, _body} = block, _default), do: [block]

  defp super_statement({:twig_embed, _, _} = embed, _default), do: [embed]

  defp super_statement(tuple, default) when is_tuple(tuple),
    do: [tuple |> Tuple.to_list() |> Enum.map(&super_any(&1, default)) |> List.to_tuple()]

  defp super_statement(other, _default), do: [other]

  defp super_any(list, default) when is_list(list) do
    if list != [] and Enum.all?(list, &statement?/1), do: supers(list, default), else: list
  end

  defp super_any(other, _default), do: other

  ## Loading

  defp template_name({:literal, name}, _verb, _state) when is_binary(name), do: name

  defp template_name(_name, verb, state),
    do:
      throw(
        {:template_error, "The template #{verb} a template named by a value, not a string",
         state.loc}
      )

  defp load_optional({:list, names}, state) do
    names = Enum.map(names, &template_name(&1, "includes", state))
    Enum.find_value(names, :missing, &load_optional_name(&1, state))
  end

  defp load_optional(name, state) do
    load_optional_name(template_name(name, "includes", state), state) || :missing
  end

  defp load_optional_name(name, state) do
    case load(name, state, :ignore_missing) do
      :missing -> nil
      {ir, state} -> {ir, name, state}
    end
  end

  defp load(name, state, missing \\ :required) do
    if name in state.stack do
      throw({:template_error, "\"#{name}\" includes or extends itself", state.loc})
    end

    case state.load.(name) do
      {:ok, %IR{truth: truth} = ir} when truth == state.truth ->
        {ir, state}

      {:ok, %IR{language: language}} ->
        throw(
          {:template_error,
           "\"#{name}\" is #{language}, whose values are true and false differently", state.loc}
        )

      :missing when missing == :ignore_missing ->
        :missing

      :missing ->
        throw({:template_error, "\"#{name}\" isn't one of the templates given", state.loc})

      {:error, description} ->
        throw({:template_error, description, state.loc})
    end
  end

  ## Renaming an included template's variables

  defp renames(body, suffix) do
    body |> set_names() |> Map.new(&{&1, &1 <> suffix})
  end

  # The variables a body sets or binds.
  defp set_names(body) do
    body |> names([]) |> Enum.uniq()
  end

  defp names({:assign, name, value}, acc), do: names(value, [name | acc])
  defp names({:capture, name, body}, acc), do: names(body, [name | acc])
  defp names({:item, name}, acc), do: [name | acc]
  defp names({:pair, key, value}, acc), do: [key, value | acc]

  defp names(tuple, acc) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.reduce(acc, &names/2)

  defp names(list, acc) when is_list(list), do: Enum.reduce(list, acc, &names/2)
  defp names(_other, acc), do: acc

  defp rename(term, renames) when renames == %{}, do: term
  defp rename({:local, name}, renames), do: {:local, Map.get(renames, name, name)}

  defp rename({:assign, name, value}, renames),
    do: {:assign, Map.get(renames, name, name), rename(value, renames)}

  defp rename({:capture, name, body}, renames),
    do: {:capture, Map.get(renames, name, name), rename(body, renames)}

  defp rename({:item, name}, renames), do: {:item, Map.get(renames, name, name)}

  defp rename({:pair, key, value}, renames),
    do: {:pair, Map.get(renames, key, key), Map.get(renames, value, value)}

  defp rename(tuple, renames) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.map(&rename(&1, renames)) |> List.to_tuple()

  defp rename(list, renames) when is_list(list), do: Enum.map(list, &rename(&1, renames))
  defp rename(other, _renames), do: other

  # An included template's statements, placed where it's included, for errors.
  defp relocate(body, nil), do: body
  defp relocate({:at, _loc, statement}, loc), do: {:at, loc, relocate(statement, loc)}

  defp relocate(tuple, loc) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.map(&relocate(&1, loc)) |> List.to_tuple()

  defp relocate(list, loc) when is_list(list), do: Enum.map(list, &relocate(&1, loc))
  defp relocate(other, _loc), do: other
end
