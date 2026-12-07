defmodule Braces.Liquid.FromIR do
  @moduledoc false
  # Prints a Braces.IR as Liquid that renders as the template's language renders it.
  #
  # Liquid's conditions are left as they are for a Liquid template. Another language's truth
  # is tested in full: `x == nil or x == false or x == 0 or …`, which Liquid groups from the
  # right, as the test needs. Liquid can't put a filter in a condition, so a value with filters
  # is assigned to a variable first, `__value_1`; and Liquid's `empty` takes `{}` with `""` and
  # `[]`, so a value Handlebars takes as true when it's `{}` is joined first, `__joined_1`.
  #
  # Liquid has no context: a loop names its element, `item`, and the printer keeps the IR's
  # contexts as the Liquid expressions that hold them.

  alias Braces.{ConversionError, IR}

  @escape ~s( | escape | replace: "&#34;", "&quot;" | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;")
  @keywords ~w(empty blank nil null true false and or contains forloop tablerowloop)
  @reserved ~r/\A__(joined|value|each)_[0-9]+\z/

  @comparisons %{
    "eq" => "==",
    "ne" => "!=",
    "lt" => "<",
    "gt" => ">",
    "lte" => "<=",
    "gte" => ">=",
    "in" => "contains"
  }

  # Braces.Handlebars.ConversionHelpers' names, and Liquid's.
  @filters %{
    "upper" => "upcase",
    "upcase" => "upcase",
    "lower" => "downcase",
    "downcase" => "downcase",
    "capitalize" => "capitalize",
    "trim" => "strip",
    "truncate" => "truncate",
    "replace" => "replace",
    "striptags" => "strip_html",
    "strip_html" => "strip_html",
    "urlencode" => "url_encode",
    "escape" => "escape",
    "liquid_escape" => "escape",
    "liquid_escape_once" => "escape_once",
    "append" => "append",
    "prepend" => "prepend",
    "concat" => "append",
    "split" => "split",
    "length" => "size",
    "size" => "size",
    "join" => "join",
    "first" => "first",
    "last" => "last",
    "reverse" => "reverse",
    "add" => "plus",
    "plus" => "plus",
    "subtract" => "minus",
    "minus" => "minus",
    "multiply" => "times",
    "divide" => "divided_by",
    "modulo" => "modulo",
    "round" => "round",
    "abs" => "abs",
    "sum" => "sum",
    "sum:liquid" => "sum",
    "map:liquid" => "map",
    "strftime" => "date"
  }

  def print(%IR{} = ir, opts \\ []) do
    state = %{
      truth: ir.truth,
      language: ir.language,
      escape: Keyword.get(opts, :escape, true),
      contexts: [nil],
      locals: %{},
      loops: [],
      names: names(ir.body, MapSet.new()),
      count: 0
    }

    {items, _state} = statements(ir.body, state)
    {:ok, IO.iodata_to_binary(Enum.map(items, &render/1))}
  catch
    {:unsupported, description} ->
      {:error, ConversionError.exception(description: description, loc: nil)}

    {:unsupported, description, loc} ->
      {:error, ConversionError.exception(description: description, loc: %{start: loc})}
  end

  # Items are {:text, text}, written as text, and {:liquid, iodata, blank?}, where blank? says
  # whether Shopify's Liquid would take the tag as having no output.

  defp statements(body, state) do
    {items, state} = Enum.map_reduce(body, state, &statement/2)
    {Enum.concat(items), state}
  end

  # The state after a block: its counter, and nothing it set inside.
  defp inside(body, inner, state) do
    {items, inner} = statements(body, inner)
    {items, %{state | count: inner.count}}
  end

  defp statement({:django_cycle, _, _, _, _, _}, _state),
    do: unsupported("Django cycle can't be converted")

  defp statement({:at, loc, statement}, state) do
    statement(statement, state)
  catch
    {:unsupported, description} -> throw({:unsupported, description, loc})
  end

  defp statement({:text, text}, state), do: {[{:text, text}], state}

  defp statement({:autoescape, _value, _body}, _state),
    do: unsupported("Liquid can't preserve runtime autoescaping")

  defp statement({:liquid_ifchanged, body}, state) do
    {items, state} = statements(body, state)

    {[
       {:liquid, ["{% ifchanged %}", Enum.map(items, &render/1), "{% endifchanged %}"], false}
     ], state}
  end

  defp statement({:liquid_render_for, name, collection, alias_name, bindings}, state) do
    check_name(alias_name)
    {pre_name, name, state} = operand(name, state)
    {pre_collection, collection, state} = operand(collection, state)

    {pre_bindings, arguments, state} =
      Enum.reduce(bindings, {[], [], state}, fn {key, expression}, {pre, args, state} ->
        check_name(key)
        {more, rendered, state} = operand(expression, state)
        {pre ++ more, [args, ", ", key, ": ", rendered], state}
      end)

    tag = ["{% render ", name, " for ", collection, " as ", alias_name, arguments, " %}"]
    {pre_name ++ pre_collection ++ pre_bindings ++ [{:liquid, tag, false}], state}
  end

  defp statement({:macro_import, _, _, _}, _state),
    do: unsupported("Liquid can't preserve Jinja macro imports")

  defp statement({:output, expression, escape}, state) do
    {pre, value, state} = value(expression, state)
    js = if state.language == :handlebars, do: ~s( | join: ","), else: ""

    escape =
      cond do
        not escape -> ""
        not state.escape -> ""
        state.language == :handlebars -> @escape
        true -> " | escape"
      end

    {pre ++ [{:liquid, ["{{ ", value, js, escape, " }}"], false}], state}
  end

  defp statement({:if, [{condition, body} | branches], else_body}, state) do
    {pre, {tag, test}, state} = test(condition, state)
    {program, state} = inside(body, state, state)

    {inverse, state} =
      case branches do
        [] when else_body == nil -> {nil, state}
        [] -> inside(else_body, state, state)
        branches -> statement({:if, branches, else_body}, state)
      end

    {pre ++ [block_tag(["{% #{tag} ", test, " %}"], [program, inverse], "{% end#{tag} %}")],
     state}
  end

  defp statement({:for, list, bind, body, else_body, context?}, state) do
    {list, reversed} =
      case list do
        {:call, "reverse", [list], []} -> {list, " reversed"}
        list -> {list, ""}
      end

    {pre, list, state} = operand(list, state)
    {item, state} = fresh(bind_name(bind), state)
    key = with {:pair, key, _value} <- bind, do: key

    inner = %{state | loops: [%{list: list} | state.loops]}
    inner = if context?, do: %{inner | contexts: [item | inner.contexts]}, else: inner
    inner = put_local(inner, bind_name(bind), item)

    inner =
      if is_binary(key),
        do: put_local(inner, key, {:loop, :index0, length(inner.loops)}),
        else: inner

    {program, state} = inside(body, inner, state)
    {inverse, state} = if else_body, do: inside(else_body, state, state), else: {nil, state}

    open = ["{% for ", item, " in ", list, reversed, " %}"]
    {pre ++ [block_tag(open, [program, inverse], "{% endfor %}")], state}
  end

  defp statement({:with, value, bind, body, else_body, context?}, state) do
    {pre, subject, state} = value(value, state)
    {assign, falsy, state} = falsy_test(subject, with_truth(state.truth), state)

    inner = if bind, do: put_local(state, bind, subject), else: state
    inner = if context?, do: %{inner | contexts: [subject | inner.contexts]}, else: inner
    {program, state} = inside(body, inner, state)
    {inverse, state} = if else_body, do: inside(else_body, state, state), else: {nil, state}

    {pre ++
       assign ++ [block_tag(["{% unless ", falsy, " %}"], [program, inverse], "{% endunless %}")],
     state}
  end

  defp statement({:section, _value, _inverted, _body}, _state),
    do: unsupported("Liquid can't tell a list from a map, as a Mustache section does")

  defp statement({:assign, name, value}, state) do
    check_name(name)
    {pre, value, state} = value(value, state)
    {pre ++ [{:liquid, ["{% assign ", name, " = ", value, " %}"], true}], state}
  end

  # A with's names, written where they're read in its body, as Liquid's assigns would last
  # past it.
  defp statement({:let, _bindings, _body} = let, state),
    do: statements(IR.Inline.inline(%IR{body: [let]}).body, state)

  defp statement({:capture, name, body}, state) do
    check_name(name)
    {items, state} = statements(body, state)

    {[
       {:liquid, ["{% capture ", name, " %}", Enum.map(items, &render/1), "{% endcapture %}"],
        true}
     ], state}
  end

  defp statement(control, state) when control in [:break, :continue],
    do: {[{:liquid, ["{% ", Atom.to_string(control), " %}"], true}], state}

  defp statement({:extends, name, body, _rest}, state) do
    {pre, name, state} = value(name, state)
    {items, state} = statements(body, state)
    {pre ++ [{:liquid, ["{% layout ", name, " %}"], false} | items], state}
  end

  defp statement({:block, name, body}, state) do
    {items, state} = statements(body, state)
    open = if name, do: ["{% block ", name, " %}"], else: "{% block %}"
    {[{:liquid, [open, Enum.map(items, &render/1), "{% endblock %}"], false}], state}
  end

  defp statement({:macro, name, _params, _body}, _state),
    do: unsupported("Liquid has no macros: #{name} can't be converted")

  defp statement(:super, state), do: {[{:liquid, "{{ block.super }}", false}], state}

  # Liquid's include sees the template's variables; render, only what it's given.
  defp statement({:partial, name, _indent}, _state) when not is_binary(name),
    do: unsupported("A dynamic Mustache partial can't be converted")

  defp statement(instruction, _state)
       when elem(instruction, 0) in [:mustache_parent, :mustache_block],
       do: unsupported("Mustache inheritance through runtime partials can't be converted")

  defp statement({:partial, name, _indent}, _state),
    do: unsupported("Runtime partial #{name} can't be converted")

  defp statement({:twig_embed, _, _}, _state),
    do: unsupported("Liquid can't preserve Twig embed")

  defp statement({:hubl_module, _, _, _}, _state),
    do: unsupported("Liquid can't preserve HubL modules")

  defp statement({:include, _, _, _, :ignore_missing}, _state),
    do: unsupported("Liquid can't preserve include ignore missing")

  defp statement({:include, name, bindings, scope}, state) do
    {pre, name, state} = value(name, state)

    {pre, args, state} =
      Enum.reduce(bindings, {pre, [], state}, fn {key, value}, {pre, args, state} ->
        check_name(key)
        {more, value, state} = value(value, state)
        {pre ++ more, args ++ [[", ", key, ": ", value]], state}
      end)

    tag = if scope == :isolated, do: "render ", else: "include "
    {pre ++ [{:liquid, ["{% ", tag, name, args, " %}"], false}], state}
  end

  defp bind_name({:item, name}), do: name
  defp bind_name({:pair, _key, name}), do: name
  defp bind_name(nil), do: "item"

  defp put_local(state, name, source), do: %{state | locals: Map.put(state.locals, name, source)}

  # A name the template's data doesn't use.
  defp fresh(name, state) do
    if MapSet.member?(state.names, name),
      do: fresh(name <> "_", state),
      else: {name, %{state | names: MapSet.put(state.names, name)}}
  end

  defp temporary(kind, state) do
    count = state.count + 1
    {"__#{kind}_#{count}", %{state | count: count}}
  end

  ## Conditions

  # A condition as an if or unless tag: a value is false by its language's test.
  defp test({:not, value}, state) do
    case test(value, state) do
      {pre, {:unless, falsy}, state} -> {pre, {:if, falsy}, state}
      {pre, {:if, test}, state} -> {pre, {:unless, test}, state}
    end
  end

  defp test(expression, state) do
    if bare?(expression, state) do
      {pre, subject, state} = operand(expression, state)
      {assign, falsy, state} = falsy_test(subject, state.truth, state)
      {pre ++ assign, {:unless, falsy}, state}
    else
      {pre, test, state} = condition(expression, state)
      {pre, {:if, test}, state}
    end
  end

  defp bare?({:call, op, [_a, _b], []}, _state) when is_map_key(@comparisons, op), do: false
  defp bare?({:call, name, _args, []}, _state) when name in ["is", "truthy"], do: false
  defp bare?({op, _a, _b}, _state) when op in [:and, :or], do: false
  defp bare?({:loop, field, _up}, _state) when field in [:first, :last], do: false
  defp bare?(_expression, %{truth: truth}), do: truth != :liquid

  # A condition: the tags to put before it, the test, and the state.
  defp condition(expression, state) do
    case expression do
      {:call, "truthy", [value | truth], []} ->
        truth =
          case truth do
            [] -> :python
            [{:literal, truth}] -> String.to_existing_atom(truth)
          end

        {pre, subject, state} = operand(value, state)
        {assign, test, state} = truth_test(subject, truth, state)
        {pre ++ assign, test, state}

      {:call, "is", [value, {:literal, test}], []} when is_binary(test) ->
        {pre, x, state} = operand(value, state)

        test =
          case test do
            "liquid_empty" ->
              [x, " == empty"]

            "blank" ->
              [x, " == blank"]

            "none" ->
              [x, " == nil"]

            "undefined" ->
              [x, " == nil"]

            "defined" ->
              [x, " != nil"]

            "empty" ->
              [x, " == nil or ", x, " == false or ", x, " == empty"]

            test ->
              unsupported("Liquid has no test like Braces.Handlebars.ConversionHelpers' #{test}")
          end

        {pre, test, state}

      {:call, op, [a, b], []} when is_map_key(@comparisons, op) ->
        {pre_a, a, state} = operand(a, state)
        {pre_b, b, state} = operand(b, state)

        case @comparisons[op] do
          "contains" -> {pre_a ++ pre_b, [b, " contains ", a], state}
          op -> {pre_a ++ pre_b, [a, " ", op, " ", b], state}
        end

      {:not, value} ->
        negate(value, state)

      {op, a, b} when op in [:and, :or] ->
        # Liquid groups from the right: the left side must be one test.
        {pre_a, a, state} = condition(a, state)
        {pre_b, b, state} = condition(b, state)

        if single?(a),
          do: {pre_a ++ pre_b, [a, " #{op} ", b], state},
          else: flag(expression, state)

      {:loop, field, up} when field in [:first, :last] ->
        {[], [loop(field, up, state), " == true"], state}

      {:literal, value} when is_boolean(value) ->
        {[], [to_string(value), " == true"], state}

      value ->
        {pre, subject, state} = operand(value, state)
        {assign, test, state} = truth_test(subject, state.truth, state)
        {pre ++ assign, test, state}
    end
  end

  defp single?(test), do: not (IO.iodata_to_binary(test) =~ ~r/ (and|or) /)

  defp negate(value, state) do
    case value do
      {:call, op, [a, b], []} when op in ["eq", "ne"] ->
        condition({:call, if(op == "eq", do: "ne", else: "eq"), [a, b], []}, state)

      value when elem(value, 0) in [:call, :not, :and, :or] ->
        flag({:not, value}, state)

      value ->
        {pre, subject, state} = operand(value, state)
        {assign, test, state} = falsy_test(subject, state.truth, state)
        {pre ++ assign, test, state}
    end
  end

  # A condition Liquid can't group, captured as "1" or "": __value_1 == "1".
  defp flag({:not, value}, state) do
    {pre, test, state} = condition(value, state)
    {name, state} = temporary("value", state)

    capture =
      {:liquid,
       [
         "{% capture ",
         name,
         " %}",
         pre |> Enum.map(&render/1),
         "{% if ",
         test,
         " %}1{% endif %}{% endcapture %}"
       ], true}

    {[capture], [name, ~s( == "")], state}
  end

  defp flag(expression, state) do
    {pre, test, state} = condition(expression, state)
    {name, state} = temporary("value", state)

    capture =
      {:liquid,
       [
         "{% capture ",
         name,
         " %}",
         Enum.map(pre, &render/1),
         "{% if ",
         test,
         " %}1{% endif %}{% endcapture %}"
       ], true}

    {[capture], [name, ~s( == "1")], state}
  end

  # A value true by `truth`, tested in Liquid: the tags to put before it, and the test.
  defp truth_test(x, :liquid, state), do: {[], x, state}

  defp truth_test(x, truth, state) do
    {assign, falsy, state} = falsy_test(x, truth, state)
    {flag, state} = temporary("value", state)

    capture =
      {:liquid,
       ["{% capture ", flag, " %}{% if ", falsy, " %}{% else %}1{% endif %}{% endcapture %}"],
       true}

    {assign ++ [capture], [flag, ~s( == "1")], state}
  end

  # A value false by `truth`, tested in Liquid, which groups `a or b and c` from the right.
  defp falsy_test(x, truth, state) do
    false? = [x, " == nil or ", x, " == false"]

    case truth do
      :liquid ->
        {[], false?, state}

      :python ->
        {[], [false?, " or ", x, " == 0 or ", x, " == empty"], state}

      :javascript ->
        {[], [false?, " or ", x, " == 0 or ", x, ~s( == "")], state}

      :php ->
        {[], [false?, " or ", x, " == 0 or ", x, ~s( == "0" or ), x, " == empty"], state}

      handlebars when handlebars in [:handlebars, :handlebars_with] ->
        # `empty` takes {} too, which Handlebars takes as true: a map joins to more than "".
        {joined, state} = temporary("joined", state)
        assign = {:liquid, ["{% assign ", joined, " = ", x, ~s( | join: "" %})], true}
        zero = if handlebars == :handlebars, do: [x, " == 0 or "], else: []
        {[assign], [false?, " or ", zero, joined, ~s( == "" and ), x, " == empty"], state}

      :mustache ->
        unsupported("Liquid can't tell [] from {}, as Mustache's sections do")
    end
  end

  # Handlebars' #with takes 0 as true.
  defp with_truth(:handlebars), do: :handlebars_with
  defp with_truth(truth), do: truth

  ## Values

  # A value for a condition or a loop: a path or a literal, or a value with filters assigned
  # to a variable first.
  defp operand(expression, state) do
    {pre, value, state} = value(expression, state)

    if IO.iodata_to_binary(value) =~ ~r/\|/ do
      {name, state} = temporary("value", state)
      {pre ++ [{:liquid, ["{% assign ", name, " = ", value, " %}"], true}], name, state}
    else
      {pre, value, state}
    end
  end

  # The tags to put before a value, the value, and the state.
  defp value({:django_library_call, name, _target, _args}, _state),
    do: unsupported("The Django library member #{inspect(name)} can't be converted")

  defp value({:literal, value}, state), do: {[], literal(value), state}

  defp value({:jinja_list_pop, _receiver, _index}, _state),
    do: unsupported("Liquid can't preserve Jinja list mutation")

  defp value({:liquid_operator, operator, _left, _right}, _state),
    do: unsupported("Custom Liquid operator #{operator} can't be converted")

  defp value({:path, base, segments}, state) do
    head =
      case base do
        :root ->
          nil

        :this ->
          hd(state.contexts)

        {:up, n} ->
          Enum.at(state.contexts, n, :none)

        {:local, name} ->
          Map.get(state.locals, name, name)

        :search when state.contexts == [nil] ->
          nil

        :search ->
          unsupported("Liquid doesn't look names up through enclosing sections, as Mustache does")
      end

    case head do
      :none -> {[], "nil", state}
      {:loop, field, level} -> {[], loop(field, length(state.loops) - level, state), state}
      head -> {[], lookup(head, segments, state), state}
    end
  end

  defp value({:data, name}, _state), do: unsupported("@#{name} isn't supported")
  defp value({:loop, field, up}, state), do: {[], loop(field, up, state), state}

  defp value({:default, value, fallback, mode}, state) do
    {pre, v, state} = value(value, state)
    {pre_f, f, state} = operand(fallback, state)

    case mode do
      :empty ->
        {pre ++ pre_f, [v, " | default: ", f], state}

      mode ->
        # Liquid's default replaces "" and [] too: test the value, and assign the fallback.
        {name, state} = temporary("value", state)
        truth = if mode == :missing, do: :liquid, else: state.truth
        assign = {:liquid, ["{% assign ", name, " = ", v, " %}"], true}
        {test_pre, falsy, state} = falsy_test(name, truth, state)

        fallback =
          {:liquid, ["{% if ", falsy, " %}{% assign ", name, " = ", f, " %}{% endif %}"], true}

        {pre ++ pre_f ++ [assign] ++ test_pre ++ [fallback], name, state}
    end
  end

  # Braces.IR's map and sum of an `attribute`: Liquid's `map: "key"` and `sum: "key"`.
  defp value({:call, name, [input], [{"attribute", attribute}]}, state)
       when name in ["map", "sum"],
       do: value({:call, name <> ":liquid", [input, attribute], []}, state)

  defp value({:call, name, args, kwargs}, _state)
       when name == "map" or (name == "sum" and (kwargs != [] or length(args) > 1)),
       do: unsupported("Liquid's #{name} takes only a key")

  defp value({:call, "join", [input], []}, state),
    do: value({:call, "join", [input, {:literal, ""}], []}, state)

  defp value({:call, name, [input, property, {:literal, nil}], [{"null", _true}]}, state)
       when name in ~w(where reject has find find_index),
       do: value({:call, name, [input, property, {:literal, nil}], []}, state)

  defp value({:call, name, [input | args], kwargs}, state) when is_map_key(@filters, name) do
    if kwargs != [], do: unsupported("Liquid's filters take no named arguments")
    {pre, input, state} = value(input, state)

    {pre_args, args, state} =
      Enum.reduce(args, {[], [], state}, fn arg, {pre, args, state} ->
        {more, arg, state} = operand(arg, state)
        {pre ++ more, args ++ [arg], state}
      end)

    arguments = if args == [], do: [], else: [": ", Enum.intersperse(args, ", ")]
    {pre ++ pre_args, [input, " | ", @filters[name], arguments], state}
  end

  # Braces.IR's sort: Liquid's sort when it's case-sensitive, and sort_natural when it isn't.
  defp value({:call, "sort", [input], kwargs}, state) do
    flag = fn key ->
      case List.keyfind(kwargs, key, 0) do
        nil -> false
        {_key, {:literal, value}} -> value in [true, "true"]
        {_key, _value} -> unsupported("Liquid's sort can't take #{key} from a variable")
      end
    end

    {pre, input, state} = value(input, state)

    {pre_attribute, attribute, state} =
      case List.keyfind(kwargs, "attribute", 0) do
        nil ->
          {[], [], state}

        {_key, attribute} ->
          {pre, attribute, state} = operand(attribute, state)
          {pre, [": ", attribute], state}
      end

    name = if flag.("case_sensitive"), do: "sort", else: "sort_natural"
    reverse = if flag.("reverse"), do: " | reverse", else: []
    {pre ++ pre_attribute, [input, " | ", name, attribute, reverse], state}
  end

  defp value({:call, "tuple", _items, _kwargs}, _state),
    do: unsupported("Liquid has no list literals")

  defp value({:call, "force_escape", _args, _kwargs}, _state),
    do: unsupported("Liquid can't preserve forced HTML escaping of a marked-safe value")

  defp value({:call, name, _args, _kwargs} = expression, state) do
    if is_map_key(@comparisons, name) or name in ["is", "truthy"],
      do: boolean_value(expression, state),
      else: unsupported("Liquid has no filter like Braces.Handlebars.ConversionHelpers' #{name}")
  end

  defp value({:cond, _test, _a, _b}, _state),
    do: unsupported("Liquid has no inline if: write {% if %} around the output")

  defp value({kind, _items}, _state) when kind in [:list, :map],
    do: unsupported("Liquid has no list or map literals")

  defp value({:macro_call, name, _args, _kwargs, _caller}, _state),
    do: unsupported("Liquid has no macros: #{name} can't be converted")

  defp value({:caller, _args}, _state), do: unsupported("Liquid has no macros")
  defp value({:changed, _args}, _state), do: unsupported("Liquid has no loop.changed()")

  defp value({:get, _value, _segments}, _state),
    do: unsupported("Liquid can't read a key of a value it computes: assign the value first")

  defp value({:collect, _list, _bind, _expression}, _state),
    do: unsupported("Liquid can't write a list mapped by an expression")

  defp value({:select, _list, _bind, _condition}, _state),
    do: unsupported("Liquid has no loop filters: write {% if %} inside the loop")

  defp value(expression, state) when elem(expression, 0) in [:not, :and, :or],
    do: boolean_value(expression, state)

  # A condition's value, true or false, captured as text.
  defp boolean_value(expression, state) do
    {pre, test, state} = condition(expression, state)
    {name, state} = temporary("value", state)

    capture =
      {:liquid,
       [
         "{% capture ",
         name,
         " %}",
         Enum.map(pre, &render/1),
         "{% if ",
         test,
         " %}true{% else %}false{% endif %}{% endcapture %}"
       ], true}

    {[capture], name, state}
  end

  defp loop(field, up, state) do
    if length(state.loops) <= up, do: unsupported("A loop variable is outside its loop")
    forloop = ["forloop" | List.duplicate(".parentloop", up)]

    case field do
      :index0 -> [forloop, ".index0"]
      :index -> [forloop, ".index"]
      :revindex -> [forloop, ".rindex"]
      :revindex0 -> [forloop, ".rindex0"]
      :first -> [forloop, ".first"]
      :last -> [forloop, ".last"]
      :length -> [forloop, ".length"]
      :key -> [forloop, ".index0"]
    end
  end

  defp lookup(nil, [], _state), do: unsupported("The whole context, {{this}}, isn't supported")
  defp lookup(nil, [first | rest], state), do: [root(first), Enum.map(rest, &segment(&1, state))]
  defp lookup(head, segments, state), do: [head, Enum.map(segments, &segment(&1, state))]

  defp root(name) when is_binary(name) do
    cond do
      name =~ @reserved ->
        unsupported(
          "Names like __joined_1 and __value_1 are reserved for the Liquid's own variables"
        )

      identifier?(name) ->
        name

      true ->
        ["[", string(name), "]"]
    end
  end

  defp root(_expression), do: unsupported("A path can't start with an expression")

  # Handlebars reads a string's length as JavaScript does.
  defp segment("length", %{language: :handlebars}), do: ".size"

  defp segment(segment, _state) when is_binary(segment) do
    cond do
      segment =~ ~r/\A[0-9]+\z/ -> ["[", segment, "]"]
      identifier?(segment) -> [".", segment]
      true -> ["[", string(segment), "]"]
    end
  end

  defp segment({:literal, value}, state), do: segment(to_string(value), state)

  defp segment({:path, _base, _segments} = path, state),
    do: ["[", elem(value(path, state), 1), "]"]

  defp segment(_expression, _state), do: unsupported("Liquid can't read a key it computes")

  defp identifier?(name),
    do: name =~ ~r/\A[A-Za-z_](?:[A-Za-z0-9_-]*[A-Za-z0-9_])?\??\z/ and name not in @keywords

  defp check_name(name) do
    unless identifier?(name) and not (name =~ @reserved),
      do: unsupported("#{inspect(name)} can't be a Liquid variable")
  end

  # A string as LiquidJS reads one, its backslashes and quotes escaped.
  defp string(text) do
    cond do
      not String.contains?(text, ["\"", "\\"]) -> [?", text, ?"]
      not String.contains?(text, ["'", "\\"]) -> [?', text, ?']
      true -> [?", String.replace(text, ["\\", "\""], &("\\" <> &1)), ?"]
    end
  end

  defp literal(value) when is_binary(value), do: string(value)
  defp literal(nil), do: "nil"
  defp literal(:empty), do: "empty"
  defp literal(value) when is_boolean(value), do: to_string(value)
  defp literal(value) when is_number(value), do: to_string(value)
  defp literal(_empty), do: unsupported("Liquid has no literal for [] or {}")

  ## Tags

  defp block_tag(open, bodies, close) do
    bodies = Enum.map(bodies, &keep_whitespace/1)

    liquid =
      case bodies do
        [program, nil] ->
          [open, render_all(program), close]

        [program, inverse] when is_list(inverse) ->
          [open, render_all(program), "{% else %}", render_all(inverse), close]
      end

    {:liquid, liquid, Enum.all?(bodies, &blank?/1)}
  end

  # Shopify's Liquid drops the whitespace of a block with no output: write it as output.
  defp keep_whitespace(nil), do: nil

  defp keep_whitespace(items) do
    if blank?(items), do: Enum.map(items, &whitespace_output/1), else: items
  end

  defp whitespace_output({:text, ""}), do: {:text, ""}
  defp whitespace_output({:text, text}), do: {:liquid, ["{{ \"", text, "\" }}"], false}
  defp whitespace_output(item), do: item

  defp blank?(nil), do: true

  defp blank?(items) do
    Enum.all?(items, fn
      {:text, text} -> text =~ ~r/\A[ \t\n\r\f\v]*\z/
      {:liquid, _liquid, blank} -> blank
    end)
  end

  defp render_all(items), do: Enum.map(items, &render/1)

  defp render({:liquid, liquid, _blank}), do: liquid

  defp render({:text, text}) do
    ~r/\{[{%]/
    |> Regex.split(text, include_captures: true)
    |> Enum.map(fn
      "{{" ->
        ~s({{ "{{" }})

      "{%" ->
        ~s({{ "{%" }})

      chunk ->
        if String.ends_with?(chunk, "{"),
          do: [String.slice(chunk, 0..-2//1), ~s({{ "{" }})],
          else: chunk
    end)
  end

  # The data's names the template reads, which a loop's element mustn't hide.
  defp names(body, acc) when is_list(body), do: Enum.reduce(body, acc, &names/2)

  defp names({:path, base, [first | _]}, acc) when base in [:root, :this] and is_binary(first),
    do: MapSet.put(acc, first)

  defp names(tuple, acc) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> names(acc)
  defp names(_other, acc), do: acc

  defp unsupported(description), do: throw({:unsupported, description})
end
