defmodule Braces.Jinja do
  @moduledoc """
  Jinja templates, rendered as Jinja renders them.

      iex> Braces.Jinja.render_to_string("{% for user in users %}{{ loop.index }}. {{ user.name|title }} {% endfor %}", %{"users" => [%{"name" => "ada"}]})
      {:ok, "1. Ada "}

      iex> Braces.Jinja.render_to_string("{{ name|default('friend')|title }}", %{})
      {:ok, "Friend"}

  ## Rendering

  `render/3` renders a template with its data. `compile/2` compiles one to render many times,
  and the ``~JINJA`` sigil compiles it with your code, so a template that can't be rendered is a
  `CompileError` at its line:

      import Braces.Jinja, only: :sigils
      Braces.render(~JINJA"Hi {{ name }}", data)

  `Braces.Jinja.Phoenix.Engine` renders ``.jinja`` files in Phoenix. `Braces.convert/2` converts Jinja
  to and from the other languages.

  ## What renders

    * Values: `{{ user.name }}`, `{{ user['first name'] }}`, `{{ items[0] }}`, with filters,
      `{{ name|upper }}`, `{{ text|truncate(40) }}`, and expressions: `a ~ b`, `a + b * 2`,
      `-a`, `'x' in list`, comparisons, `and`, `or` and `not`.
    * `{% if %}`, `{% elif %}`, `{% else %}`; `{% for item in items %}` with `{% else %}`, and
      `{% for key, value in map.items() %}`; `loop.index`, `loop.index0`, `loop.first`,
      `loop.last`, `loop.length`, `loop.revindex` and `loop.revindex0`.
    * Tests: `x is defined`, `x is not divisibleby 3`, and the others of `Braces.Filters`.
    * `{% set %}` and `{% set %}…{% endset %}`, scoped as Jinja scopes them: one set in a loop
      is the loop's.
    * `{# comments #}`, `{% raw %}`, and whitespace control, `{%- … -%}`.

  Filters are the functions of `Braces.Filters`; give `helpers:` for others. Values are true
  and false as in Python: `0`, `""`, `[]` and `{}` are false.

  Values are HTML-escaped, except with `|safe`, as Jinja does with autoescaping on. Pass
  `escape: false` to render as Jinja does without it, where `|escape` still escapes.

  Macros, `{% include %}`, `{% extends %}` and blocks, loop filters (`for x in y if z`) and the
  other tags are a `Braces.ConversionError` with the tag's line and column. `Braces.Django`,
  `Braces.Nunjucks`, `Braces.Twig`, `Braces.Tera` and `Braces.HubL` render
  Jinja's relatives.
  """

  alias Braces.Dialect

  @end_tags %{"if" => "endif", "unless" => "endunless", "for" => "endfor", "set" => "endset"}

  @tera_arguments %{
    "default" => ["value"],
    "truncate_after" => ["length", "end"],
    "replace" => ["from", "to"],
    "join" => ["sep"],
    "split" => ["pat"],
    "round" => ["precision"],
    "strftime" => ["format"]
  }

  # The tests of each dialect, and the names Braces.Filters' `is` gives them.
  @tests %{
    "defined" => "defined",
    "undefined" => "undefined",
    "none" => "none",
    "even" => "even",
    "odd" => "odd",
    "number" => "number",
    "string" => "string",
    "sequence" => "sequence",
    "mapping" => "mapping",
    "divisibleby" => "divisibleby",
    "truthy" => "truthy",
    "string_containing" => "string_containing",
    "string_startingwith" => "string_startingwith",
    "iterable" => "iterable",
    "sameas" => "sameas"
  }
  @dialect_tests %{
    twig: %{"null" => "none", "empty" => "empty", "iterable" => "iterable"},
    # JavaScript iterates lists and strings, not objects.
    nunjucks: %{"iterable" => "js_iterable"},
    tera: %{
      "iterable" => "iterable",
      "object" => "mapping",
      "starting_with" => "string_startingwith",
      "ending_with" => "string_endingwith",
      "containing" => "containing"
    }
  }

  use Braces.Jinja.Language, dialect: :jinja, sigil: "JINJA", name: "Jinja"

  # dialect: :jinja, :nunjucks, :twig, :tera, :django, or :hubl (HubSpot's Jinja).
  @doc false
  def __convert__(source, dialect, opts) do
    with {:ok, ir} <- __to_ir__(source, dialect, opts), do: Braces.Handlebars.FromIR.print(ir)
  end

  @doc false
  def __to_ir__(source, dialect, opts) do
    opts = Keyword.validate!(opts, escape: true)

    state = %{
      source: source,
      dialect: dialect,
      escape: opts[:escape],
      params: [],
      loops: 0,
      loop_stack: [],
      sets: []
    }

    with {:ok, tokens} <- tokenize(source, dialect),
         state = %{state | sets: sets(tokens, dialect)},
         {:ok, body, []} <- statements(tokens, state, nil) do
      {:ok, %Braces.IR{body: body, truth: truth(dialect), language: dialect}}
    else
      {:ok, _body, [{:tag, name, _args, offset} | _rest]} ->
        {:error, Dialect.error("{% #{name} %} has no block to belong to", source, offset)}

      {:error, %Braces.ConversionError{} = error} ->
        {:error, error}

      {:error, description} ->
        {:error, Braces.ConversionError.exception(description: description, loc: nil)}
    end
  end

  ## Tokens: text, {{ output }} and {% tags %}, with comments dropped and `-` applied.

  defp tokenize(source, dialect), do: tokenize(source, dialect, 0, [])

  defp tokenize(source, dialect, position, acc) do
    case :binary.match(source, ["{{", "{%", "{#"],
           scope: {position, byte_size(source) - position}
         ) do
      :nomatch ->
        text = binary_part(source, position, byte_size(source) - position)
        {:ok, [{:text, text} | acc] |> Enum.reverse() |> apply_trim()}

      {start, 2} ->
        text = {:text, binary_part(source, position, start - position)}
        opener = binary_part(source, start, 2)

        with {:ok, token, next} <- tag(source, dialect, opener, start) do
          tokenize(source, dialect, next, [token, text | acc])
        end
    end
  end

  defp tag(source, _dialect, "{#", start) do
    case :binary.match(source, "#}", scope: {start + 2, byte_size(source) - start - 2}) do
      {stop, 2} ->
        inner = binary_part(source, start + 2, stop - start - 2)
        {:ok, {:skip, String.starts_with?(inner, "-"), String.ends_with?(inner, "-")}, stop + 2}

      :nomatch ->
        {:error, Dialect.error("{# has no #}", source, start)}
    end
  end

  defp tag(source, dialect, opener, start) do
    close = if opener == "{{", do: "}}", else: "%}"

    with {:ok, stop} <- closing(source, start + 2, close, nil) do
      inner = binary_part(source, start + 2, stop - start - 2)
      {left, inner} = strip_marker(inner, :leading, dialect)
      {right, inner} = strip_marker(inner, :trailing, dialect)
      inner = String.trim(inner)
      next = stop + 2

      if opener == "{{" do
        {:ok, {:out, inner, start, left, right}, next}
      else
        {name, args} = split_tag(inner)
        block_text(source, dialect, name, args, start, left, right, next)
      end
    else
      :error -> {:error, Dialect.error("#{opener} has no #{close}", source, start)}
    end
  end

  # {% raw %}, {% verbatim %} and {% comment %} hold text that isn't read.
  defp block_text(source, _dialect, name, _args, start, left, right, next)
       when name in ["raw", "verbatim", "comment"] do
    ending = ~r/\{%-?\s*end#{name}\s*-?%\}/

    case Regex.run(ending, source, return: :index, offset: next) do
      [{stop, length}] ->
        text = binary_part(source, next, stop - next)
        token = if name == "comment", do: {:skip, left, right}, else: {:raw, text, left, right}
        {:ok, token, stop + length}

      nil ->
        {:error, Dialect.error("{% #{name} %} has no {% end#{name} %}", source, start)}
    end
  end

  defp block_text(_source, dialect, "elseif", args, start, left, right, next)
       when dialect in [:twig, :nunjucks],
       do: {:ok, {:tag, "elif", args, start, left, right}, next}

  defp block_text(_source, _dialect, name, args, start, left, right, next),
    do: {:ok, {:tag, name, args, start, left, right}, next}

  # The end of a tag, past quoted strings.
  defp closing(source, position, close, quote) when position < byte_size(source) - 1 do
    case {binary_part(source, position, 1), quote} do
      {"\\", q} when q != nil ->
        closing(source, position + 2, close, quote)

      {q, nil} when q in ["'", "\""] ->
        closing(source, position + 1, close, q)

      {q, q} ->
        closing(source, position + 1, close, nil)

      {_char, nil} ->
        if binary_part(source, position, 2) == close,
          do: {:ok, position},
          else: closing(source, position + 1, close, nil)

      {_char, _quote} ->
        closing(source, position + 1, close, quote)
    end
  end

  defp closing(_source, _position, _close, _quote), do: :error

  # `-` strips all whitespace; Twig's `~` strips spaces and tabs, and not newlines.
  defp strip_marker("-" <> rest, :leading, _dialect), do: {true, rest}
  defp strip_marker("~" <> rest, :leading, :twig), do: {:line, rest}
  defp strip_marker(inner, :leading, _dialect), do: {false, inner}

  defp strip_marker(inner, :trailing, dialect) do
    cond do
      String.ends_with?(inner, "-") -> {true, String.slice(inner, 0..-2//1)}
      dialect == :twig and String.ends_with?(inner, "~") -> {:line, String.slice(inner, 0..-2//1)}
      true -> {false, inner}
    end
  end

  defp split_tag(inner) do
    case String.split(inner, ~r/\s+/, parts: 2) do
      [name, args] -> {name, args}
      [name] -> {name, ""}
    end
  end

  # `-` strips the whitespace next to a tag; then the tokens are text, output and tags.
  defp apply_trim(tokens) do
    tokens
    |> Enum.with_index()
    |> Enum.map(fn
      {{:text, text}, index} ->
        text =
          case left_trim(Enum.at(tokens, index - 1), index) do
            true -> String.trim_leading(text)
            :line -> String.replace(text, ~r/\A[ \t\x00\x0B]+/, "")
            false -> text
          end

        text =
          case right_trim(Enum.at(tokens, index + 1)) do
            true -> String.trim_trailing(text)
            :line -> String.replace(text, ~r/[ \t\x00\x0B]+\z/, "")
            false -> text
          end

        {:text, text}

      {token, _index} ->
        token
    end)
    |> Enum.flat_map(fn
      {:skip, _left, _right} -> []
      {:raw, text, _left, _right} -> [{:text, text}]
      {:out, inner, offset, _left, _right} -> [{:out, inner, offset}]
      {:tag, name, args, offset, _left, _right} -> [{:tag, name, args, offset}]
      {:text, text} -> [{:text, text}]
    end)
  end

  defp left_trim(_token, 0), do: false
  defp left_trim(token, _index), do: elem(token, tuple_size(token) - 1)
  defp right_trim(nil), do: false
  defp right_trim({:text, _text}), do: false
  defp right_trim(token), do: elem(token, tuple_size(token) - 2)

  ## Statements

  defp statements(tokens, state, closers), do: statements(tokens, state, closers, [])

  defp statements([], _state, nil, acc), do: {:ok, Enum.reverse(acc), []}

  defp statements([], state, {name, offset, _closers}, _acc),
    do:
      {:error,
       Dialect.error("{% #{name} %} has no {% #{@end_tags[name]} %}", state.source, offset)}

  defp statements([{:text, text} | rest], state, closers, acc),
    do: statements(rest, state, closers, [Dialect.text(text) | acc])

  defp statements([{:out, inner, offset} | rest], state, closers, acc) do
    with {:ok, statement} <- output(inner, offset, state),
         do: statements(rest, state, closers, [at(statement, offset, state) | acc])
  end

  defp statements([{:tag, name, args, offset} = token | rest], state, closers, acc) do
    cond do
      closers != nil and name in elem(closers, 2) ->
        {:ok, Enum.reverse(acc), [token | rest]}

      name == "if" or (name == "unless" and state.dialect == :hubl) ->
        with {:ok, block, rest} <- if_block(name, args, offset, rest, state),
             do: statements(rest, state, closers, [at(block, offset, state) | acc])

      name == "for" ->
        with {:ok, block, rest} <- for_block(args, offset, rest, state),
             do: statements(rest, state, closers, [at(block, offset, state) | acc])

      name in ["set", "set_global"] and state.dialect != :django ->
        with {:ok, statement, rest} <- set(name, args, offset, rest, state),
             do: statements(rest, state, closers, [at(statement, offset, state) | acc])

      name in ["elif", "else", "empty", "endif", "endunless", "endfor"] ->
        {:error, Dialect.error("{% #{name} %} has no block to belong to", state.source, offset)}

      true ->
        {:error, Dialect.error("The tag {% #{name} %} isn't supported", state.source, offset)}
    end
  end

  # A statement with its line and column, for a conversion's errors.
  defp at(statement, offset, state) do
    {line, column} = Dialect.position(state.source, offset)
    {:at, %{line: line, column: column}, statement}
  end

  defp if_block(name, args, offset, tokens, state) do
    closing = @end_tags[name]
    closers = if name == "if", do: ["elif", "else", closing], else: ["else", closing]

    with {:ok, condition} <- expression(args, offset, state),
         {:ok, program, rest} <- statements(tokens, state, {name, offset, closers}),
         {:ok, inverse, rest} <- if_inverse(name, offset, rest, state) do
      {:ok, Dialect.block(name, [condition], program, inverse), rest}
    end
  end

  defp if_inverse(name, _offset, [{:tag, closing, _args, _at} | rest], _state)
       when closing in ["endif", "endunless"],
       do: if(closing == @end_tags[name], do: {:ok, nil, rest})

  defp if_inverse(name, offset, [{:tag, "else", _args, _at} | rest], state) do
    with {:ok, inverse, rest} <- statements(rest, state, {name, offset, [@end_tags[name]]}),
         [{:tag, _closing, _args, _end} | rest] <- rest,
         do: {:ok, inverse, rest}
  end

  defp if_inverse("if", offset, [{:tag, "elif", args, at} | rest], state) do
    with {:ok, block, rest} <- if_block("if", args, at, rest, state) do
      _ = offset
      {:ok, Dialect.chained(block), rest}
    end
  end

  defp for_block(args, offset, tokens, state) do
    error = fn description -> {:error, Dialect.error(description, state.source, offset)} end
    closers = {"for", offset, ["else", "empty", "endfor"]}

    with :ok <-
           if(args =~ ~r/\sif\s/,
             do: error.("Loop filters, {% for … if … %}, aren't supported"),
             else: :ok
           ),
         {:ok, names, list_source, reversed?} <- for_args(args, error),
         {:ok, list} <- expression(list_source, offset, state),
         list = if(reversed?, do: Dialect.sub("reverse", [list]), else: list),
         inner = %{
           state
           | params: names ++ state.params,
             loops: state.loops + 1,
             loop_stack: [offset | state.loop_stack]
         },
         {:ok, program, rest} <- statements(tokens, inner, closers),
         {:ok, inverse, rest} <- for_inverse(rest, offset, state) do
      params = if match?([_key, _value], names), do: Enum.reverse(names), else: names
      {:ok, Dialect.block("each", [list], program, inverse, params), rest}
    end
  end

  defp for_args(args, error) do
    case Regex.run(~r/\A(\w+)(?:\s*,\s*(\w+))?\s+in\s+(.+?)(\s+reversed)?\z/s, String.trim(args)) do
      [_all, name, "", list | reversed] ->
        {:ok, [name], list, reversed != []}

      [_all, key, value, list | reversed] ->
        list =
          list |> String.replace_suffix(".items()", "") |> String.replace_suffix(".items", "")

        {:ok, [key, value], list, reversed != []}

      nil ->
        error.("{% for #{args} %} isn't a loop that can be converted")
    end
  end

  defp for_inverse([{:tag, "endfor", _args, _at} | rest], _offset, _state), do: {:ok, nil, rest}

  defp for_inverse([{:tag, name, _args, _at} | rest], offset, state)
       when name in ["else", "empty"] do
    with {:ok, inverse, rest} <- statements(rest, state, {"for", offset, ["endfor"]}),
         [{:tag, "endfor", _args, _end} | rest] <- rest,
         do: {:ok, inverse, rest}
  end

  ## Variables

  # Each {% set %}: its name, where it is, the loop it's in, and whether it captures a block.
  # Jinja, HubL and Tera keep a variable set in a loop in the loop's turn; Twig and Nunjucks
  # set it outside, as Liquid does.
  defp sets(tokens, dialect) do
    {sets, _stack} =
      Enum.reduce(tokens, {[], []}, fn
        {:tag, "for", _args, offset}, {sets, stack} ->
          {sets, [offset | stack]}

        {:tag, "endfor", _args, _offset}, {sets, stack} ->
          {sets, Enum.drop(stack, 1)}

        {:tag, tag, args, offset}, {sets, stack} when tag in ["set", "set_global"] ->
          case Regex.run(~r/\A\s*(\w+)\s*(=)?/, args) do
            [_all, name | assign] ->
              loop = if tag == "set" and dialect in [:jinja, :hubl, :tera], do: List.first(stack)
              depth = if loop, do: length(stack), else: 0
              set = %{name: name, offset: offset, loop: loop, depth: depth, capture: assign == []}
              {[set | sets], stack}

            nil ->
              {sets, stack}
          end

        _token, acc ->
          acc
      end)

    sets
  end

  # The variable a name read at `offset` is, if a {% set %} before it set it in a loop it's in.
  defp variable(name, offset, state) do
    state.sets
    |> Enum.filter(
      &(&1.name == name and &1.offset < offset and (&1.loop == nil or &1.loop in state.loop_stack))
    )
    |> Enum.max_by(& &1.depth, fn -> nil end)
  end

  defp variable_name(%{name: name, depth: 0}), do: name
  defp variable_name(%{name: name, depth: depth}), do: "#{name}_loop#{depth}"

  defp set(tag, args, offset, rest, state) do
    [set] = Enum.filter(state.sets, &(&1.offset == offset))
    name = variable_name(set)

    case Regex.run(~r/\A\s*\w+\s*=\s*(.+)\z/s, args) do
      [_all, value] ->
        with {:ok, value} <- expression(value, offset, state),
             do: {:ok, {:assign, name, value}, rest}

      nil when tag == "set" and set.capture ->
        with {:ok, body, [{:tag, "endset", _args, _at} | rest]} <-
               statements(rest, state, {"set", offset, ["endset"]}),
             do: {:ok, {:capture, name, body}, rest}

      nil ->
        {:error,
         Dialect.error(
           "{% #{tag} #{String.trim(args)} %} can't be converted",
           state.source,
           offset
         )}
    end
  end

  ## {{ output }}

  defp output(inner, offset, state) do
    with {:ok, tree} <- parse(inner, offset, state) do
      {tree, escaped} = escaping(tree, state.escape)

      escaped = escaped and not captured?(tree, offset, state)

      with {:ok, expression} <- tree(tree, offset, state) do
        case expression do
          # {{@first}} would call the `first` helper: write the boolean as the language does.
          {:loop, field, _up} when field in [:first, :last] ->
            {yes, no} = booleans(state.dialect)
            {:ok, Dialect.block("if", [expression], [Dialect.text(yes)], [Dialect.text(no)])}

          {:literal, value} ->
            {:ok, Dialect.text(literal_text(value))}

          expression ->
            {:ok, Dialect.out(expression, escaped)}
        end
      end
    end
  end

  defp captured?({:var, [name]}, offset, state) do
    case variable(name, offset, state) do
      %{capture: true} -> true
      _set -> false
    end
  end

  defp captured?(_tree, _offset, _state), do: false

  # `|safe` writes the value as it is and `|escape` escapes it, when they're the last filter.
  defp escaping({:filter, "safe", input, [], []}, _escape),
    do: {elem(escaping(input, false), 0), false}

  defp escaping({:filter, name, input, [], []}, _escape)
       when name in ["escape", "e", "forceescape", "escape_html"],
       do: {elem(escaping(input, true), 0), true}

  defp escaping(tree, escape), do: {tree, escape}

  @doc false
  # Which values each dialect takes as false.
  def truth(:nunjucks), do: :javascript
  def truth(:twig), do: :php
  def truth(_dialect), do: :python

  defp booleans(dialect) when dialect in [:nunjucks, :tera], do: {"true", "false"}
  defp booleans(:twig), do: {"1", ""}
  defp booleans(_dialect), do: {"True", "False"}

  defp literal_text(nil), do: "None"
  defp literal_text(true), do: "True"
  defp literal_text(false), do: "False"
  defp literal_text(value), do: to_string(value)

  defp expression(source, offset, state) do
    with {:ok, tree} <- parse(source, offset, state), do: tree(tree, offset, state)
  end

  ## Expressions to Handlebars

  @operators %{
    "==" => "eq",
    "!=" => "ne",
    "<" => "lt",
    ">" => "gt",
    "<=" => "lte",
    ">=" => "gte",
    "+" => "add",
    "-" => "subtract",
    "*" => "multiply",
    "/" => "divide",
    "%" => "modulo",
    "~" => "concat",
    "and" => "and",
    "or" => "or",
    "in" => "in"
  }

  defp tree({:literal, value}, _offset, _state) when is_binary(value),
    do: {:ok, Dialect.string(value)}

  defp tree({:literal, value}, _offset, _state) when is_number(value),
    do: {:ok, Dialect.number(value)}

  defp tree({:literal, value}, _offset, _state) when is_boolean(value),
    do: {:ok, Dialect.boolean(value)}

  defp tree({:literal, nil}, _offset, _state), do: {:ok, Dialect.null()}

  defp tree({:literal, empty}, _offset, _state) when empty in [[], %{}],
    do: {:ok, {:literal, empty}}

  defp tree({:var, [head | rest] = parts}, offset, state) do
    loop = loop_name(state.dialect)

    cond do
      head in state.params ->
        {:ok, {:path, {:local, head}, rest}}

      head == loop and state.loops > 0 ->
        loop_variable(rest, offset, state)

      set = variable(head, offset, state) ->
        {:ok, {:path, {:local, variable_name(set)}, rest}}

      true ->
        {:ok, {:path, :root, parts}}
    end
  end

  defp tree({:not, value}, offset, state) do
    with {:ok, value} <- tree(value, offset, state), do: {:ok, {:not, value}}
  end

  defp tree({:negate, value}, offset, state) do
    with {:ok, value} <- tree(value, offset, state),
         do: {:ok, Dialect.sub("subtract", [Dialect.number(0), value])}
  end

  defp tree({:binary, "not in", a, b}, offset, state) do
    with {:ok, contains} <- tree({:binary, "in", a, b}, offset, state),
         do: {:ok, {:not, contains}}
  end

  defp tree({:binary, operator, a, b}, offset, state) when operator in ["and", "or"] do
    with {:ok, a} <- tree(a, offset, state),
         {:ok, b} <- tree(b, offset, state),
         do: {:ok, {String.to_atom(operator), a, b}}
  end

  defp tree({:binary, operator, a, b}, offset, state) do
    with {:ok, a} <- tree(a, offset, state),
         {:ok, b} <- tree(b, offset, state),
         do: {:ok, Dialect.sub(@operators[operator], [a, b])}
  end

  defp tree({:test, negate, value, test, args}, offset, state) do
    tests = Map.merge(@tests, Map.get(@dialect_tests, state.dialect, %{}))

    case Map.fetch(tests, test) do
      {:ok, name} ->
        with {:ok, [value | args]} <- convert_all([value | args], offset, state) do
          test = Dialect.sub("is", [value, Dialect.string(name) | args])
          {:ok, if(negate, do: Dialect.sub("not", [test]), else: test)}
        end

      :error ->
        {:error, Dialect.error("The test \"#{test}\" isn't supported", state.source, offset)}
    end
  end

  # HubL's personalization_token("contact.firstname", "there").
  defp tree(
         {:call, "personalization_token", [{:literal, path} | fallback], []},
         offset,
         %{dialect: :hubl} = state
       )
       when is_binary(path) do
    tree = {:var, String.split(path, ".")}

    case fallback do
      [] -> tree(tree, offset, state)
      [fallback] -> tree({:filter, "default", tree, [fallback], []}, offset, state)
    end
  end

  defp tree({:call, name, args, kwargs}, offset, state) do
    with {:ok, args} <- convert_all(args, offset, state),
         {:ok, kwargs} <- convert_hash(kwargs, offset, state),
         do: {:ok, Dialect.sub(name, args, kwargs)}
  end

  defp tree({:filter, "safe", input, [], []}, offset, state), do: tree(input, offset, state)

  # Twig's a ?? b.
  defp tree({:coalesce, a, b}, offset, state) do
    with {:ok, [a, b]} <- convert_all([a, b], offset, state),
         do: {:ok, {:default, a, b, :missing}}
  end

  defp tree({:interpolated, _value}, offset, state),
    do:
      {:error,
       Dialect.error("String interpolation, \"#{"#"}{…}\", isn't supported", state.source, offset)}

  defp tree({:filter, name, input, args, kwargs}, offset, state) do
    {name, args, kwargs} = filter(state.dialect, name, args, kwargs)

    with {:ok, [input | args]} <- convert_all([input | args], offset, state),
         {:ok, kwargs} <- convert_hash(kwargs, offset, state) do
      case {name, args, kwargs} do
        {"default", [fallback], []} ->
          {:ok, {:default, input, fallback, :falsy}}

        {"default", [fallback], [{"undefined", _}]} ->
          {:ok, {:default, input, fallback, :missing}}

        {"default", [fallback], [{"empty", _}]} ->
          {:ok, {:default, input, fallback, :empty}}

        _other ->
          {:ok, Dialect.sub(name, [input | args], kwargs)}
      end
    end
  end

  # Jinja's default replaces only a missing value, unless its second argument is true.
  defp filter(dialect, name, [fallback], kwargs)
       when dialect in [:jinja, :hubl, :nunjucks] and name in ["default", "d"],
       do: {"default", [fallback], [{"undefined", {:literal, true}} | kwargs]}

  defp filter(dialect, name, [fallback, {:literal, true}], kwargs)
       when dialect in [:jinja, :hubl, :nunjucks] and name in ["default", "d"],
       do: {"default", [fallback], kwargs}

  # Twig's replaces an empty value, and not 0.
  defp filter(:twig, "default", [fallback], kwargs),
    do: {"default", [fallback], [{"empty", {:literal, true}} | kwargs]}

  # Tera's filters take keyword arguments: default(value="x"), truncate(length=10).
  defp filter(:tera, name, [], kwargs) when is_map_key(@tera_arguments, name) do
    {args, kwargs} =
      Enum.reduce(@tera_arguments[name], {[], kwargs}, fn key, {args, kwargs} ->
        case List.keytake(kwargs, key, 0) do
          {{^key, value}, kwargs} -> {args ++ [value], kwargs}
          nil -> {args, kwargs}
        end
      end)

    case {name, args} do
      {"default", [_fallback]} -> {"default", args, [{"undefined", {:literal, true}} | kwargs]}
      {"strftime", []} -> {"strftime", [{:literal, "%Y-%m-%d"}], kwargs}
      _other -> {name, args, kwargs}
    end
  end

  defp filter(:django, "default_if_none", [fallback], kwargs),
    do: {"default", [fallback], [{"undefined", {:literal, true}} | kwargs]}

  defp filter(_dialect, name, args, kwargs), do: {name, args, kwargs}

  # Filters whose names differ from Braces.Filters'.
  defp filter_name(:twig, "raw"), do: "safe"
  defp filter_name(:twig, "url_encode"), do: "urlencode"
  defp filter_name(:tera, "date"), do: "strftime"
  defp filter_name(:tera, "truncate"), do: "truncate_after"
  defp filter_name(_dialect, name), do: name

  @loop_fields %{
    "index" => :index,
    "index0" => :index0,
    "revindex" => :revindex,
    "revindex0" => :revindex0,
    "length" => :length,
    "first" => :first,
    "last" => :last
  }
  @forloop_fields %{
    "counter" => :index,
    "counter0" => :index0,
    "revcounter" => :revindex,
    "revcounter0" => :revindex0,
    "first" => :first,
    "last" => :last
  }

  # forloop.parentloop in Django, loop.parent.loop in Twig.
  defp loop_variable(parts, offset, state) do
    with {:error, _error} <- loop_variable(parts, 0, offset, state),
         do: unsupported_loop(Enum.join(parts, "."), offset, state)
  end

  defp loop_variable(["parentloop" | rest], up, offset, %{dialect: :django} = state),
    do: loop_variable(rest, up + 1, offset, state)

  defp loop_variable(["parent", "loop" | rest], up, offset, %{dialect: :twig} = state),
    do: loop_variable(rest, up + 1, offset, state)

  defp loop_variable([field], up, offset, state) when up < state.loops do
    fields =
      case state.dialect do
        :django -> @forloop_fields
        :tera -> Map.drop(@loop_fields, ~w(length revindex revindex0))
        _dialect -> @loop_fields
      end

    case Map.fetch(fields, field) do
      {:ok, field} -> {:ok, {:loop, field, up}}
      :error -> unsupported_loop(field, offset, state)
    end
  end

  defp loop_variable(rest, _up, offset, state),
    do: unsupported_loop(Enum.join(rest, "."), offset, state)

  defp unsupported_loop(field, offset, state) do
    {:error,
     Dialect.error("#{loop_name(state.dialect)}.#{field} isn't supported", state.source, offset)}
  end

  defp loop_name(:django), do: "forloop"
  defp loop_name(_dialect), do: "loop"

  defp convert_all(trees, offset, state) do
    Enum.reduce_while(trees, {:ok, []}, fn tree, {:ok, acc} ->
      case tree(tree, offset, state) do
        {:ok, converted} -> {:cont, {:ok, acc ++ [converted]}}
        error -> {:halt, error}
      end
    end)
  end

  defp convert_hash(pairs, offset, state) do
    Enum.reduce_while(pairs, {:ok, []}, fn {key, tree}, {:ok, acc} ->
      case tree(tree, offset, state) do
        {:ok, converted} -> {:cont, {:ok, acc ++ [{key, converted}]}}
        error -> {:halt, error}
      end
    end)
  end

  ## Parsing expressions

  defp parse(source, offset, state) do
    with {:ok, tokens} <- lex(source, []),
         {:ok, tree, []} <- parse_or(tokens, state.dialect) do
      {:ok, tree}
    else
      {:ok, _tree, [token | _rest]} ->
        parse_error("unexpected #{show(token)} in", source, offset, state)

      {:error, message} ->
        parse_error(message <> " in", source, offset, state)
    end
  end

  defp parse_error(message, source, offset, state),
    do: {:error, Dialect.error("#{message} \"#{source}\"", state.source, offset)}

  defp show({:name, name}), do: name
  defp show({:op, op}), do: op
  defp show({:literal, value}), do: inspect(value)
  defp show({:interpolated, value}), do: inspect(value)

  @symbols ~w(?? === !== == != <= >= // < > | : . , \( \) [ ] { } + - * / % ~ =)

  defp lex("", acc), do: {:ok, Enum.reverse(acc)}

  defp lex(<<char, rest::binary>>, acc) when char in ~c" \t\r\n", do: lex(rest, acc)

  defp lex(<<quote, rest::binary>>, acc) when quote in [?', ?"] do
    case string(rest, quote, "") do
      {:ok, value, rest} when quote == ?" -> lex(rest, [string_token(value) | acc])
      {:ok, value, rest} -> lex(rest, [{:literal, value} | acc])
      :error -> {:error, "a string with no end"}
    end
  end

  defp lex(source, acc) do
    cond do
      match = Regex.run(~r/\A\d+(\.\d+)?/, source) ->
        [text | _] = match

        value =
          if String.contains?(text, "."), do: String.to_float(text), else: String.to_integer(text)

        lex(binary_part(source, byte_size(text), byte_size(source) - byte_size(text)), [
          {:literal, value} | acc
        ])

      match = Regex.run(~r/\A[A-Za-z_$][\w$]*/, source) ->
        [name] = match
        rest = binary_part(source, byte_size(name), byte_size(source) - byte_size(name))
        lex(rest, [word(name) | acc])

      symbol = Enum.find(@symbols, &String.starts_with?(source, &1)) ->
        lex(binary_part(source, byte_size(symbol), byte_size(source) - byte_size(symbol)), [
          {:op, symbol} | acc
        ])

      true ->
        {:error, "unexpected #{String.first(source)}"}
    end
  end

  defp string_token(value) do
    if String.contains?(value, "\#{"), do: {:interpolated, value}, else: {:literal, value}
  end

  defp word(name) when name in ["true", "True"], do: {:literal, true}
  defp word(name) when name in ["false", "False"], do: {:literal, false}
  defp word(name) when name in ["none", "None", "null"], do: {:literal, nil}
  defp word(name) when name in ["and", "or", "not", "in", "is", "if", "else"], do: {:op, name}
  defp word(name), do: {:name, name}

  defp string(<<"\\", char, rest::binary>>, quote, acc), do: string(rest, quote, acc <> <<char>>)
  defp string(<<quote, rest::binary>>, quote, acc), do: {:ok, acc, rest}
  defp string(<<char, rest::binary>>, quote, acc), do: string(rest, quote, acc <> <<char>>)
  defp string("", _quote, _acc), do: :error

  defp parse_or(tokens, dialect) do
    with {:ok, left, rest} <- parse_and(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["or"], &parse_and/2)
  end

  defp parse_and(tokens, dialect) do
    with {:ok, left, rest} <- parse_not(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["and"], &parse_not/2)
  end

  defp parse_not([{:op, "not"} | rest], dialect) do
    with {:ok, value, rest} <- parse_not(rest, dialect), do: {:ok, {:not, value}, rest}
  end

  defp parse_not(tokens, dialect), do: parse_compare(tokens, dialect)

  @comparisons ~w(== != < > <= >=)

  defp parse_compare(tokens, dialect) do
    with {:ok, left, rest} <- parse_sum(tokens, dialect) do
      case rest do
        [{:op, op} | rest] when op in @comparisons ->
          with {:ok, right, rest} <- parse_sum(rest, dialect),
               do: {:ok, {:binary, op, left, right}, rest}

        [{:op, "in"} | rest] ->
          with {:ok, right, rest} <- parse_sum(rest, dialect),
               do: {:ok, {:binary, "in", left, right}, rest}

        [{:op, "not"}, {:op, "in"} | rest] ->
          with {:ok, right, rest} <- parse_sum(rest, dialect),
               do: {:ok, {:binary, "not in", left, right}, rest}

        [{:op, "is"} | rest] ->
          parse_test(left, rest, dialect)

        # Nunjucks' === and !==, as Jinja's sameas test.
        [{:op, op} | rest] when op in ["===", "!=="] and dialect == :nunjucks ->
          with {:ok, right, rest} <- parse_sum(rest, dialect),
               do: {:ok, {:test, op == "!==", left, "sameas", [right]}, rest}

        rest ->
          {:ok, left, rest}
      end
    end
  end

  defp parse_test(value, tokens, dialect) do
    {negate, tokens} =
      case tokens do
        [{:op, "not"} | rest] -> {true, rest}
        tokens -> {false, tokens}
      end

    tokens =
      case {dialect, tokens} do
        {:twig, [{:name, "divisible"}, {:name, "by"} | rest]} -> [{:name, "divisibleby"} | rest]
        {:twig, [{:name, "same"}, {:name, "as"} | rest]} -> [{:name, "sameas"} | rest]
        {_dialect, tokens} -> tokens
      end

    case tokens do
      [{:name, test}, {:op, "("} | rest] ->
        with {:ok, args, [], rest} <- arguments(rest, dialect),
             do: {:ok, {:test, negate, value, test, args}, rest}

      [{:name, test} | rest] ->
        case rest do
          [{:literal, _arg} = arg | rest] -> {:ok, {:test, negate, value, test, [arg]}, rest}
          rest -> {:ok, {:test, negate, value, test, []}, rest}
        end

      [{:literal, nil} | rest] ->
        {:ok, {:test, negate, value, "none", []}, rest}

      # `x is false` and `x is true`.
      [{:literal, boolean} = literal | rest] when is_boolean(boolean) ->
        {:ok, {:test, negate, value, "sameas", [literal]}, rest}

      _other ->
        {:error, "a test's name is missing"}
    end
  end

  defp parse_sum(tokens, dialect) do
    with {:ok, left, rest} <- parse_concat(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["+", "-"], &parse_concat/2)
  end

  defp parse_concat(tokens, dialect) do
    with {:ok, left, rest} <- parse_product(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["~"], &parse_product/2)
  end

  defp parse_product(tokens, dialect) do
    with {:ok, left, rest} <- parse_unary(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["*", "/", "%"], &parse_unary/2)
  end

  defp binary_loop(left, [{:op, op} | rest] = tokens, dialect, operators, next) do
    if op in operators do
      with {:ok, right, rest} <- next.(rest, dialect),
           do: binary_loop({:binary, op, left, right}, rest, dialect, operators, next)
    else
      {:ok, left, tokens}
    end
  end

  defp binary_loop(left, tokens, _dialect, _operators, _next), do: {:ok, left, tokens}

  defp parse_unary([{:op, "-"} | rest], dialect) do
    with {:ok, value, rest} <- parse_unary(rest, dialect), do: {:ok, {:negate, value}, rest}
  end

  defp parse_unary(tokens, dialect) do
    with {:ok, value, rest} <- primary(tokens, dialect),
         {:ok, value, rest} <- postfix(value, rest, dialect) do
      case {dialect, rest} do
        {:twig, [{:op, "??"} | rest]} ->
          with {:ok, fallback, rest} <- parse_unary(rest, dialect),
               do: {:ok, {:coalesce, value, fallback}, rest}

        _other ->
          {:ok, value, rest}
      end
    end
  end

  defp primary([{:literal, value} | rest], _dialect), do: {:ok, {:literal, value}, rest}

  defp primary([{:interpolated, value} | rest], :twig), do: {:ok, {:interpolated, value}, rest}
  defp primary([{:interpolated, value} | rest], _dialect), do: {:ok, {:literal, value}, rest}
  defp primary([{:name, name} | rest], _dialect), do: {:ok, {:var, [name]}, rest}

  defp primary([{:op, "["}, {:op, "]"} | rest], _dialect), do: {:ok, {:literal, []}, rest}
  defp primary([{:op, "{"}, {:op, "}"} | rest], _dialect), do: {:ok, {:literal, %{}}, rest}

  defp primary([{:op, "("} | rest], dialect) do
    case parse_or(rest, dialect) do
      {:ok, value, [{:op, ")"} | rest]} -> {:ok, value, rest}
      {:ok, _value, _rest} -> {:error, "a ( has no )"}
      error -> error
    end
  end

  defp primary([token | _rest], _dialect), do: {:error, "unexpected #{show(token)}"}
  defp primary([], _dialect), do: {:error, "an expression is missing"}

  # .name, .0, [key], (arguments) and |filter.
  defp postfix({:var, parts}, [{:op, "."}, {:name, name} | rest], dialect),
    do: postfix({:var, parts ++ [name]}, rest, dialect)

  defp postfix({:var, parts}, [{:op, "."}, {:literal, index} | rest], dialect)
       when is_integer(index),
       do: postfix({:var, parts ++ [Integer.to_string(index)]}, rest, dialect)

  defp postfix({:var, parts}, [{:op, "["}, {:literal, key}, {:op, "]"} | rest], dialect)
       when is_binary(key) or is_integer(key),
       do: postfix({:var, parts ++ [to_string(key)]}, rest, dialect)

  defp postfix({:var, [name]}, [{:op, "("} | rest], dialect) do
    with {:ok, args, kwargs, rest} <- arguments(rest, dialect),
         do: postfix({:call, name, args, kwargs}, rest, dialect)
  end

  defp postfix(value, [{:op, "|"}, {:name, name} | rest], dialect) do
    name = filter_name(dialect, name)

    case rest do
      [{:op, "("} | rest] ->
        with {:ok, args, kwargs, rest} <- arguments(rest, dialect),
             do: postfix({:filter, name, value, args, kwargs}, rest, dialect)

      [{:op, ":"} | rest] ->
        with {:ok, arg, rest} <- primary(rest, dialect),
             {:ok, arg, rest} <- postfix_path(arg, rest, dialect),
             do: postfix({:filter, name, value, [arg], []}, rest, dialect)

      rest ->
        postfix({:filter, name, value, [], []}, rest, dialect)
    end
  end

  defp postfix(value, rest, _dialect), do: {:ok, value, rest}

  # A Django filter's argument: a literal or a path, without filters of its own.
  defp postfix_path({:var, _parts} = var, [{:op, "."} | _rest] = tokens, dialect) do
    case postfix(var, tokens, dialect) do
      {:ok, {:var, _parts} = var, rest} -> {:ok, var, rest}
      other -> other
    end
  end

  defp postfix_path(value, rest, _dialect), do: {:ok, value, rest}

  defp arguments([{:op, ")"} | rest], _dialect), do: {:ok, [], [], rest}
  defp arguments(tokens, dialect), do: arguments(tokens, dialect, [], [])

  defp arguments([{:name, key}, {:op, "="} | rest], dialect, args, kwargs) do
    with {:ok, value, rest} <- parse_or(rest, dialect),
         do: argument_end(rest, dialect, args, kwargs ++ [{key, value}])
  end

  defp arguments(tokens, dialect, args, kwargs) do
    with {:ok, value, rest} <- parse_or(tokens, dialect),
         do: argument_end(rest, dialect, args ++ [value], kwargs)
  end

  defp argument_end([{:op, ","} | rest], dialect, args, kwargs),
    do: arguments(rest, dialect, args, kwargs)

  defp argument_end([{:op, ")"} | rest], _dialect, args, kwargs), do: {:ok, args, kwargs, rest}
  defp argument_end(_tokens, _dialect, _args, _kwargs), do: {:error, "a ( has no )"}
end
