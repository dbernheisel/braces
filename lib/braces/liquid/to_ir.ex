if Code.ensure_loaded?(Solid) do
  defmodule Braces.Liquid.ToIR do
    @moduledoc false
    # Reads Solid's parse of a Liquid template into a Braces.IR, in Liquid's truth: only `nil`
    # and `false` are false.
    #
    # Liquid's filters become calls by their Braces.Filters names. A block Solid takes as blank,
    # with no output but whitespace, renders nothing, so its whitespace is left out. `tablerow`,
    # `cycle`, `increment`, `decrement`, `ifchanged`, `render`, loop `limit` and `offset`, and
    # ranges are a Braces.ConversionError.

    alias Braces.ConversionError
    alias Solid.Tags

    @filters %{
      "upcase" => "upper",
      "downcase" => "lower",
      "plus" => "add",
      "minus" => "subtract",
      "times" => "multiply",
      "divided_by" => "divide",
      "size" => "length",
      "strip" => "trim",
      "strip_html" => "striptags",
      "url_encode" => "urlencode",
      "date" => "strftime"
    }

    @operators %{
      :== => "eq",
      :!= => "ne",
      :<> => "ne",
      :< => "lt",
      :> => "gt",
      :<= => "lte",
      :>= => "gte"
    }

    @loop %{
      "index" => :index,
      "index0" => :index0,
      "rindex" => :revindex,
      "rindex0" => :revindex0,
      "first" => :first,
      "last" => :last,
      "length" => :length
    }

    def convert(%Solid.Template{parsed_template: entries}, opts \\ []) do
      state = %{
        escape: Keyword.get(opts, :escape, true),
        locals: MapSet.new(),
        captured: MapSet.new(),
        loops: 0
      }

      {body, _state} = entries(entries, state)
      {:ok, %Braces.IR{body: body, truth: :liquid, language: :liquid}}
    catch
      {:unsupported, description, loc} ->
        {:error, ConversionError.exception(description: description, loc: loc(loc))}
    end

    defp loc(%{line: line, column: column}), do: %{start: %{line: line, column: column - 1}}
    defp loc(_loc), do: nil

    ## Statements

    defp entries(entries, state) do
      {statements, state} = Enum.map_reduce(entries, state, &entry/2)
      {Enum.concat(statements), state}
    end

    # A block's body, and the state after it: a variable assigned in a block is set after it.
    defp block_body(entries, blank, state) do
      entries = if blank, do: drop_whitespace(entries), else: entries
      entries(entries, state)
    end

    defp drop_whitespace(entries),
      do: Enum.reject(entries, &(match?(%Solid.Text{}, &1) and blank_text?(&1)))

    defp blank_text?(%Solid.Text{text: text}), do: text =~ ~r/\A[ \n\r\t\f\v]*\z/

    defp entry(%Solid.Text{text: text}, state), do: {[{:text, text}], state}

    defp entry(%Solid.Object{} = object, state), do: {[output(object, state)], state}
    defp entry(%Tags.EchoTag{object: object}, state), do: {[output(object, state)], state}
    defp entry(%Tags.RawTag{text: text}, state), do: {[{:text, text}], state}
    defp entry(%Tags.CommentTag{}, state), do: {[], state}
    defp entry(%Tags.InlineCommentTag{}, state), do: {[], state}

    defp entry(%Tags.IfTag{} = tag, state) do
      condition = condition(tag.condition, state)
      condition = if tag.tag_name == :unless, do: {:not, condition}, else: condition
      {body, state} = block_body(tag.body, tag.blank, state)

      {elsifs, state} =
        Enum.map_reduce(tag.elsifs, state, fn {condition, body}, state ->
          condition = condition(condition, state)
          {body, state} = block_body(body, tag.blank, state)
          {{condition, body}, state}
        end)

      {else_body, state} = block_body(tag.else_body, tag.blank, state)
      else_body = if tag.else_body == [], do: nil, else: else_body
      {[at(tag, {:if, [{condition, body} | elsifs], else_body})], state}
    end

    defp entry(%Tags.CaseTag{} = tag, state) do
      subject = value(tag.argument, state)

      {branches, state} =
        Enum.map_reduce(tag.cases, state, fn {whens, body}, state ->
          {body, state} = block_body(body, tag.blank, state)

          condition =
            case whens do
              :else ->
                :else

              values ->
                values
                |> Enum.map(&{:call, "eq", [subject, value(&1, state)], []})
                |> Enum.reduce(&{:or, &2, &1})
            end

          {{condition, body}, state}
        end)

      {whens, elses} = Enum.split_with(branches, fn {condition, _body} -> condition != :else end)
      else_body = Enum.flat_map(elses, &elem(&1, 1))

      statement =
        case whens do
          [] -> else_body
          whens -> [{:if, whens, if(elses == [], do: nil, else: else_body)}]
        end

      {Enum.map(statement, &at(tag, &1)), state}
    end

    defp entry(%Tags.ForTag{} = tag, state) do
      if tag.parameters != %{},
        do: unsupported("Loops with limit or offset aren't supported", tag)

      list = value(tag.enumerable, state)
      list = if tag.reversed, do: {:call, "reverse", [list], []}, else: list
      name = tag.variable.identifier
      inner = %{state | locals: MapSet.put(state.locals, name), loops: state.loops + 1}
      {body, inner} = block_body(tag.body, tag.blank, inner)

      {else_body, state} =
        block_body(tag.else_body, tag.blank, %{
          state
          | locals: MapSet.union(state.locals, MapSet.delete(inner.locals, name))
        })

      else_body = if tag.else_body == [], do: nil, else: else_body
      {[at(tag, {:for, list, {:item, name}, body, else_body, false})], state}
    end

    defp entry(
           %Tags.AssignTag{argument: %Solid.Variable{identifier: name, accesses: []}} = tag,
           state
         ) do
      value = object_value(tag.object, state)
      {[at(tag, {:assign, name, value})], %{state | locals: MapSet.put(state.locals, name)}}
    end

    defp entry(
           %Tags.CaptureTag{argument: %Solid.Variable{identifier: name, accesses: []}} = tag,
           state
         ) do
      {body, state} = entries(tag.body, state)
      # What's captured was escaped as it was written.
      {[at(tag, {:capture, name, body})],
       %{
         state
         | locals: MapSet.put(state.locals, name),
           captured: MapSet.put(state.captured, name)
       }}
    end

    defp entry(%Tags.BreakTag{}, state), do: {[:break], state}
    defp entry(%Tags.ContinueTag{}, state), do: {[:continue], state}

    defp entry(%struct{} = tag, _state) do
      name =
        struct
        |> Module.split()
        |> List.last()
        |> String.replace_suffix("Tag", "")
        |> Macro.underscore()

      unsupported("{% #{name} %} isn't supported", tag)
    end

    defp at(%{loc: %{line: line, column: column}}, statement),
      do: {:at, %{line: line, column: column - 1}, statement}

    defp at(_tag, statement), do: statement

    # `| escape` last writes the value escaped, and nothing else escapes it again.
    defp output(%Solid.Object{filters: filters} = object, state) do
      {filters, escape} =
        case Enum.split(filters, -1) do
          {rest, [%Solid.Filter{function: name, positional_arguments: []}]}
          when name in ["escape", "escape_once"] ->
            {rest, true}

          _other ->
            {filters, state.escape and not captured?(object, state)}
        end

      at(object, {:output, object_value(%{object | filters: filters}, state), escape})
    end

    defp captured?(
           %Solid.Object{argument: %Solid.Variable{identifier: name, accesses: []}, filters: []},
           state
         ),
         do: MapSet.member?(state.captured, name)

    defp captured?(_object, _state), do: false

    ## Expressions

    defp object_value(%Solid.Object{argument: argument, filters: filters}, state),
      do: filters(value(argument, state), filters, state)

    defp filters(value, filters, state), do: Enum.reduce(filters, value, &filter(&1, &2, state))

    defp filter(%Solid.Filter{named_arguments: named} = filter, _value, _state) when named != %{},
      do: unsupported("The #{filter.function} filter's named arguments aren't supported", filter)

    defp filter(
           %Solid.Filter{function: "default", positional_arguments: [fallback]},
           value,
           state
         ),
         do: {:default, value, value(fallback, state), :empty}

    defp filter(%Solid.Filter{function: name, positional_arguments: args}, value, state),
      do: {:call, Map.get(@filters, name, name), [value | Enum.map(args, &value(&1, state))], []}

    defp value(%Solid.Literal{value: %Solid.Literal.Empty{}} = literal, _state),
      do: unsupported("empty is only compared with", literal)

    defp value(%Solid.Literal{value: %Solid.Literal.Blank{}} = literal, _state),
      do: unsupported("blank is only compared with", literal)

    defp value(%Solid.Literal{value: value}, _state), do: {:literal, value}
    defp value(%Solid.Range{} = range, _state), do: unsupported("Ranges aren't supported", range)

    defp value(%Solid.Variable{identifier: "forloop", accesses: accesses} = variable, state)
         when state.loops > 0 do
      {up, rest} = parentloops(Enum.map(accesses, &access_name/1), 0)

      case rest do
        [field] when is_map_key(@loop, field) and up < state.loops -> {:loop, @loop[field], up}
        _other -> unsupported("#{variable} isn't supported", variable)
      end
    end

    defp value(%Solid.Variable{identifier: name, accesses: accesses}, state) do
      base = if MapSet.member?(state.locals, name), do: {:local, name}, else: :root
      accesses(accesses, {:path, base, [name]}, state) |> unroot()
    end

    defp parentloops(["parentloop" | rest], up), do: parentloops(rest, up + 1)
    defp parentloops(rest, up), do: {up, rest}

    defp access_name(%Solid.AccessLiteral{value: value}), do: value
    defp access_name(_access), do: nil

    # {:path, :root, [name | segments]} for data, {:path, {:local, name}, segments} for a
    # variable.
    defp unroot({:path, {:local, name}, [name | segments]}), do: {:path, {:local, name}, segments}
    defp unroot(value), do: value

    # .size, .first and .last read a list's length and ends, as filters do.
    defp accesses([], value, _state), do: value

    defp accesses([%Solid.AccessLiteral{access_type: :dot, value: property} | rest], value, state)
         when property in ["size", "first", "last"] do
      call = %{"size" => "length", "first" => "first", "last" => "last"}[property]
      accesses(rest, {:call, call, [unroot(value)], []}, state)
    end

    defp accesses([access | rest], {:path, base, segments}, state) do
      segment =
        case access do
          %Solid.AccessLiteral{value: value} -> to_string(value)
          %Solid.AccessVariable{variable: variable} -> value(variable, state)
        end

      accesses(rest, {:path, base, segments ++ [segment]}, state)
    end

    defp accesses([access | _rest], _value, _state),
      do: unsupported("A property of a filter's value isn't supported", access)

    ## Conditions: Liquid groups `a and b or c` from the right.

    defp condition(%Solid.UnaryCondition{} = condition, state) do
      value = filters(value(condition.argument, state), condition.argument_filters, state)
      child(value, condition.child_condition, state)
    end

    defp condition(%Solid.BinaryCondition{} = condition, state) do
      left =
        filters(
          value_or_literal(condition.left_argument, state),
          condition.left_argument_filters,
          state
        )

      right =
        filters(
          value_or_literal(condition.right_argument, state),
          condition.right_argument_filters,
          state
        )

      child(compare(left, condition.operator, right, condition), condition.child_condition, state)
    end

    defp child(value, nil, _state), do: value
    defp child(value, {op, condition}, state), do: {op, value, condition(condition, state)}

    defp value_or_literal(%Solid.Literal{value: %Solid.Literal.Empty{}}, _state), do: :empty
    defp value_or_literal(%Solid.Literal{value: %Solid.Literal.Blank{}}, _state), do: :blank
    defp value_or_literal(argument, state), do: value(argument, state)

    defp compare(value, op, special, _node)
         when special in [:empty, :blank] and op in [:==, :!=, :<>],
         do: negate(op != :==, test(value, special))

    defp compare(special, op, value, _node)
         when special in [:empty, :blank] and op in [:==, :!=, :<>],
         do: negate(op != :==, test(value, special))

    defp compare(_a, _op, special, node) when special in [:empty, :blank],
      do: unsupported("Ordering with #{special} isn't supported", node)

    defp compare(special, _op, _b, node) when special in [:empty, :blank],
      do: unsupported("Ordering with #{special} isn't supported", node)

    defp compare(a, :contains, b, _node), do: {:call, "in", [b, a], []}
    defp compare(a, op, b, _node), do: {:call, @operators[op], [a, b], []}

    defp test(value, :empty), do: {:call, "is", [value, {:literal, "liquid_empty"}], []}
    defp test(value, :blank), do: {:call, "is", [value, {:literal, "blank"}], []}

    defp negate(true, value), do: {:not, value}
    defp negate(false, value), do: value

    defp unsupported(description, node),
      do: throw({:unsupported, description, Map.get(node, :loc)})
  end
end
