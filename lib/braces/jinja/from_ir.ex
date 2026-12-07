defmodule Braces.Jinja.FromIR do
  @moduledoc false
  # Prints a Braces.IR as Jinja, Django, Nunjucks, Twig or Tera.
  #
  # Jinja has no context: a loop names its element, and the data's names stay. So the printer
  # keeps the IR's contexts as the expressions they hold: the data, `nil`, or a loop's element,
  # `item`, and writes a path from the context as a path from that expression. A `with` is an
  # `if`, its value written wherever the IR reads its context.

  alias Braces.{ConversionError, IR}

  def print(%IR{} = ir, dialect, opts \\ []) do
    ir = IR.liquid_properties(ir)

    state = %{
      dialect: dialect,
      truth: ir.truth,
      escape: dialect != :hubl and Keyword.get(opts, :escape, true),
      contexts: [nil],
      locals: %{},
      loops: [],
      names: names(ir.body, MapSet.new())
    }

    {:ok, ir.body |> variables(state) |> IO.iodata_to_binary()}
  catch
    {:unsupported, description} ->
      {:error, ConversionError.exception(description: description, loc: nil)}

    {:unsupported, description, loc} ->
      {:error, ConversionError.exception(description: description, loc: %{start: loc})}
  end

  ## Statements

  # Variables the language can't set where the template sets them are written where they're
  # read instead.
  defp variables(body, state) do
    statements(body, state)
  catch
    {:unsupported, description, _loc} = error ->
      if variables?(description), do: inlined(body, state), else: throw(error)

    {:unsupported, description} = error ->
      if variables?(description), do: inlined(body, state), else: throw(error)
  end

  defp inlined(body, state),
    do: %IR{body: body} |> Braces.IR.Inline.inline() |> Map.fetch!(:body) |> statements(state)

  defp variables?(description),
    do:
      description =~
        ~r/has no variables|variables set in a loop|can't capture output/

  defp statements(body, state), do: Enum.map(body, &statement(&1, state))

  # A statement's place in the source, for errors.
  defp statement({:django_cycle, _, _, _, _, _}, _state),
    do: unsupported("Django cycle can't be converted")

  defp statement({:at, loc, statement}, state) do
    statement(statement, state)
  catch
    {:unsupported, description} -> throw({:unsupported, description, loc})
  end

  defp statement({:text, text}, state), do: text(text, state)

  defp statement({:output, {:macro_call, name, args, kwargs, {params, body}}, _escape}, state) do
    unless state.dialect in [:jinja, :hubl, :nunjucks],
      do: unsupported("#{name(state)} has no {% call %}")

    params = if params == [], do: "", else: ["(", Enum.intersperse(params, ", "), ")"]

    [
      tag(["call", params, " ", macro_call(name, args, kwargs, state)]),
      statements(body, state),
      tag("endcall")
    ]
  end

  defp statement({:output, expression, escape}, state) do
    value = expression(expression, state)

    value =
      cond do
        escape == state.escape -> value
        escape -> [value, "|", filter_name("escape", state)]
        true -> [value, "|", if(state.dialect == :twig, do: "raw", else: "safe")]
      end

    ["{{ ", value, " }}"]
  end

  defp statement({:autoescape, value, body}, %{dialect: :jinja} = state) do
    [
      "{% autoescape ",
      expression(value, state),
      " %}",
      statements(body, %{state | escape: :dynamic}),
      "{% endautoescape %}"
    ]
  end

  defp statement({:autoescape, _value, _body}, state),
    do: unsupported("#{name(state)} can't preserve runtime autoescaping")

  defp statement({:liquid_ifchanged, _body}, state),
    do: unsupported("#{name(state)} can't preserve Liquid ifchanged")

  defp statement({:liquid_render_for, _, _, _, _}, state),
    do: unsupported("#{name(state)} can't preserve Liquid render … for")

  # Django's {% if %} has no parentheses: a condition it can't write in one tag is written as
  # ifs inside ifs, each body and else written where the condition leads to it.
  defp statement({:if, branches, else_body} = statement, %{dialect: :django} = state) do
    if_tags(branches, else_body, state)
  catch
    {:unsupported, "Django can't " <> grouping} = error ->
      nested = nest(statement, state)

      if String.starts_with?(grouping, ["group", "negate"]) and nested != [statement],
        do: statements(nested, state),
        else: throw(error)
  end

  defp statement({:if, branches, else_body}, state), do: if_tags(branches, else_body, state)

  defp statement({:for, list, bind, body, else_body, context?}, state) do
    {list, filter} =
      case list do
        {:select, list, ^bind, condition} when state.dialect in [:jinja, :hubl] ->
          {list, condition}

        {:select, _list, _bind, _condition} ->
          unsupported("#{name(state)} has no loop filters, for … if …")

        list ->
          {list, nil}
      end

    # Django has no reverse filter, and loops `reversed`.
    {list, reversed} =
      case {state.dialect, list, bind} do
        {:django, {:call, "reverse", [list], []}, {:pair, _key, _value}} ->
          unsupported(
            "Django can't reverse a loop over a map's items: #{IO.iodata_to_binary(expression(list, state))}"
          )

        {:django, {:call, "reverse", [list], []}, _bind} ->
          {list, " reversed"}

        _other ->
          {list, ""}
      end

    list_source = expression(list, state)
    # A loop that reads its key names it.
    bind = if bind == nil and reads_key?(body), do: {:pair, "key", "item"}, else: bind
    {names, inner, saved} = bind(bind, list_source, context?, state, body)
    empty = if state.dialect == :django, do: "empty", else: "else"
    filter = if filter, do: [" if ", condition(filter, inner)], else: []

    else_part =
      case else_body do
        nil -> []
        else_body -> [tag(empty), statements(else_body, state)]
      end

    case {bind, state.dialect} do
      # Jinja loops over a map's items, and a list has none: a loop for each, with a list's
      # index as its key. Twig gives a list's index as its key.
      {{:pair, _key, _value}, dialect} when dialect != :twig ->
        [key, ", ", item] = names
        list = group(list_source)

        {mapping, items, index_open, index_close} =
          case dialect do
            :django ->
              {list <> ".items", ".items", tag("with #{key}=forloop.counter0"), tag("endwith")}

            :nunjucks ->
              {list <> " is mapping", "", tag("set #{key} = loop.index0"), []}

            :tera ->
              {list <> " is object", "", tag("set #{key} = loop.index0"), []}

            _jinja ->
              {list <> " is mapping", ".items()", tag("set #{key} = loop.index0"), []}
          end

        [
          tag("if " <> mapping),
          tag(["for ", names, " in ", list, items, filter]),
          [saved, statements(body, inner)],
          else_part,
          tag("endfor"),
          tag("else"),
          tag(["for ", item, " in ", list, filter]),
          index_open,
          [saved, statements(body, inner)],
          index_close,
          else_part,
          tag("endfor"),
          tag("endif")
        ]

      _other ->
        [
          tag(["for ", names, " in ", list_source, reversed, filter]),
          [saved, statements(body, inner)],
          else_part,
          tag("endfor")
        ]
    end
  end

  defp statement({:with, value, bind, body, else_body, context?}, state) do
    source = IO.iodata_to_binary(expression(value, state))
    inner = if bind, do: put_local(state, bind, source), else: state
    inner = if context?, do: %{inner | contexts: [source | inner.contexts]}, else: inner

    [
      tag("if " <> IO.iodata_to_binary(condition(value, state))),
      statements(body, inner),
      else_part(else_body, state),
      tag("endif")
    ]
  end

  # A Mustache section: a loop over a list, the value as the context, or nothing.
  defp statement({:section, value, true, body}, state) do
    source = IO.iodata_to_binary(expression(value, state))

    test =
      if state.dialect == :django,
        do: django_not(source, %{state | truth: :mustache}),
        else: "not " <> group(mustache_truth(source, state))

    [tag("if " <> test), statements(body, state), tag("endif")]
  end

  defp statement({:section, value, false, body}, state) do
    source = IO.iodata_to_binary(expression(value, state))
    {name, inner, saved} = bind(nil, source, true, state, body)

    [
      tag("if " <> list_test(source, state)),
      tag(["for ", name, " in ", source]),
      saved,
      statements(body, inner),
      tag("endfor"),
      # Handlebars renders a section of true in the context it's in.
      tag(elif(state) <> true_test(source, state)),
      statements(body, state),
      tag(elif(state) <> mustache_truth(source, state)),
      statements(body, %{state | contexts: [source | state.contexts]}),
      tag("endif")
    ]
  end

  # Jinja's and Django's with, and Twig's with a map; the others write the values in place.
  # A with with no names, which Django can't write: its body, when it sets no variables.
  defp statement({:let, [], body}, %{dialect: :django} = state), do: statements(body, state)

  defp statement({:let, bindings, body}, %{dialect: dialect} = state)
       when dialect in [:jinja, :hubl, :django, :twig] do
    inner =
      Enum.reduce(bindings, state, fn {name, _value}, inner -> put_local(inner, name, name) end)

    pairs =
      Enum.map(bindings, fn {name, value} ->
        value = expression(value, state)

        case dialect do
          :django -> [name, "=", value]
          :twig -> [name, ": ", value]
          _jinja -> [name, " = ", value]
        end
      end)

    open =
      case dialect do
        :django -> ["with ", Enum.intersperse(pairs, " ")]
        :twig -> ["with {", Enum.intersperse(pairs, ", "), "}"]
        _jinja -> ["with ", Enum.intersperse(pairs, ", ")]
      end

    [tag(open), statements(body, inner), tag("endwith")]
  end

  # Nunjucks and Tera have no with: its values are written where they're read.
  defp statement({:let, _bindings, _body}, state),
    do: unsupported("#{name(state)} has no variables for a block")

  defp statement({:assign, name, value}, state) do
    cond do
      state.dialect == :django ->
        unsupported("Django has no variables")

      state.loops != [] and state.dialect != :tera ->
        unsupported("#{name(state)}'s variables set in a loop stay in the loop")

      true ->
        tag([
          "set",
          if(state.loops != [], do: "_global", else: ""),
          " ",
          name,
          " = ",
          expression(value, state)
        ])
    end
  end

  defp statement({:capture, name, body}, state) do
    cond do
      state.dialect in [:django, :tera] ->
        unsupported("#{name(state)} can't capture output in a variable")

      state.loops != [] ->
        unsupported("#{name(state)}'s variables set in a loop stay in the loop")

      true ->
        [tag("set " <> name), statements(body, state), tag("endset")]
    end
  end

  defp statement(control, state) when control in [:break, :continue] do
    if state.dialect in [:jinja, :tera],
      do: tag(Atom.to_string(control)),
      else: unsupported("#{name(state)} loops can't #{control}")
  end

  defp statement({:extends, name, body, rest}, state) do
    outside = Enum.reject(body, &(block?(&1) or blank_text?(&1)))

    cond do
      Enum.any?(body, &match?({:block, nil, _}, strip_at(&1))) or
          (rest == :block and outside != []) ->
        unsupported("#{name(state)} layouts have no block without a name")

      true ->
        [tag(["extends ", expression(name, state)]), statements(body, state)]
    end
  end

  defp statement({:block, nil, _body}, state),
    do: unsupported("#{name(state)} layouts have no block without a name")

  defp statement({:block, name, body}, state),
    do: [tag("block " <> name), statements(body, state), tag("endblock")]

  defp statement({:cycle, _group, _values, _escape}, state),
    do: unsupported("#{name(state)} has no cycle outside a loop's loop.cycle")

  defp statement({:counter, name, _kind}, state),
    do: unsupported("#{name(state)} has no counters: #{name} can't be converted")

  defp statement({:tablerow, _list, _bind, _cols, _body}, state),
    do: unsupported("#{name(state)} has no tablerow")

  defp statement({:macro_import, path, bindings, context?}, %{dialect: dialect} = state)
       when dialect in [:jinja, :nunjucks, :twig] do
    path = expression(path, state)
    context = if context?, do: " with context", else: ""

    case bindings do
      {:namespace, alias_name} ->
        tag(["import ", path, " as ", alias_name, context])

      {:names, names} ->
        imports =
          Enum.map_intersperse(names, ", ", fn
            {name, name} -> name
            {name, alias_name} -> [name, " as ", alias_name]
          end)

        tag(["from ", path, " import ", imports, context])
    end
  end

  defp statement({:macro_import, _, _, _}, state),
    do: unsupported("#{name(state)} can't preserve macro imports")

  defp statement({:macro, name, params, body}, state) do
    unless state.dialect in [:jinja, :hubl, :nunjucks, :twig],
      do: unsupported("#{name(state)} has no macros: #{name} can't be converted")

    params =
      Enum.map_intersperse(params, ", ", fn
        {param, nil} ->
          param

        {param, default} ->
          [param, if(state.dialect == :twig, do: " = ", else: "="), expression(default, state)]
      end)

    [tag(["macro ", name, "(", params, ")"]), statements(body, state), tag("endmacro")]
  end

  defp statement(:super, state) do
    case state.dialect do
      :django -> "{{ block.super }}"
      :twig -> "{{ parent() }}"
      _dialect -> "{{ super() }}"
    end
  end

  defp statement({:partial, name, _indent}, _state) when not is_binary(name),
    do: unsupported("A dynamic Mustache partial can't be converted")

  defp statement(instruction, _state)
       when elem(instruction, 0) in [:mustache_parent, :mustache_block],
       do: unsupported("Mustache inheritance through runtime partials can't be converted")

  defp statement({:partial, name, _indent}, _state),
    do: unsupported("Runtime partial #{name} can't be converted")

  defp statement({:twig_embed, include, body}, %{dialect: :twig} = state) do
    [tag(["embed ", twig_include_args(include, state)]), statements(body, state), tag("endembed")]
  end

  defp statement({:twig_embed, _, _}, state),
    do: unsupported("#{name(state)} can't preserve Twig embed")

  defp statement({:hubl_module, name, path, fields}, %{dialect: :hubl} = state) do
    fields = Enum.map(fields, fn {key, value} -> [", ", key, "=", expression(value, state)] end)

    tag([
      "module ",
      expression({:literal, name}, state),
      " path=",
      expression({:literal, path}, state),
      fields
    ])
  end

  defp statement({:hubl_module, _, _, _}, state),
    do: unsupported("#{name(state)} can't preserve HubL modules")

  defp statement({:include, _, _, _, :ignore_missing} = include, %{dialect: :twig} = state),
    do: tag(["include ", twig_include_args(include, state)])

  defp statement({:include, name, [], scope, :ignore_missing}, %{dialect: :jinja} = state) do
    context = if scope == :isolated, do: " without context", else: ""
    tag(["include ", expression(name, state), " ignore missing", context])
  end

  defp statement({:include, _, _, _, :ignore_missing}, state),
    do: unsupported("#{name(state)} can't preserve include ignore missing")

  defp statement({:include, _, _, _} = include, %{dialect: :twig} = state),
    do: tag(["include ", twig_include_args(include, state)])

  defp statement({:include, name, bindings, scope}, state) do
    name = expression(name, state)
    pairs = Enum.map(bindings, fn {key, value} -> {key, expression(value, state)} end)

    case {state.dialect, pairs, scope} do
      {:django, pairs, scope} ->
        with_args = Enum.map(pairs, fn {key, value} -> [" ", key, "=", value] end)
        only = if scope == :isolated, do: " only", else: ""
        tag(["include ", name, if(pairs == [], do: "", else: [" with" | with_args]), only])

      {:jinja, [], :isolated} ->
        tag(["include ", name, " without context"])

      {_dialect, [], :isolated} ->
        unsupported("#{name(state)}'s includes see the including template's variables")

      {_dialect, [], _scope} ->
        tag(["include ", name])

      _other ->
        unsupported("#{name(state)} can't give an include its own variables")
    end
  end

  defp twig_include_args({:include, name, bindings, scope}, state),
    do: twig_include_args({:include, name, bindings, scope, :required}, state)

  defp twig_include_args({:include, name, bindings, scope, policy}, state) do
    fields =
      case bindings do
        [] ->
          ""

        pairs ->
          pairs =
            Enum.map_intersperse(pairs, ", ", fn {key, value} ->
              name =
                if key =~ ~r/\A[A-Za-z_]\w*\z/, do: key, else: expression({:literal, key}, state)

              [name, ": ", expression(value, state)]
            end)

          [" with {", pairs, "}"]
      end

    [
      expression(name, state),
      if(policy == :ignore_missing, do: " ignore missing", else: ""),
      fields,
      if(scope == :isolated, do: " only", else: "")
    ]
  end

  defp else_part(nil, _state), do: []
  defp else_part(body, state), do: [tag("else"), statements(body, state)]

  defp block?(statement), do: match?({:block, _name, _body}, strip_at(statement))

  defp strip_at({:at, _loc, statement}), do: strip_at(statement)
  defp strip_at(statement), do: statement

  defp blank_text?(statement) do
    case strip_at(statement) do
      {:text, text} -> String.trim(text) == ""
      _statement -> false
    end
  end

  # The names a loop gives its element, and the state inside it.
  defp if_tags(branches, else_body, state) do
    elif = if state.dialect == :twig, do: "elseif", else: "elif"

    tags =
      branches
      |> Enum.with_index()
      |> Enum.map(fn {{condition, body}, index} ->
        tag = if index == 0, do: "if", else: elif

        [
          tag(tag <> " " <> IO.iodata_to_binary(condition(condition, state))),
          statements(body, state)
        ]
      end)

    [tags, else_part(else_body, state), tag("endif")]
  end

  # An if as ifs of one test each: `if a and b` is `if a` with `if b` inside it, `if a or b`
  # is `if a`, and `if b` in its else, and `not` is pushed to the tests by De Morgan's laws.
  # A condition Django can write in one tag stays one.
  defp nest({:if, [{condition, body} | branches], else_body}, state) do
    else_body =
      case branches do
        [] -> else_body
        branches -> nest({:if, branches, else_body}, state)
      end

    nest(condition, body, else_body, state)
  end

  defp nest(test, body, else_body, state) do
    if writable?(test, state),
      do: [{:if, [{test, body}], else_body}],
      else: split(test, body, else_body, state)
  end

  defp split({:and, a, b}, body, else_body, state),
    do: nest(a, nest(b, body, else_body, state), else_body, state)

  defp split({:or, a, b}, body, else_body, state),
    do: nest(a, body, nest(b, body, else_body, state), state)

  defp split({:not, {:and, a, b}}, body, else_body, state),
    do: nest({:or, {:not, a}, {:not, b}}, body, else_body, state)

  defp split({:not, {:or, a, b}}, body, else_body, state),
    do: nest({:and, {:not, a}, {:not, b}}, body, else_body, state)

  defp split({:not, {:not, a}}, body, else_body, state), do: nest(a, body, else_body, state)
  defp split(test, body, else_body, _state), do: [{:if, [{test, body}], else_body}]

  defp writable?(test, state) do
    condition(test, state)
    true
  catch
    {:unsupported, _description} -> false
  end

  # The loop's names, the state inside it, and the tags that save the loop's variables its
  # inner loops read, where the language names only the innermost loop.
  defp bind(bind, list_source, context?, state, body) do
    {item, key} =
      case bind do
        {:item, name} -> {fresh(name, state), nil}
        {:pair, key, name} -> {fresh(name, state), fresh(key, state)}
        nil -> {fresh("item", state), nil}
      end

    {saved, tags, names} = save_loop(body, MapSet.put(state.names, item), state)

    inner = %{
      state
      | names: names,
        loops: [%{list: list_source, key: key, saved: saved} | state.loops]
    }

    inner = if context?, do: %{inner | contexts: [item | inner.contexts]}, else: inner
    inner = put_local(inner, item, item)

    inner =
      case bind do
        {:item, name} -> put_local(inner, name, item)
        {:pair, key_name, name} -> inner |> put_local(name, item) |> put_local(key_name, key)
        nil -> inner
      end

    names = if key, do: [key, ", ", item], else: item

    {names, inner, tags}
  end

  # Jinja, HubL, Nunjucks and Tera have no loop.parent: a loop sets the variables its inner
  # loops read, {% set loop1_index = loop.index %}, which inner loops see.
  defp save_loop(body, names, %{dialect: dialect} = state)
       when dialect in [:jinja, :hubl, :nunjucks, :tera] do
    level = length(state.loops) + 1

    body
    |> outer_fields(0, MapSet.new())
    |> Enum.filter(&loop_field(&1, state))
    |> Enum.sort()
    |> Enum.reduce({%{}, [], names}, fn field, {saved, tags, names} ->
      native = loop_field(field, state)
      name = fresh_name("loop#{level}_#{native}", names)

      {Map.put(saved, field, name), tags ++ [tag(["set ", name, " = loop.", native])],
       MapSet.put(names, name)}
    end)
  end

  defp save_loop(_body, names, _state), do: {%{}, [], names}

  # The loop variables read from loops inside this one's body.
  defp outer_fields({:loop, field, up}, depth, acc)
       when up == depth and depth > 0 and field != :key,
       do: MapSet.put(acc, field)

  defp outer_fields({:for, list, _bind, body, else_body, _context}, depth, acc) do
    acc = outer_fields(list, depth, acc)
    acc = outer_fields(body, depth + 1, acc)
    outer_fields(else_body, depth, acc)
  end

  defp outer_fields({:section, value, false, body}, depth, acc),
    do: outer_fields(body, depth + 1, outer_fields(value, depth, acc))

  defp outer_fields(list, depth, acc) when is_list(list),
    do: Enum.reduce(list, acc, &outer_fields(&1, depth, &2))

  defp outer_fields(tuple, depth, acc) when is_tuple(tuple),
    do: outer_fields(Tuple.to_list(tuple), depth, acc)

  defp outer_fields(_other, _depth, acc), do: acc

  defp fresh_name(name, names),
    do: if(MapSet.member?(names, name), do: fresh_name(name <> "_", names), else: name)

  defp put_local(state, name, source), do: %{state | locals: Map.put(state.locals, name, source)}

  # A name the template's data doesn't use.
  defp fresh(name, state) do
    if MapSet.member?(state.names, name), do: fresh(name <> "_", state), else: name
  end

  defp text("", _state), do: []

  defp text(text, state) do
    if String.contains?(text, ["{{", "{%", "{#"]) do
      raw = if state.dialect in [:django, :twig], do: "verbatim", else: "raw"

      if String.contains?(text, "end" <> raw),
        do: unsupported("The text holds {% end#{raw} %}"),
        else: [tag(raw), text, tag("end" <> raw)]
    else
      text
    end
  end

  defp tag(inner), do: ["{% ", inner, " %}"]

  ## Conditions: the template's truth, written in the language's.

  # and and or test each side in the template's truth.
  defp condition(expression, state) do
    if boolean?(expression) or elem(expression, 0) in [:and, :or],
      do: expression(expression, state),
      else: truth(IO.iodata_to_binary(expression(expression, state)), state)
  end

  defp truth(x, %{truth: from} = state) do
    to = language_truth(state.dialect)

    if from == to do
      x
    else
      case {state.dialect, from} do
        {dialect, :handlebars} when dialect in [:jinja, :hubl, :nunjucks] and to == :python ->
          "(#{x} or #{x} is mapping)"

        {:tera, :handlebars} ->
          "(#{x} or #{x} is object)"

        {:django, :handlebars} ->
          "#{x} or #{x}.items is not None"

        {dialect, :php} when dialect in [:jinja, :hubl, :tera] ->
          "(#{x} and #{x} != \"0\")"

        {:django, :php} ->
          "#{x} and #{x} != \"0\""

        {:jinja, :javascript} ->
          "(#{x} or #{x} == [] or #{x} == {})"

        {:hubl, :javascript} ->
          "(#{x} or #{x} == [] or #{x} == {})"

        {:tera, :javascript} ->
          "(#{x} or #{x} is iterable)"

        {:django, :liquid} ->
          "#{x} is not None and #{x} is not False"

        # Tera's 0 != false, where Python's 0 == False: Liquid's truth without comparing.
        {:tera, :liquid} ->
          "(#{x} is defined and (#{x} or #{x} is number or #{x} is string or #{x} is iterable))"

        {dialect, :liquid} when dialect in [:jinja, :hubl] ->
          "(#{x} is defined and #{x} is not none and #{x} is not false)"

        {:tera, :mustache} ->
          "(#{x} is defined and (#{x} or #{x} is number or #{x} is string or #{x} is object))"

        # Django writes [] as "[]": an empty list is the one value, but the string, written so.
        {:django, :mustache} ->
          ~s(#{x} is not None and #{x} is not False and #{x}|stringformat:"s" != "[]" or #{x} == "[]")

        # Python's 0 == False: `is not false` tests for False itself.
        {dialect, :mustache} when dialect in [:jinja, :hubl] ->
          "(#{x} is defined and #{x} is not false and #{x} != [] and #{x} is not none)"

        {:nunjucks, :python} ->
          "(#{x} and not ((#{x} is iterable or #{x} is mapping) and #{x}|length == 0))"

        {:nunjucks, :handlebars} ->
          "(#{x} and not (#{x} is iterable and #{x}|length == 0))"

        {:nunjucks, :mustache} ->
          "(#{x} is defined and not (#{x} is null) and #{x} !== false and not (#{x} is iterable and #{x} is not string and #{x}|length == 0))"

        {:nunjucks, :liquid} ->
          "(#{x} is defined and not (#{x} is null) and #{x} !== false)"

        {:nunjucks, :php} ->
          "(#{x} and #{x} !== \"0\" and not ((#{x} is iterable or #{x} is mapping) and #{x}|length == 0))"

        # PHP has one empty array for [] and {}, so they're tested alike.
        {:twig, from} when from in [:python, :handlebars] ->
          "(#{x} or #{x} is same as(\"0\"))"

        {:twig, :javascript} ->
          "(#{x} or #{x} is same as(\"0\") or #{x} is iterable)"

        {:twig, :mustache} ->
          "(#{x} is not null and #{x} is not same as(false) and not (#{x} is iterable and #{x} is empty))"

        {:twig, :liquid} ->
          "(#{x} is defined and #{x} is not null and #{x} is not same as(false))"

        {dialect, from} ->
          unsupported("#{name(%{dialect: dialect})} can't test a value as #{from} does: #{x}")
      end
    end
  end

  defp mustache_truth(x, state), do: truth(x, %{state | truth: :mustache})

  defp elif(%{dialect: :twig}), do: "elseif "
  defp elif(_state), do: "elif "

  defp true_test(x, %{dialect: :django}), do: "#{x} is True"
  defp true_test(x, %{dialect: :twig}), do: "#{x} is same as(true)"
  defp true_test(x, %{dialect: :nunjucks}), do: "#{x} === true"
  defp true_test(x, %{dialect: :tera}), do: "#{x} is defined and #{x} == true"
  defp true_test(x, _state), do: "#{x} is sameas true"

  # A list with items, and not a string or a map, for a Mustache section's loop.
  defp list_test(x, %{dialect: :jinja}),
    do: "#{x} is sequence and #{x} is not string and #{x} is not mapping"

  defp list_test(x, %{dialect: :nunjucks}),
    do: "#{x} is defined and not (#{x} is null) and #{x} is iterable and #{x} is not string"

  defp list_test(x, %{dialect: :tera}), do: "#{x} is iterable and #{x} is not object"

  # A PHP list's keys are 0 to its length less one. twig.js gives them as strings, and PHP 8
  # and JavaScript take "n" == 0 as false.
  defp list_test(x, %{dialect: :twig}),
    do:
      "#{x} is iterable and #{x}|length > 0 and (#{x}|default([])|keys|first) == 0 and (#{x}|default([])|keys|last) == #{x}|length - 1"

  # A map has an items method, and a string writes itself.
  defp list_test(x, %{dialect: :django}),
    do: ~s(#{x}.items is None and #{x}|stringformat:"s" != #{x} and #{x}|length > 0)

  defp list_test(_x, state),
    do: unsupported("#{name(state)} can't tell a list from a map, as a Mustache section does")

  # Django's conditions have no parentheses: a negated test is written by De Morgan's laws.
  defp django_not(x, %{truth: :python}), do: "not " <> x
  defp django_not(x, %{truth: :handlebars}), do: "not #{x} and #{x}.items is None"
  defp django_not(x, %{truth: :php}), do: "not #{x} or #{x} == \"0\""
  defp django_not(x, %{truth: :liquid}), do: "#{x} is None or #{x} is False"

  defp django_not(x, %{truth: :mustache}),
    do: ~s(#{x} is None or #{x} is False or #{x}|stringformat:"s" == "[]" and #{x} != "[]")

  defp django_not(x, state),
    do: unsupported("Django can't test a value as #{state.truth} does: #{x}")

  defp language_truth(:nunjucks), do: :javascript
  defp language_truth(:twig), do: :php
  defp language_truth(_dialect), do: :python

  @booleans ~w(eq ne gt gte lt lte in is truthy)
  defp boolean?({:call, name, _args, _kwargs}), do: name in @booleans
  defp boolean?({:not, _value}), do: true
  defp boolean?({:and, a, b}), do: boolean?(a) and boolean?(b)
  defp boolean?({:or, a, b}), do: boolean?(a) and boolean?(b)
  defp boolean?({:loop, field, _up}), do: field in [:first, :last]
  defp boolean?({:literal, value}), do: is_boolean(value)
  defp boolean?(_expression), do: false

  @operators %{
    "eq" => "==",
    "ne" => "!=",
    "lt" => "<",
    "gt" => ">",
    "lte" => "<=",
    "gte" => ">=",
    "add" => "+",
    "subtract" => "-",
    "multiply" => "*",
    "divide" => "/",
    "floordiv" => "//",
    "power" => "**",
    "modulo" => "%",
    "concat" => "~",
    "in" => "in"
  }

  ## Expressions

  defp expression({:django_library_call, name, _target, _args}, _state),
    do: unsupported("The Django library member #{inspect(name)} can't be converted")

  defp expression({:jinja_list_pop, receiver, index}, %{dialect: :jinja} = state),
    do: ["(", expression(receiver, state), ").pop(", expression(index, state), ")"]

  defp expression({:jinja_list_pop, _receiver, _index}, state),
    do: unsupported("#{name(state)} can't preserve Jinja list mutation")

  defp expression({:liquid_operator, operator, _left, _right}, _state),
    do: unsupported("Custom Liquid operator #{operator} can't be converted")

  defp expression({:literal, value}, state), do: literal(value, state)

  defp expression({:path, base, segments}, state) do
    head =
      case base do
        :root ->
          nil

        :this ->
          hd(state.contexts)

        {:up, n} ->
          context(state, n)

        {:local, name} ->
          Map.get(state.locals, name) || name

        :search when state.contexts == [nil] ->
          nil

        :search ->
          unsupported(
            "#{name(state)} doesn't look names up through the enclosing sections, as Mustache does"
          )
      end

    path(head, segments, state)
  end

  defp expression({:data, name}, state),
    do: unsupported("#{name(state)} has no data variable @#{name}")

  defp expression({:loop, field, up}, state), do: loop(field, up, state)

  defp expression({:changed, args}, %{dialect: dialect} = state) when dialect in [:jinja, :hubl],
    do: ["loop.changed(", Enum.map_intersperse(args, ", ", &expression(&1, state)), ")"]

  defp expression({:changed, _args}, state),
    do: unsupported("#{name(state)} has no loop.changed()")

  # De Morgan's laws, since Django's not can't take a group.
  defp expression({:not, {:and, a, b}}, %{dialect: :django} = state),
    do: expression({:or, {:not, a}, {:not, b}}, state)

  defp expression({:not, {:or, a, b}}, %{dialect: :django} = state),
    do: expression({:and, {:not, a}, {:not, b}}, state)

  defp expression({:not, {:not, value}}, %{dialect: :django} = state),
    do: condition(value, state)

  defp expression({:not, value}, %{dialect: :django} = state) do
    source = IO.iodata_to_binary(expression(value, state))

    cond do
      boolean?(value) and String.contains?(source, [" and ", " or "]) ->
        unsupported("Django can't negate a condition of and or or: #{source}")

      boolean?(value) ->
        "not " <> source

      true ->
        django_not(source, state)
    end
  end

  defp expression({:not, value}, state) do
    test =
      if boolean?(value),
        do: expression(value, state),
        else: truth(IO.iodata_to_binary(expression(value, state)), state)

    ["not ", group(test)]
  end

  defp expression({:and, a, b}, %{dialect: :django} = state) do
    sides = [condition(a, state), condition(b, state)] |> Enum.map(&IO.iodata_to_binary/1)

    if Enum.any?(sides, &String.contains?(&1, " or ")),
      do: unsupported("Django can't group a condition: #{Enum.join(sides, " and ")}"),
      else: Enum.join(sides, " and ")
  end

  defp expression({:or, a, b}, %{dialect: :django} = state),
    do: [condition(a, state), " or ", condition(b, state)]

  defp expression({op, a, b}, state) when op in [:and, :or] do
    if language_truth(state.dialect) == state.truth do
      [group(expression(a, state), state), " #{op} ", group(expression(b, state), state)]
    else
      [group(condition(a, state)), " #{op} ", group(condition(b, state))]
    end
  end

  defp expression({:default, value, fallback, mode}, state) do
    v = expression(value, state)
    f = expression(fallback, state)

    case {state.dialect, mode} do
      {:django, :falsy} when state.truth == :python ->
        [v, "|default:", f]

      {:django, _mode} ->
        unsupported("Django's default replaces any false value, and default_if_none only None")

      {:twig, :missing} ->
        [group(v), " ?? ", group(f)]

      {:twig, :empty} ->
        [v, "|default(", f, ")"]

      {:tera, :missing} ->
        [v, " | default(value=", f, ")"]

      {_dialect, :missing} ->
        [v, "|default(", f, ")"]

      {dialect, :falsy} when dialect in [:jinja, :hubl, :nunjucks] ->
        if language_truth(dialect) == state.truth,
          do: [v, "|default(", f, ", true)"],
          else: inline_if(v, truth(IO.iodata_to_binary(v), state), f, state)

      {_dialect, :falsy} ->
        inline_if(v, truth(IO.iodata_to_binary(v), state), f, state)

      {_dialect, :empty} ->
        inline_if(v, not_empty(IO.iodata_to_binary(v), state), f, state)
    end
  end

  defp expression({:call, "is", [value, {:literal, "none"}], []}, %{dialect: :django} = state),
    do: [group(expression(value, state), state), " is None"]

  # A value tested as another language tests it.
  defp expression({:call, "truthy", [value | truth], []}, state) do
    from =
      case truth do
        [] -> :python
        [{:literal, truth}] -> String.to_existing_atom(truth)
      end

    condition(value, %{state | truth: from})
  end

  # Liquid's `x == empty`: "", [] or {}.
  defp expression({:call, "is", [value, {:literal, "liquid_empty"}], []}, state) do
    if state.dialect == :django,
      do: unsupported("Django can't write an empty map, as Liquid's empty")

    x = group(expression(value, state), state)
    group([x, ~s( == "" or ), x, " == [] or ", x, " == {}"], state)
  end

  defp expression({:call, "is", [_value, {:literal, "blank"}], []}, state),
    do: unsupported("#{name(state)} can't test a value as Liquid's blank does")

  defp expression({:call, "is", [a, {:literal, "sameas"}, b], []}, %{dialect: :nunjucks} = state),
    do: [group(expression(a, state), state), " === ", group(expression(b, state), state)]

  defp expression({:call, "is", [value, {:literal, test} | args], []}, state) do
    test = test_name(test, state)

    args =
      if args == [],
        do: [],
        else: ["(", Enum.map_intersperse(args, ", ", &expression(&1, state)), ")"]

    [group(expression(value, state), state), " is ", test, args]
  end

  defp expression({:cond, test, value, {:literal, :undefined}}, %{dialect: dialect} = state)
       when dialect in [:jinja, :hubl, :nunjucks] do
    ["(", expression(value, state), " if ", condition(test, state), ")"]
  end

  defp expression({:cond, test, a, b}, state) do
    test = IO.iodata_to_binary(condition(test, state))
    inline_if(expression(a, state), test, expression(b, state), state)
  end

  defp expression({:call, "undefined_test", [{:literal, name}], []}, _state),
    do: unsupported("The test \"#{name}\" isn't supported")

  # Python's tuples, (a, b), (a,) and (); a list in the others.
  defp expression({:call, "tuple", [item], []}, %{dialect: dialect} = state)
       when dialect in [:jinja, :hubl],
       do: ["(", expression(item, state), ",)"]

  defp expression({:call, "tuple", items, []}, %{dialect: dialect} = state)
       when dialect in [:jinja, :hubl],
       do: ["(", Enum.map_intersperse(items, ", ", &expression(&1, state)), ")"]

  defp expression({:call, "tuple", items, []}, state), do: expression({:list, items}, state)

  defp expression({:select, _list, _bind, _condition}, state),
    do: unsupported("#{name(state)} can't filter a list by an expression outside a loop")

  defp expression({:collect, _list, _bind, _expression}, state),
    do: unsupported("#{name(state)} can't map a list by an expression")

  defp expression({:list, _items}, %{dialect: :django}),
    do: unsupported("Django has no list literals")

  defp expression({:list, items}, state),
    do: ["[", Enum.map_intersperse(items, ", ", &expression(&1, state)), "]"]

  defp expression({:map, _pairs}, %{dialect: dialect} = state) when dialect in [:django, :tera],
    do: unsupported("#{name(state)} has no map literals")

  defp expression({:map, pairs}, state) do
    pairs =
      Enum.map_intersperse(pairs, ", ", fn {key, value} ->
        [expression(key, state), ": ", expression(value, state)]
      end)

    ["{", pairs, "}"]
  end

  defp expression({:macro_call, name, args, kwargs, nil}, state) do
    unless state.dialect in [:jinja, :hubl, :nunjucks, :twig],
      do: unsupported("#{name(state)} has no macros: #{name} can't be converted")

    macro_call(name, args, kwargs, state)
  end

  defp expression({:get, _value, _segments}, %{dialect: :django}),
    do: unsupported("Django can't read a key of a value it computes")

  defp expression({:get, value, segments}, state),
    do: [group(expression(value, state), state), Enum.map(segments, &segment(&1, state))]

  defp expression({:caller, args}, state),
    do: ["caller(", Enum.map_intersperse(args, ", ", &expression(&1, state)), ")"]

  # Python's range, which stops before its end.
  defp expression({:call, "range", args, []}, state) do
    case {state.dialect, args} do
      {:django, _args} ->
        unsupported("Django has no range")

      {:twig, [stop]} ->
        ["range(0, ", group(expression(stop, state)), " - 1)"]

      {:twig, [start, stop]} ->
        ["range(", expression(start, state), ", ", group(expression(stop, state)), " - 1)"]

      {:twig, _args} ->
        unsupported("Twig's range with a step can't be converted")

      {:tera, args} ->
        [start, stop, step] =
          case args do
            [stop] -> [{:literal, 0}, stop, {:literal, 1}]
            [start, stop] -> [start, stop, {:literal, 1}]
            args -> args
          end

        [
          "range(start=",
          expression(start, state),
          ", end=",
          expression(stop, state),
          ", step_by=",
          expression(step, state),
          ")"
        ]

      {_dialect, args} ->
        ["range(", Enum.map_intersperse(args, ", ", &expression(&1, state)), ")"]
    end
  end

  # Liquid's and Twig's range, which ends with its end.
  defp expression({:call, "liquid_range", [from, to], []}, state) do
    case state.dialect do
      :django ->
        unsupported("Django has no range")

      :twig ->
        [group(expression(from, state)), "..", group(expression(to, state))]

      _dialect ->
        expression({:call, "range", [from, {:call, "add", [to, {:literal, 1}], []}], []}, state)
    end
  end

  defp expression({:call, name, [a, b], []}, state) when is_map_key(@operators, name) do
    case {state.dialect, @operators[name]} do
      {:django, "+"} ->
        [group(expression(a, state), state), "|add:", group(expression(b, state), state)]

      {:django, op} when op in ~w(+ - * / // ** % ~) ->
        unsupported("Django has no #{op} operator")

      {:tera, op} when op in ~w(// **) ->
        unsupported("Tera has no #{op} operator")

      {_dialect, op} ->
        [group(expression(a, state), state), " ", op, " ", group(expression(b, state), state)]
    end
  end

  defp expression({:call, "python_slice", [value, start, stop, step], []}, %{dialect: d} = state)
       when d in [:jinja, :hubl] do
    part = fn
      {:literal, nil} -> ""
      part -> expression(part, state)
    end

    step = if step == {:literal, nil}, do: [], else: [":", part.(step)]
    [group(expression(value, state), state), "[", part.(start), ":", part.(stop), step, "]"]
  end

  defp expression({:call, "python_slice", _args, _kwargs}, state),
    do: unsupported("#{name(state)} has no slices like Python's")

  defp expression({:call, "sort", [input], kwargs}, state),
    do: [group(expression(input, state), state), sort(kwargs, state)]

  defp expression({:call, "twig_escape", [input | args], []}, %{dialect: :twig} = state),
    do: [
      group(expression(input, state), state),
      "|escape(",
      Enum.map_intersperse(args, ", ", &expression(&1, state)),
      ")"
    ]

  defp expression({:call, op, [left, right], []}, %{dialect: :twig} = state)
       when op in ["twig_starts_with", "twig_ends_with", "twig_matches"] do
    operators = %{
      "twig_starts_with" => " starts with ",
      "twig_ends_with" => " ends with ",
      "twig_matches" => " matches "
    }

    ["(", expression(left, state), operators[op], expression(right, state), ")"]
  end

  defp expression({:call, op, _args, _kwargs}, state)
       when op in ["twig_starts_with", "twig_ends_with", "twig_matches"],
       do: unsupported("#{name(state)} can't preserve Twig string comparisons")

  defp expression({:call, "twig_escape", _args, _kwargs}, state),
    do: unsupported("#{name(state)} can't preserve Twig's escaping strategy")

  defp expression({:call, "force_escape", [input], []}, %{dialect: dialect} = state)
       when dialect in [:django, :jinja, :hubl, :nunjucks] do
    name = if dialect == :django, do: "force_escape", else: "forceescape"
    [group(expression(input, state), state), "|", name]
  end

  defp expression({:call, "force_escape", _args, _kwargs}, state),
    do: unsupported("#{name(state)} has no equivalent for forced HTML escaping")

  defp expression({:call, name, [input], []}, %{dialect: dialect} = state)
       when name == "liquid_escape" and dialect in [:jinja, :hubl],
       do: expression({:call, "force_escape", [input], []}, state)

  defp expression({:call, name, _args, _kwargs}, state)
       when name in ["liquid_escape", "liquid_escape_once"],
       do: unsupported("#{name(state)} has no equivalent for Liquid's #{name} filter")

  defp expression({:call, name, [input | args], kwargs}, state) do
    [group(expression(input, state), state), filter(name, args, kwargs, state)]
  end

  defp expression({:call, name, [], _kwargs}, state),
    do: unsupported("#{name(state)} has no function #{name}")

  # Not missing, none, false, "", [] or {}: Twig's and Liquid's default.
  defp not_empty(x, %{dialect: dialect}) when dialect in [:jinja, :hubl],
    do:
      "(#{x} is defined and #{x} is not none and #{x} is not false and #{x} != \"\" and #{x} != [] and #{x} != {})"

  defp not_empty(x, %{dialect: :nunjucks}),
    do:
      "(#{x} is defined and not (#{x} is null) and #{x} !== false and #{x} !== \"\" and not ((#{x} is iterable or #{x} is mapping) and #{x}|length == 0))"

  defp not_empty(_x, state), do: unsupported("#{name(state)} can't test for an empty value")

  defp macro_call(name, args, kwargs, state) do
    args =
      Enum.map(args, &expression(&1, state)) ++
        Enum.map(kwargs, fn {key, value} -> [key, "=", expression(value, state)] end)

    [
      if(state.dialect == :twig, do: "_self.", else: ""),
      name,
      "(",
      Enum.intersperse(args, ", "),
      ")"
    ]
  end

  defp inline_if(v, test, f, %{dialect: :twig}), do: ["(", test, " ? ", v, " : ", f, ")"]

  defp inline_if(v, test, f, %{dialect: dialect}) when dialect in [:jinja, :hubl, :nunjucks],
    do: ["(", v, " if ", test, " else ", f, ")"]

  defp inline_if(_v, _test, _f, state), do: unsupported("#{name(state)} has no inline if")

  # The Braces.Handlebars.ConversionHelpers name of a filter in each dialect, and Tera's keyword arguments.
  defp filter(name, args, kwargs, %{dialect: :tera} = state) do
    {name, keys} =
      case name do
        "strftime" -> {"date", ["format"]}
        "truncate_after" -> {"truncate", ["length", "end"]}
        "default" -> {"default", ["value"]}
        "replace" -> {"replace", ["from", "to"]}
        "join" -> {"join", ["sep"]}
        "split" -> {"split", ["pat"]}
        "round" -> {"round", ["precision"]}
        name -> {name, []}
      end

    if length(args) > length(keys), do: unsupported("Tera's #{name} takes its arguments by name")
    named = Enum.zip(keys, args) ++ kwargs

    arguments =
      Enum.map_intersperse(named, ", ", fn {key, value} ->
        [key, "=", expression(value, state)]
      end)

    [" | ", name, if(named == [], do: [], else: ["(", arguments, ")"])]
  end

  defp filter(name, args, kwargs, %{dialect: :django} = state) do
    if kwargs != [] or length(args) > 1, do: unsupported("Django's filters take one argument")

    case args do
      [] -> ["|", name]
      [arg] -> ["|", name, ":", expression(arg, state)]
    end
  end

  defp filter(name, args, kwargs, state) do
    name = filter_name(name, state)

    arguments =
      Enum.map(args, &expression(&1, state)) ++
        Enum.map(kwargs, fn {key, value} -> [key, "=", expression(value, state)] end)

    ["|", name, if(arguments == [], do: [], else: ["(", Enum.intersperse(arguments, ", "), ")"])]
  end

  # Braces.IR's sort, with Jinja's arguments by name, as each dialect sorts.
  defp sort(kwargs, %{dialect: dialect} = state) when dialect in [:jinja, :hubl] do
    arguments = Enum.map(kwargs, fn {key, value} -> [key, "=", expression(value, state)] end)
    ["|sort", if(arguments == [], do: [], else: ["(", Enum.intersperse(arguments, ", "), ")"])]
  end

  defp sort(kwargs, %{dialect: :nunjucks} = state) do
    arguments =
      ["reverse", "case_sensitive", "attribute"]
      |> Enum.map(fn key ->
        case List.keyfind(kwargs, key, 0) do
          {_key, value} -> expression(value, state)
          nil -> if key == "attribute", do: nil, else: "false"
        end
      end)
      |> Enum.reject(&is_nil/1)

    ["|sort(", Enum.intersperse(arguments, ", "), ")"]
  end

  defp sort(kwargs, state) do
    flag = fn key ->
      case List.keyfind(kwargs, key, 0) do
        nil -> false
        {_key, {:literal, value}} -> value in [true, "true"]
        {_key, _value} -> unsupported("#{name(state)}'s sort can't take #{key} from a variable")
      end
    end

    unless flag.("case_sensitive"),
      do: unsupported("#{name(state)}'s sort can't ignore case")

    attribute =
      case List.keyfind(kwargs, "attribute", 0) do
        nil -> nil
        {_key, attribute} -> expression(attribute, state)
      end

    reverse = flag.("reverse")

    case {state.dialect, attribute} do
      {:twig, nil} ->
        ["|sort", if(reverse, do: "|reverse", else: [])]

      {:twig, _attribute} ->
        unsupported("Twig's sort can't sort by a key without an arrow function")

      {:tera, nil} ->
        ["|sort", if(reverse, do: "|reverse", else: [])]

      {:tera, attribute} ->
        ["|sort(attribute=", attribute, ")", if(reverse, do: "|reverse", else: [])]

      {:django, nil} ->
        unsupported("Django can sort only by a key, with dictsort")

      {:django, attribute} ->
        [if(reverse, do: "|dictsortreversed:", else: "|dictsort:"), attribute]
    end
  end

  defp filter_name("urlencode", %{dialect: :twig}), do: "url_encode"
  defp filter_name("safe", %{dialect: :twig}), do: "raw"

  defp filter_name("strftime", %{dialect: dialect}) when dialect != :tera,
    do: unsupported_filter("strftime", dialect)

  defp filter_name("truncate_after", %{dialect: dialect}),
    do: unsupported_filter("truncate_after", dialect)

  defp filter_name(name, _state), do: name

  defp unsupported_filter(name, dialect),
    do:
      unsupported(
        "#{name(%{dialect: dialect})} has no filter like Braces.Handlebars.ConversionHelpers' #{name}"
      )

  defp test_name("none", %{dialect: :twig}), do: "null"
  defp test_name("js_iterable", %{dialect: :nunjucks}), do: "iterable"

  defp test_name("js_iterable", state),
    do: unsupported("#{name(state)} has no test like Nunjucks' iterable")

  defp test_name("sameas", %{dialect: :twig}), do: "same as"
  defp test_name("sameas", %{dialect: :tera}), do: unsupported("Tera has no sameas test")
  defp test_name("divisibleby", %{dialect: :twig}), do: "divisible by"
  defp test_name("mapping", %{dialect: :tera}), do: "object"
  defp test_name("string_startingwith", %{dialect: :tera}), do: "starting_with"
  defp test_name("string_endingwith", %{dialect: :tera}), do: "ending_with"
  defp test_name(_test, %{dialect: :django}), do: unsupported("Django has no tests")
  defp test_name(test, _state), do: test

  defp loop(field, up, state) do
    if length(state.loops) <= up, do: unsupported("A loop variable is outside its loop")
    loop = Enum.at(state.loops, up)

    prefix =
      cond do
        up == 0 and state.dialect == :django -> "forloop"
        up == 0 -> "loop"
        state.dialect == :django -> "forloop" <> String.duplicate(".parentloop", up)
        state.dialect == :twig -> "loop" <> String.duplicate(".parent.loop", up)
        true -> nil
      end

    native = loop_field(field, state)

    cond do
      field == :object and up == 0 and state.dialect in [:jinja, :hubl, :nunjucks] -> "loop"
      field == :object -> unsupported("#{name(state)} can't read a loop as a value")
      field == :key and loop.key -> loop.key
      field == :key -> unsupported("A loop's key needs the loop to name its key")
      native && prefix -> [prefix, ".", native]
      native && Map.has_key?(loop[:saved] || %{}, field) -> loop.saved[field]
      native -> unsupported("#{name(state)} can't read an outer loop's variables")
      field == :length -> [group(loop.list), "|length"]
      true -> unsupported("#{name(state)} has no loop.#{field}")
    end
  end

  # A loop variable's name in the language, or nil when it has none.
  defp loop_field(field, state) do
    case {state.dialect, field} do
      {:django, :index} ->
        "counter"

      {:django, :index0} ->
        "counter0"

      {:django, :revindex} ->
        "revcounter"

      {:django, :revindex0} ->
        "revcounter0"

      {:django, :length} ->
        nil

      {:tera, field} when field in [:revindex, :revindex0, :length] ->
        nil

      {dialect, field} when field in [:previtem, :nextitem] and dialect not in [:jinja, :hubl] ->
        nil

      {_dialect, :key} ->
        nil

      {_dialect, field} ->
        Atom.to_string(field)
    end
  end

  defp context(state, n) do
    case Enum.at(state.contexts, n, :none) do
      :none -> unsupported("A path reaches out past the template's data")
      context -> context
    end
  end

  defp path(nil, [], _state), do: unsupported("Jinja can't name the whole data")

  defp path(nil, [first | rest], state),
    do: [name(first, state), Enum.map(rest, &segment(&1, state))]

  defp path(head, segments, state), do: [head, Enum.map(segments, &segment(&1, state))]

  defp name(segment, _state) when is_binary(segment) do
    if segment =~ ~r/\A[A-Za-z_][A-Za-z0-9_]*\z/,
      do: segment,
      else: unsupported("#{inspect(segment)} isn't a name Jinja can write")
  end

  defp name(_expression, _state), do: unsupported("A path can't start with an expression")

  defp segment(segment, state) when is_binary(segment) do
    cond do
      segment =~ ~r/\A[A-Za-z_][A-Za-z0-9_]*\z/ -> [".", segment]
      segment =~ ~r/\A\d+\z/ and state.dialect in [:django, :tera] -> [".", segment]
      segment =~ ~r/\A\d+\z/ -> ["[", segment, "]"]
      state.dialect == :django -> unsupported("Django can't read the key #{inspect(segment)}")
      true -> ["[", literal(segment, state), "]"]
    end
  end

  defp segment(expression, %{dialect: :django}),
    do: unsupported("Django can't read a key it computes: #{inspect(expression)}")

  defp segment(expression, state), do: ["[", expression(expression, state), "]"]

  # Django's strings have no escapes.
  defp literal(value, %{dialect: :django}) when is_binary(value) do
    cond do
      not String.contains?(value, "\"") -> ["\"", value, "\""]
      not String.contains?(value, "'") -> ["'", value, "'"]
      true -> unsupported("Django can't write a string with both quotes")
    end
  end

  defp literal(value, _state) when is_binary(value),
    do: ["\"", String.replace(value, ["\\", "\""], &("\\" <> &1)), "\""]

  defp literal(value, _state) when is_number(value), do: to_string(value)
  defp literal(true, %{dialect: :django}), do: "True"
  defp literal(false, %{dialect: :django}), do: "False"
  defp literal(value, _state) when is_boolean(value), do: to_string(value)
  defp literal(nil, %{dialect: :django}), do: "None"
  defp literal(nil, %{dialect: :twig}), do: "null"
  defp literal(nil, %{dialect: :tera}), do: unsupported("Tera has no null")
  defp literal(nil, _state), do: "none"
  defp literal([], _state), do: "[]"

  defp literal(map, %{dialect: dialect}) when map == %{} and dialect in [:django, :tera],
    do: unsupported("#{name(%{dialect: dialect})} can't write an empty map")

  defp literal(map, _state) when map == %{}, do: "{}"

  # An expression in parentheses, unless it's a name or a literal.
  defp group(iodata, %{dialect: :django}), do: IO.iodata_to_binary(iodata)
  defp group(iodata, _state), do: group(iodata)

  defp group(iodata) do
    source = IO.iodata_to_binary(iodata)

    if source =~ ~r/\A[\w.\[\]"']+\z/ or source =~ ~r/\A"(?:[^"\\]|\\.)*"\z/ or
         wrapped?(source),
       do: source,
       else: "(" <> source <> ")"
  end

  # Whether the parenthesis that opens the source closes it: `(a) or (b)` isn't wrapped.
  defp wrapped?("(" <> rest), do: closes_at_end?(rest, 1)
  defp wrapped?(_source), do: false

  defp closes_at_end?(")", 1), do: true
  defp closes_at_end?(<<")", _rest::binary>>, 1), do: false
  defp closes_at_end?(<<")", rest::binary>>, depth), do: closes_at_end?(rest, depth - 1)
  defp closes_at_end?(<<"(", rest::binary>>, depth), do: closes_at_end?(rest, depth + 1)

  defp closes_at_end?(<<quote, rest::binary>>, depth) when quote in [?", ?'] do
    case :binary.split(rest, <<quote>>) do
      [_string, rest] -> closes_at_end?(rest, depth)
      [_unclosed] -> false
    end
  end

  defp closes_at_end?(<<_char, rest::binary>>, depth), do: closes_at_end?(rest, depth)
  defp closes_at_end?(<<>>, _depth), do: false

  defp reads_key?({:loop, :key, 0}), do: true

  defp reads_key?({:for, list, _bind, _body, else_body, _context}),
    do: reads_key?(list) or reads_key?(else_body)

  defp reads_key?(tuple) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> reads_key?()
  defp reads_key?(list) when is_list(list), do: Enum.any?(list, &reads_key?/1)
  defp reads_key?(_other), do: false

  # The data's names the template reads, which a loop's element mustn't hide.
  defp names(body, acc) when is_list(body), do: Enum.reduce(body, acc, &names/2)

  defp names({:path, base, [first | _]}, acc) when base in [:root, :this] and is_binary(first),
    do: MapSet.put(acc, first)

  defp names(tuple, acc) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> names(acc)
  defp names(_other, acc), do: acc

  defp name(%{dialect: dialect}) do
    %{
      jinja: "Jinja",
      hubl: "HubL",
      django: "Django",
      nunjucks: "Nunjucks",
      twig: "Twig",
      tera: "Tera"
    }[dialect]
  end

  defp unsupported(description), do: throw({:unsupported, description})
end
