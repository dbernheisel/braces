defmodule Braces.Jinja do
  @moduledoc """
  Templates for modern Jinja, the Python package named `Jinja2`.
  Braces tests against Jinja 3.1.6.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Jinja.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Jinja.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Jinja` with `only: :sigils` to compile templates with your code using `~JINJA`.

  ## Expressions and conditional tags

  Use `{{ ... }}` for expressions and `{% ... %}` for statements. Access a
  nested key with a dot. Write `is defined` to test whether a value exists.

      iex> source = "{% if user.name is defined %}Hi {{ user.name }}{% else %}Welcome{% endif %}"
      iex> Braces.Jinja.render_to_string(source, %{"user" => %{"name" => "Ada"}})
      {:ok, "Hi Ada"}

  ## Filters and loops

  Chain filters with `|`. Use `loop.index` to number the items from one.

      iex> Braces.Jinja.render_to_string("{{ name|default('friend')|title }}", %{})
      {:ok, "Friend"}

      iex> source = "{% for user in users %}{{ loop.index }}. {{ user.name|title }} {% endfor %}"
      iex> Braces.Jinja.render_to_string(source, %{"users" => [%{"name" => "ada"}]})
      {:ok, "1. Ada "}

  ## Macros

  Define a macro when a fragment needs its own parameters. Call it from a loop to reuse its markup.

      iex> source = "{% macro card(name) %}<b>{{ name|title }}</b>{% endmacro %}{% for name in names %}{{ card(name) }}{% endfor %}"
      iex> Braces.Jinja.render_to_string(source, %{"names" => ["ada", "bo"]})
      {:ok, "<b>Ada</b><b>Bo</b>"}

  ## Building a page with a layout

  Extend a base template and override a named block. Inside the override,
  `super()` renders that block's original content.

      iex> page = ~s/{% extends "base" %}{% block body %}{{ super() }} {{ name|title }}{% endblock %}/
      iex> Braces.Jinja.render_to_string(page, %{"name" => "ada"},
      ...>   templates: %{"base" => "<main>{% block body %}Hi{% endblock %}</main>"}
      ...> )
      {:ok, "<main>Hi Ada</main>"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capitalize`](`Braces.Helpers.capitalize/2`), [`center`](`Braces.Jinja.Helpers.center/2`),
    [`format`](`Braces.Jinja.Helpers.format/2`), [`indent`](`Braces.Jinja.Helpers.indent/2`),
    [`lower`](`Braces.Helpers.lower/2`), [`replace`](`Braces.Helpers.replace/3`),
    [`pprint`](`Braces.Jinja.Helpers.pprint/2`),
    [`string`](`Braces.Jinja.Helpers.string/2`), [`striptags`](`Braces.Helpers.striptags/2`),
    [`title`](`Braces.Helpers.title/2`), [`trim`](`Braces.Helpers.trim/2`),
    [`truncate`](`Braces.Helpers.truncate/2`), [`upper`](`Braces.Helpers.upper/2`),
    [`urlencode`](`Braces.Helpers.urlencode/2`), [`urlize`](`Braces.Jinja.Helpers.urlize/2`),
    [`wordcount`](`Braces.Jinja.Helpers.wordcount/2`), [`wordwrap`](`Braces.Jinja.Helpers.wordwrap/2`).
  - **Collections** — [`batch`](`Braces.Jinja.Helpers.batch/3`),
    [`dictsort`](`Braces.Jinja.Helpers.dictsort/2`), [`first`](`Braces.Helpers.first/2`),
    [`groupby`](`Braces.Jinja.Helpers.groupby/3`), [`items`](`Braces.Jinja.Helpers.items/2`),
    [`join`](`Braces.Helpers.join/2`), [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
    [`list`](`Braces.Jinja.Helpers.list/2`), [`map`](`Braces.Jinja.Helpers.map/2`),
    [`random`](`Braces.Jinja.Helpers.random/2`),
    [`reject`](`Braces.Jinja.Helpers.reject/2`), [`rejectattr`](`Braces.Jinja.Helpers.rejectattr/3`),
    [`reverse`](`Braces.Helpers.reverse/2`), [`select`](`Braces.Jinja.Helpers.select/2`),
    [`selectattr`](`Braces.Jinja.Helpers.selectattr/3`), [`slice`](`Braces.Jinja.Helpers.slice/3`),
    [`sort`](`Braces.Jinja.Helpers.sort/2`), [`unique`](`Braces.Jinja.Helpers.unique/2`).
  - **Numbers and sizes** — [`abs`](`Braces.Helpers.abs/2`),
    [`filesizeformat`](`Braces.Jinja.Helpers.filesizeformat/2`), [`float`](`Braces.Jinja.Helpers.float/2`),
    [`int`](`Braces.Jinja.Helpers.int/2`), [`max`](`Braces.Jinja.Helpers.max/2`),
    [`min`](`Braces.Jinja.Helpers.min/2`), [`round`](`Braces.Helpers.round/2`),
    [`sum`](`Braces.Jinja.Helpers.sum/2`).
  - **Defaults and escaping** — [`d`](`Braces.Helpers.default/3`), [`default`](`Braces.Helpers.default/3`),
    [`e`](`Braces.Helpers.e/2`), [`escape`](`Braces.Helpers.escape/2`),
    [`forceescape`](`Braces.Helpers.force_escape/2`), [`safe`](`Braces.Helpers.safe/2`),
    [`xmlattr`](`Braces.Jinja.Helpers.xmlattr/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.Jinja.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Jinja, only: :sigils

      template = ~JINJA"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Compute keys and slice values

  A bracket can contain a computed key. Use Python-style slices and comparisons in expressions.

      iex> source = "{{ user[field] }}: {{ xs[1:3]|join(',') }}{% if 1 < score < 5 %} ok{% endif %}"
      iex> Braces.Jinja.render_to_string(source, %{"user" => %{"name" => "Ada"}, "field" => "name", "xs" => [0, 1, 2, 3], "score" => 3})
      {:ok, "Ada: 1,2 ok"}

  ### Filter a loop and render its empty branch

  A loop filter selects items before the loop counts them. Its `else` branch handles an empty result.

      iex> source = "{% for p in people if p.active %}{{ loop.index }}. {{ p.name }}{% else %}Nobody{% endfor %}"
      iex> Braces.Jinja.render_to_string(source, %{"people" => [%{"name" => "Ada", "active" => false}]})
      {:ok, "Nobody"}

  ### Render a recursive tree

  Declare a recursive loop and call `loop` with a node's children.

      iex> source = "{% for node in tree recursive %}{{ loop.depth }}:{{ node.name }};{% if node.children %}{{ loop(node.children) }}{% endif %}{% endfor %}"
      iex> Braces.Jinja.render_to_string(source, %{"tree" => [%{"name" => "a", "children" => [%{"name" => "b"}]}]})
      {:ok, "1:a;2:b;"}

  ### Pass content into a macro

  A call block supplies content the macro can insert with `caller()`.

      iex> source = "{% macro panel() %}<aside>{{ caller() }}</aside>{% endmacro %}{% call panel() %}Hi {{ name }}{% endcall %}"
      iex> Braces.Jinja.render_to_string(source, %{"name" => "Ada & Co"})
      {:ok, "<aside>Hi Ada &amp; Co</aside>"}

  ## Importing macros from another template

  Load a macro namespace with `import`, or choose names with `from … import`.
  Use `with context` to let the imported macros read variables from the caller.

      iex> source = ~s/{% import "labels" as labels %}{{ labels.badge("Tea") }}/
      iex> templates = %{"labels" => "{% macro badge(name) %}[{{ name }}]{% endmacro %}"}
      iex> Braces.Jinja.render_to_string(source, %{}, templates: templates)
      {:ok, "[Tea]"}

  ## Compatibility notes

  Jinja uses Python truthiness. HTML output is escaped by default. Set
  `escape: false` for plain text. Imports take literal template names supplied
  in `templates:`. Optional includes support literal names and lists of literal names.

      iex> source = ~s(Body{% include ["custom.html", "footer.html"] ignore missing %})
      iex> Braces.Jinja.render_to_string(source, %{}, templates: %{"footer.html" => " Footer"})
      {:ok, "Body Footer"}
      iex> Braces.Jinja.render_to_string(source, %{})
      {:ok, "Body"}

  A value marked with `safe` retains its HTML safety through assignment.
  `forceescape` escapes even a value already marked safe.
  An `autoescape` block can take a runtime expression, and the surrounding
  escaping mode resumes when the block ends.
  A top-level `if` can select a parent with `extends`. List `.pop()` and
  `.pop(index)` update aliases within the current render.

  An undefined value renders as empty text and can be given a fallback with
  `default`. Looking up a property on it or using it in arithmetic raises a
  render error.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Jinja engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, jinja: Braces.Jinja.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.jinja` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  alias Braces.Parser.{Combinators, Syntax}

  alias Braces.Dialect

  @end_tags %{
    "if" => "endif",
    "unless" => "endunless",
    "for" => "endfor",
    "set" => "endset",
    "block" => "endblock",
    "embed" => "endembed",
    "macro" => "endmacro",
    "call" => "endcall",
    "with" => "endwith",
    "filter" => "endfilter",
    "apply" => "endapply",
    "autoescape" => "endautoescape"
  }

  # The dialects with macros called by name, and with {% call %}.
  @macro_dialects [:jinja, :hubl, :nunjucks, :twig]
  @macro_import_dialects [:jinja, :nunjucks, :twig]
  @call_dialects [:jinja, :hubl, :nunjucks]
  # Jinja's loop filters, for x in xs if x.ok.
  @loop_filter_dialects [:jinja, :hubl]
  # Jinja's loopcontrols extension, and Tera.
  @loop_control_dialects [:jinja, :tera]

  @tera_arguments %{
    "default" => ["value"],
    "truncate_after" => ["length", "end"],
    "replace" => ["from", "to"],
    "join" => ["sep"],
    "split" => ["pat"],
    "round" => ["precision"],
    "strftime" => ["format"]
  }

  # The tests of each dialect, and the names Braces.Jinja.Helpers' `is` gives them.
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
    "sameas" => "sameas",
    "boolean" => "boolean",
    "integer" => "integer",
    "float" => "float",
    "lower" => "lower",
    "upper" => "upper",
    "true" => "true",
    "false" => "false",
    "escaped" => "escaped",
    "filter" => "filter",
    "test" => "test"
  }
  # Jinja's filters whose arguments after the first `positional` Braces.IR takes by name.
  @keyword_arguments %{
    "sort" => %{positional: 0, named: ["reverse", "case_sensitive", "attribute"]},
    "unique" => %{positional: 0, named: ["case_sensitive", "attribute"]},
    "min" => %{positional: 0, named: ["case_sensitive", "attribute"]},
    "max" => %{positional: 0, named: ["case_sensitive", "attribute"]},
    "dictsort" => %{positional: 0, named: ["case_sensitive", "by", "reverse"]},
    "sum" => %{positional: 0, named: ["attribute", "start"]},
    "groupby" => %{positional: 1, named: ["default", "case_sensitive"]}
  }

  # Jinja's tests that compare, and their operators.
  @comparison_tests %{
    "eq" => "==",
    "equalto" => "==",
    "ne" => "!=",
    "lt" => "<",
    "lessthan" => "<",
    "le" => "<=",
    "gt" => ">",
    "greaterthan" => ">",
    "ge" => ">=",
    "in" => "in"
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
    opts = Keyword.validate!(opts, escape: dialect != :hubl)
    source = newlines(source, dialect)

    state = %{
      source: source,
      dialect: dialect,
      escape: opts[:escape],
      dynamic_autoescape: false,
      params: [],
      loops: 0,
      loop_stack: [],
      sets: [],
      macros: MapSet.new(),
      imported_names: MapSet.new(),
      imported_namespaces: MapSet.new(),
      macro_aliases: ["_self"],
      in_macro: false,
      loop_filter: false,
      recursive: nil,
      conditional: false,
      django_imports: [],
      django_cycles: [],
      django_source_id: if(dialect == :django, do: :erlang.md5(source))
    }

    with {:ok, tokens} <- tokenize(source, dialect),
         state = %{state | sets: sets(tokens, dialect)},
         {:ok, state} <- django_tags(tokens, state),
         state = macros(tokens, state),
         {:ok, body, []} <- statements(tokens, state, nil) do
      body = if dialect == :jinja, do: conditional_layouts(body), else: body
      mutable_lists = dialect == :jinja and Braces.Jinja.MutableList.used?(body)

      {:ok,
       %Braces.IR{
         body: body,
         truth: truth(dialect),
         language: dialect,
         mutable_lists: mutable_lists
       }}
    else
      {:ok, _body, [{:tag, name, _args, offset} | _rest]} ->
        {:error, Dialect.error("{% #{name} %} has no block to belong to", source, offset)}

      {:error, %Braces.ParseError{} = error} ->
        {:error, error}

      {:error, description} ->
        {:error, Braces.ParseError.exception(description: description, loc: nil)}
    end
  end

  ## Tokens: text, {{ output }} and {% tags %}, with comments dropped and `-` applied.

  defp tokenize(source, dialect), do: tokenize(source, dialect, 0, [])

  @doc false
  def format_spans(source, dialect), do: format_spans(source, dialect, 0, [])

  defp format_spans(source, dialect, position, acc) do
    case next_tag(source, position) do
      :nomatch ->
        Enum.reverse(acc)

      {start, 2} ->
        opener = binary_part(source, start, 2)

        case tag(source, dialect, opener, start) do
          {:ok, token, next} ->
            acc =
              case token do
                {:out, _, _, _, _} -> [{start, next - start} | acc]
                {:tag, _, _, _, _, _} -> [{start, next - start} | acc]
                _opaque -> acc
              end

            format_spans(source, dialect, next, acc)

          {:error, _} ->
            []
        end
    end
  end

  defp next_tag(source, position),
    do: Syntax.next(source, position, :jinja_open)

  defp tokenize(source, dialect, position, acc) do
    case next_tag(source, position) do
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
    case Syntax.next(source, start + 2, :jinja_comment_close) do
      {stop, 2} ->
        inner = binary_part(source, start + 2, stop - start - 2)
        {:ok, {:skip, String.starts_with?(inner, "-"), String.ends_with?(inner, "-")}, stop + 2}

      :nomatch ->
        {:error, Dialect.error("{# has no #}", source, start)}
    end
  end

  defp tag(source, dialect, opener, start) do
    close = if opener == "{{", do: "}}", else: "%}"

    with {:ok, stop} <- closing(source, start + 2, close) do
      inner = binary_part(source, start + 2, stop - start - 2)
      inner = plus_markers(inner, opener, dialect)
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

  # Jinja's `{%+` and `+%}` keep the whitespace lstrip_blocks and trim_blocks would strip,
  # which Braces never strips.
  defp plus_markers(inner, "{%", dialect) when dialect in [:jinja, :hubl] do
    inner = String.replace_prefix(inner, "+", "")
    if String.ends_with?(inner, "+"), do: String.slice(inner, 0..-2//1), else: inner
  end

  defp plus_markers(inner, _opener, _dialect), do: inner

  # {% raw %}, {% verbatim %} and {% comment %} hold text that isn't read. A `-` inside them,
  # `{% raw -%}` and `{%- endraw %}`, strips the text's own ends.
  defp block_text(source, _dialect, name, _args, start, left, right, next)
       when name in ["raw", "verbatim", "comment"] do
    case Syntax.block(source, next, :jinja_raw_end, "end" <> name) do
      {stop, finish, inner_left, after?, _name} ->
        text = binary_part(source, next, stop - next)
        text = if right == true, do: String.trim_leading(text), else: text
        text = if inner_left, do: String.trim_trailing(text), else: text

        token =
          if name == "comment", do: {:skip, left, after?}, else: {:raw, text, left, after?}

        {:ok, token, finish}

      :nomatch ->
        {:error, Dialect.error("{% #{name} %} has no {% end#{name} %}", source, start)}
    end
  end

  defp block_text(_source, dialect, "elseif", args, start, left, right, next)
       when dialect in [:twig, :nunjucks],
       do: {:ok, {:tag, "elif", args, start, left, right}, next}

  defp block_text(_source, _dialect, name, args, start, left, right, next),
    do: {:ok, {:tag, name, args, start, left, right}, next}

  defp closing(source, position, close) do
    parser = if close == "}}", do: :jinja_output_close, else: :jinja_statement_close

    case Syntax.next(source, position, parser) do
      {start, 2} -> {:ok, start}
      :nomatch -> :error
    end
  end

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
    case Combinators.jinja_header(inner) do
      {:ok, [name], args, _, _, _} -> {name, args}
      {:error, _, _, _, _, _} -> {inner, ""}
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
        with {:ok, block, rest} <- for_block(args, offset, rest, state) do
          block =
            if is_list(block),
              do: Enum.map(block, &at(&1, offset, state)),
              else: [at(block, offset, state)]

          statements(rest, state, closers, Enum.reverse(block, acc))
        end

      name in ["set", "set_global"] and state.dialect != :django ->
        with {:ok, statement, rest} <- set(name, args, offset, rest, state),
             do: statements(rest, state, closers, [at(statement, offset, state) | acc])

      name == "extends" and closers == nil ->
        with {:ok, layout} <- expression(args, offset, state),
             {:ok, body, []} <- statements(rest, state, nil) do
          extends = {:extends, layout, body, :ignore}
          {:ok, Enum.reverse(acc, [at(extends, offset, state)]), []}
        end

      name == "extends" and state.dialect == :jinja and state.loop_stack == [] and
          elem(closers, 0) == "if" ->
        with {:ok, layout} <- expression(args, offset, state) do
          extends = at({:extends, layout, [], :ignore}, offset, state)
          statements(rest, state, closers, [extends | acc])
        end

      name == "extends" ->
        {:error, Dialect.error("{% extends %} is inside a block", state.source, offset)}

      name == "block" ->
        with {:ok, block, rest} <- block(args, offset, rest, state),
             do: statements(rest, state, closers, [at(block, offset, state) | acc])

      name == "embed" and state.dialect == :twig ->
        with {:ok, instruction} <- include(args, offset, state),
             {:ok, body, [{:tag, "endembed", _, _} | rest]} <-
               statements(
                 rest,
                 embed_scope(instruction, offset, state),
                 {"embed", offset, ["endembed"]}
               ) do
          statements(rest, state, closers, [
            at({:twig_embed, instruction, body}, offset, state) | acc
          ])
        end

      name == "include" ->
        with {:ok, include} <- include(args, offset, state),
             do: statements(rest, state, closers, [at(include, offset, state) | acc])

      name == "module" and state.dialect == :hubl ->
        with {:ok, module} <- hubl_module(args, offset, state),
             do: statements(rest, state, closers, [at(module, offset, state) | acc])

      name == "macro" and state.dialect in @macro_dialects ->
        with {:ok, macro, rest} <- macro(args, offset, rest, state),
             do: statements(rest, state, closers, [at(macro, offset, state) | acc])

      name == "call" and state.dialect in @call_dialects ->
        with {:ok, call, rest} <- call_block(args, offset, rest, state),
             do: statements(rest, state, closers, [at(call, offset, state) | acc])

      # Twig's {% import _self as forms %}: the template's own macros, as forms.name().
      name == "import" and state.dialect == :twig and args =~ ~r/\A_self\s+as\s+\w+\z/ ->
        statements(rest, state, closers, acc)

      name in ["import", "from"] and state.dialect in @macro_import_dialects ->
        case macro_import(name, args) do
          {:ok, path, bindings, context?} ->
            node = at({:macro_import, {:literal, path}, bindings, context?}, offset, state)
            statements(rest, state, closers, [node | acc])

          :error ->
            {:error,
             Dialect.error(
               "Invalid macro import (expected a literal template name)",
               state.source,
               offset
             )}
        end

      name == "with" and state.dialect in [:jinja, :hubl, :django, :twig] ->
        with {:ok, block, rest} <- with_block(args, offset, rest, state),
             do: statements(rest, state, closers, [at(block, offset, state) | acc])

      (name == "filter" and state.dialect in [:jinja, :hubl, :nunjucks]) or
          (name == "apply" and state.dialect == :twig) ->
        with {:ok, block, rest} <- filter_block(name, args, offset, rest, state),
             do: statements(rest, state, closers, Enum.reverse(block, acc))

      name == "autoescape" and state.dialect in [:jinja, :hubl, :twig, :django] ->
        with {:ok, body, rest} <- autoescape_block(args, offset, rest, state),
             do: statements(rest, state, closers, Enum.reverse(body, acc))

      name == "load" and state.dialect == :django ->
        statements(rest, state, closers, acc)

      name == "cycle" and state.dialect == :django ->
        with {:ok, cycle} <- cycle(args, offset, state),
             do: statements(rest, state, closers, [at(cycle, offset, state) | acc])

      name in ["break", "continue"] and state.dialect in @loop_control_dialects ->
        if state.loops > 0,
          do: statements(rest, state, closers, [at(String.to_atom(name), offset, state) | acc]),
          else:
            {:error,
             Dialect.error("{% #{name} %} is only allowed in a loop", state.source, offset)}

      name in [
        "elif",
        "else",
        "empty",
        "endif",
        "endunless",
        "endfor",
        "endblock",
        "endembed",
        "endmacro",
        "endcall",
        "endwith",
        "endfilter",
        "endapply",
        "endautoescape"
      ] ->
        {:error, Dialect.error("{% #{name} %} has no block to belong to", state.source, offset)}

      state.dialect == :django ->
        case django_custom_tag(name, args, offset, state) do
          {:ok, instruction} ->
            statements(rest, state, closers, [at(instruction, offset, state) | acc])

          {:error, %Braces.ParseError{} = error} ->
            {:error, error}

          {:error, message} ->
            {:error, Dialect.error(message, state.source, offset)}
        end

      true ->
        {:error, Dialect.error("The tag {% #{name} %} isn't supported", state.source, offset)}
    end
  end

  defp django_tags(tokens, %{dialect: :django} = state) do
    Enum.reduce_while(tokens, {:ok, state}, fn
      {:tag, "load", args, offset}, {:ok, state} ->
        {filters, tags} = django_imports(state, offset)

        case Braces.Django.Library.imports(String.split(args), filters, tags) do
          {:ok, imports} ->
            {:cont, {:ok, %{state | django_imports: [{offset, imports} | state.django_imports]}}}

          {:error, message} ->
            {:halt, {:error, Dialect.error(message, state.source, offset)}}
        end

      {:tag, "cycle", args, offset}, {:ok, state} ->
        case django_arguments(args) do
          {:ok, words} ->
            case cycle_parts(words) do
              {[_first, _second | _] = values, name, silent} when is_binary(name) ->
                entry = {name, offset, values, silent}
                set = %{name: name, offset: offset, depth: 0, loop: nil, capture: false}

                {:cont,
                 {:ok,
                  %{
                    state
                    | django_cycles: [entry | state.django_cycles],
                      sets: [set | state.sets]
                  }}}

              _ ->
                {:cont, {:ok, state}}
            end

          {:error, _} ->
            {:cont, {:ok, state}}
        end

      _, acc ->
        {:cont, acc}
    end)
  end

  defp django_tags(_tokens, state), do: {:ok, state}

  defp django_imports(state, offset) do
    Enum.find_value(state.django_imports, {%{}, %{}}, fn {at, imports} ->
      if at < offset, do: imports
    end)
  end

  defp django_arguments(source) do
    pattern = ~r/\A(?:[^\s"']|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')+/
    django_arguments(String.trim(source), pattern, [])
  end

  defp django_arguments("", _pattern, acc), do: {:ok, Enum.reverse(acc)}

  defp django_arguments(source, pattern, acc) do
    case Regex.run(pattern, source) do
      [word] ->
        django_arguments(
          source |> String.replace_prefix(word, "") |> String.trim_leading(),
          pattern,
          [word | acc]
        )

      nil ->
        {:error, "Invalid quoted Django tag argument"}
    end
  end

  defp cycle_parts(words) do
    case Enum.reverse(words) do
      ["silent", name, "as" | values] -> {Enum.reverse(values), name, true}
      [name, "as" | values] -> {Enum.reverse(values), name, false}
      _ -> {words, nil, false}
    end
  end

  defp cycle(args, offset, state) do
    with {:ok, words} <- django_arguments(args),
         {:ok, {values, name, silent, defined_at}} <- cycle_definition(words, offset, state),
         {:ok, values} <- django_expressions(values, defined_at, state) do
      key = {:django, state.django_source_id, defined_at}
      {:ok, {:django_cycle, key, values, name, silent, state.escape}}
    else
      {:error, %Braces.ParseError{} = error} -> {:error, error}
      {:error, description} -> {:error, Dialect.error(description, state.source, offset)}
    end
  end

  defp cycle_definition([name], offset, state) do
    case Enum.find(state.django_cycles, fn {key, at, _, _} -> key == name and at < offset end) do
      {^name, at, values, silent} -> {:ok, {values, name, silent, at}}
      nil -> {:error, "Unknown Django cycle #{inspect(name)}"}
    end
  end

  defp cycle_definition(words, offset, _state) do
    case cycle_parts(words) do
      {[_first, _second | _] = values, name, silent} ->
        if is_nil(name) or Regex.match?(~r/\A[A-Za-z_]\w*\z/, name),
          do: {:ok, {values, name, silent, offset}},
          else: {:error, "Invalid Django cycle name"}

      _ ->
        {:error, "cycle expects two or more values"}
    end
  end

  defp django_expressions(words, offset, state) do
    Enum.reduce_while(words, {:ok, []}, fn word, {:ok, acc} ->
      case expression(word, offset, state) do
        {:ok, value} -> {:cont, {:ok, [value | acc]}}
        error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, values} -> {:ok, Enum.reverse(values)}
      error -> error
    end
  end

  defp django_custom_tag(name, args, offset, state) do
    {_, tags} = django_imports(state, offset)

    case Map.fetch(tags, name) do
      {:ok, target} ->
        with {:ok, words} <- django_arguments(args),
             {:ok, values} <- django_expressions(words, offset, state) do
          {:ok, {:output, {:django_library_call, name, target, values}, state.escape}}
        end

      :error ->
        {:error, "The tag {% #{name} %} isn't supported"}
    end
  end

  ## Scopes and filters

  # {% with a = 1, b = x %}…{% endwith %}: names set for the block, as Jinja's with; Django's
  # `{% with a=1 b=x %}` and `{% with x as a %}`; Twig's `{% with {a: 1} %}`.
  defp with_block(args, offset, tokens, state) do
    with {:ok, pairs} <- with_bindings(String.trim(args), offset, state) do
      names = Enum.map(pairs, &elem(&1, 0))
      inner = %{state | params: names ++ state.params, loop_stack: [offset | state.loop_stack]}

      with {:ok, body, [{:tag, "endwith", _args, _at} | rest]} <-
             statements(tokens, inner, {"with", offset, ["endwith"]}),
           do: {:ok, {:let, pairs, body}, rest}
    end
  end

  defp with_bindings("", _offset, %{dialect: dialect}) when dialect != :django, do: {:ok, []}

  defp with_bindings(args, offset, %{dialect: :twig} = state) do
    with {:ok, {:map, pairs}} <- expression(args, offset, state) do
      Enum.reduce_while(pairs, {:ok, []}, fn
        {{:literal, name}, value}, {:ok, acc} when is_binary(name) ->
          {:cont, {:ok, acc ++ [{name, value}]}}

        _pair, _acc ->
          {:halt,
           {:error, Dialect.error("{% with %} takes a map of names", state.source, offset)}}
      end)
    else
      {:ok, _value} -> {:error, Dialect.error("{% with %} takes a map", state.source, offset)}
      error -> error
    end
  end

  defp with_bindings(args, offset, %{dialect: :django} = state) do
    case Regex.run(~r/\A(.+?)\s+as\s+(\w+)\z/s, args) do
      [_all, value, name] ->
        with {:ok, value} <- expression(value, offset, state), do: {:ok, [{name, value}]}

      nil ->
        args
        |> split_top(" ")
        |> Enum.reject(&(&1 == ""))
        |> binding_pairs(offset, state)
    end
  end

  defp with_bindings(args, offset, state),
    do: args |> split_top(",") |> binding_pairs(offset, state)

  defp binding_pairs(parts, offset, state) do
    Enum.reduce_while(parts, {:ok, []}, fn part, {:ok, acc} ->
      with [name, value] <- String.split(part, "=", parts: 2),
           name = String.trim(name),
           true <- name =~ ~r/\A[A-Za-z_]\w*\z/,
           {:ok, value} <- expression(String.trim(value), offset, state) do
        {:cont, {:ok, acc ++ [{name, value}]}}
      else
        {:error, error} ->
          {:halt, {:error, error}}

        _other ->
          {:halt,
           {:error,
            Dialect.error("{% with #{part} %} isn't a name = value", state.source, offset)}}
      end
    end)
  end

  # {% filter upper|replace('a', 'b') %}…{% endfilter %}, Twig's {% apply %}: the block's text
  # through the filters.
  defp filter_block(tag, args, offset, tokens, state) do
    name = "__filter#{offset}"
    inner = %{state | params: [name | state.params]}
    closing = "end" <> tag

    with {:ok, filtered} <- expression(name <> "|" <> String.trim(args), offset, inner),
         {:ok, body, [{:tag, ^closing, _args, _at} | rest]} <-
           statements(tokens, state, {tag, offset, [closing]}) do
      {:ok, [{:capture, name, body}, at({:output, filtered, false}, offset, state)], rest}
    end
  end

  # {% autoescape true %}…{% endautoescape %}: values in the block escaped, or not. Django's
  # takes on and off, and Twig's an escaping strategy, "html", or false.
  defp autoescape_block(args, offset, tokens, state) do
    escape =
      case {state.dialect, String.trim(args)} do
        {:django, "on"} ->
          {:ok, true}

        {:django, "off"} ->
          {:ok, false}

        {:twig, value} when value in ["", "'html'", "\"html\""] ->
          {:ok, true}

        {:twig, "false"} ->
          {:ok, false}

        {dialect, "true"} when dialect in [:jinja, :hubl] ->
          {:ok, true}

        {dialect, "false"} when dialect in [:jinja, :hubl] ->
          {:ok, false}

        {:jinja, expression} ->
          with {:ok, value} <- expression(expression, offset, state),
               do: {:ok, {:dynamic, value}}

        _other ->
          {:error,
           Dialect.error("{% autoescape #{args} %} isn't supported", state.source, offset)}
      end

    with {:ok, escape} <- escape,
         {body_escape, runtime_escape} = autoescape_mode(escape, state),
         {:ok, body, [{:tag, "endautoescape", _args, _at} | rest]} <-
           statements(
             tokens,
             %{
               state
               | escape: body_escape,
                 dynamic_autoescape: runtime_escape != nil,
                 loop_stack: [offset | state.loop_stack]
             },
             {"autoescape", offset, ["endautoescape"]}
           ) do
      body =
        if runtime_escape,
          do: [at({:autoescape, runtime_escape, body}, offset, state)],
          else: scoped(body, state)

      {:ok, body, rest}
    end
  end

  defp autoescape_mode({:dynamic, expression}, _state), do: {:dynamic, expression}
  defp autoescape_mode(escape, %{dynamic_autoescape: true}), do: {escape, {:literal, escape}}
  defp autoescape_mode(escape, _state), do: {escape, nil}

  # Jinja's autoescape is a scope: the variables set in it are its own.
  defp scoped(body, %{dialect: dialect}) when dialect in [:jinja, :hubl] do
    if Enum.any?(body, &sets?/1), do: [{:let, [], body}], else: body
  end

  defp scoped(body, _state), do: body

  defp sets?({:at, _loc, statement}), do: sets?(statement)
  defp sets?({tag, _name, _value}) when tag in [:assign, :capture], do: true
  defp sets?(_statement), do: false

  ## Macros

  # The macros a template defines, which it calls by name, and the names Twig imports its own
  # macros as.
  defp macros(tokens, state) do
    Enum.reduce(tokens, state, fn
      {:tag, "macro", args, _offset}, state ->
        case Regex.run(~r/\A\s*(\w+)\s*\(/, args) do
          [_all, name] -> %{state | macros: MapSet.put(state.macros, name)}
          nil -> state
        end

      {:tag, "import", args, _offset}, %{dialect: :twig} = state ->
        case Regex.run(~r/\A_self\s+as\s+(\w+)\z/, String.trim(args)) do
          [_all, alias] -> %{state | macro_aliases: [alias | state.macro_aliases]}
          nil -> remember_macro_import("import", args, state)
        end

      {:tag, tag, args, _offset}, state
      when tag in ["import", "from"] and state.dialect in @macro_import_dialects ->
        remember_macro_import(tag, args, state)

      _token, state ->
        state
    end)
  end

  defp remember_macro_import(tag, args, state) do
    case macro_import(tag, args) do
      {:ok, _path, {:namespace, name}, _context?} ->
        %{state | imported_namespaces: MapSet.put(state.imported_namespaces, name)}

      {:ok, _path, {:names, names}, _context?} ->
        names = Enum.into(names, state.imported_names, &elem(&1, 1))
        %{state | imported_names: names}

      :error ->
        state
    end
  end

  defp macro_import(tag, args) do
    case Regex.run(~r/\A\s*(['"])(.*?)\1\s+(.+?)\s*\z/s, args) do
      [_, _quote, path, spec] ->
        {spec, context?} =
          cond do
            String.ends_with?(spec, " without context") ->
              {String.replace_suffix(spec, " without context", ""), false}

            String.ends_with?(spec, " with context") ->
              {String.replace_suffix(spec, " with context", ""), true}

            true ->
              {spec, false}
          end

        with {:ok, bindings} <- macro_import_bindings(tag, spec) do
          {:ok, path, bindings, context?}
        end

      nil ->
        :error
    end
  end

  defp macro_import_bindings("import", spec) do
    case Regex.run(~r/\Aas\s+([A-Za-z_]\w*)\z/, spec) do
      [_, name] -> {:ok, {:namespace, name}}
      nil -> :error
    end
  end

  defp macro_import_bindings("from", "import " <> spec) do
    spec
    |> String.split(",")
    |> Enum.reduce_while({:ok, []}, fn entry, {:ok, acc} ->
      case Regex.run(~r/\A\s*([A-Za-z]\w*)(?:\s+as\s+([A-Za-z_]\w*))?\s*\z/, entry) do
        [_, name, alias_name] -> {:cont, {:ok, [{name, alias_name} | acc]}}
        [_, name] -> {:cont, {:ok, [{name, name} | acc]}}
        nil -> {:halt, :error}
      end
    end)
    |> case do
      {:ok, names} -> {:ok, {:names, Enum.reverse(names)}}
      :error -> :error
    end
  end

  defp macro_import_bindings(_tag, _spec), do: :error

  # {% macro name(a, b=1) %}…{% endmacro %}
  defp macro(args, offset, tokens, state) do
    error = fn ->
      {:error, Dialect.error("{% macro #{args} %} isn't a macro", state.source, offset)}
    end

    with {:ok, {:call, name, positional, defaults}} <- parse(args, offset, state),
         names when is_list(names) <- param_names(positional),
         {:ok, defaults} <- convert_hash(defaults, offset, state) do
      params = Enum.map(names, &{&1, nil}) ++ defaults

      inner = %{
        state
        | params: Enum.map(params, &elem(&1, 0)) ++ state.params,
          loops: 0,
          loop_stack: [offset | state.loop_stack],
          in_macro: true
      }

      with {:ok, body, [{:tag, "endmacro", _args, _at} | rest]} <-
             statements(tokens, inner, {"macro", offset, ["endmacro"]}),
           do: {:ok, {:macro, name, params, body}, rest}
    else
      {:error, %Braces.ParseError{} = error} -> {:error, error}
      _other -> error.()
    end
  end

  defp param_names(trees) do
    Enum.reduce_while(trees, [], fn
      {:var, [name]}, acc -> {:cont, acc ++ [name]}
      _tree, _acc -> {:halt, :error}
    end)
  end

  # {% call m(x) %}…{% endcall %}, or {% call(item) m(x) %}, whose body is the macro's caller().
  defp call_block(args, offset, tokens, state) do
    {caller_params, call} =
      case Regex.run(~r/\A\s*\(([^)]*)\)\s*(.+)\z/s, args) do
        [_all, params, call] ->
          {params |> String.split(",", trim: true) |> Enum.map(&String.trim/1), call}

        nil ->
          {[], args}
      end

    with {:ok, {:macro_call, name, call_args, kwargs, nil}} <- expression(call, offset, state) do
      inner = %{
        state
        | params: caller_params ++ state.params,
          loop_stack: [offset | state.loop_stack]
      }

      with {:ok, body, [{:tag, "endcall", _args, _at} | rest]} <-
             statements(tokens, inner, {"call", offset, ["endcall"]}) do
        call = {:macro_call, name, call_args, kwargs, {caller_params, body}}
        {:ok, Dialect.out(call, false), rest}
      end
    else
      {:error, error} -> {:error, error}
      {:ok, _other} -> {:error, Dialect.error("{% call %} calls a macro", state.source, offset)}
    end
  end

  ## Layouts, blocks and includes

  # A conditional extends selects whether the rest of the source is displayed
  # directly or supplies blocks and assignments to the parent layout.
  defp conditional_layouts(body) do
    case Enum.split_while(body, &(not chooses_layout?(&1))) do
      {prefix, []} ->
        prefix

      {prefix, [{:at, loc, {:extends, layout, child, mode}} | rest]} ->
        prefix ++ [{:at, loc, {:extends, layout, child ++ rest, mode}}]

      {prefix, [{:at, loc, {:if, branches, inverse}} | rest]} ->
        prefix ++ [{:at, loc, conditional_branches(branches, inverse, rest)}]

      {prefix, [{:if, branches, inverse} | rest]} ->
        prefix ++ [conditional_branches(branches, inverse, rest)]
    end
  end

  defp conditional_branches(branches, inverse, rest) do
    branches =
      Enum.map(branches, fn {condition, branch} ->
        {condition, conditional_layouts(branch ++ rest)}
      end)

    {:if, branches, conditional_layouts(List.wrap(inverse) ++ rest)}
  end

  defp chooses_layout?({:at, _loc, {:extends, _, _, _}}), do: true

  defp chooses_layout?({:at, _loc, {:if, branches, inverse}}),
    do: chooses_layout?({:if, branches, inverse})

  defp chooses_layout?({:if, branches, inverse}) do
    Enum.any?(branches, fn {_condition, branch} -> Enum.any?(branch, &chooses_layout?/1) end) or
      Enum.any?(List.wrap(inverse), &chooses_layout?/1)
  end

  defp chooses_layout?(_statement), do: false

  defp block(args, offset, tokens, state) do
    words = String.split(args)

    case words do
      [name | flags]
      when length(words) <= 3 and
             flags in [
               [],
               ["scoped"],
               ["required"],
               ["scoped", "required"],
               ["required", "scoped"]
             ] ->
        if state.loops > 0 and "scoped" not in flags and state.dialect in [:jinja, :hubl] do
          {:error,
           Dialect.error(
             "{% block #{name} %} is in a loop, whose variables a block sees only when scoped",
             state.source,
             offset
           )}
        else
          inner = %{state | loop_stack: [offset | state.loop_stack]}

          with {:ok, body, [{:tag, "endblock", _args, _at} | rest]} <-
                 statements(tokens, inner, {"block", offset, ["endblock"]}),
               do: {:ok, {:block, name, body}, rest}
        end

      _args ->
        {:error, Dialect.error("{% block #{args} %} isn't a block", state.source, offset)}
    end
  end

  defp embed_scope(instruction, offset, state) do
    if elem(instruction, 3) == :isolated do
      sets = Enum.filter(state.sets, &(&1.offset > offset))
      %{state | params: [], sets: sets, loops: 0, loop_stack: [offset]}
    else
      %{state | loop_stack: [offset | state.loop_stack]}
    end
  end

  defp include(args, offset, state) do
    error = fn description -> {:error, Dialect.error(description, state.source, offset)} end
    args = String.trim(args)

    {args, scope} =
      cond do
        args =~ ~r/\s+without\s+context\z/ ->
          {Regex.replace(~r/\s+without\s+context\z/, args, ""), :isolated}

        args =~ ~r/\s+with\s+context\z/ ->
          {Regex.replace(~r/\s+with\s+context\z/, args, ""), :context}

        state.dialect in [:twig, :django] and String.ends_with?(args, " only") ->
          {String.replace_suffix(args, " only", ""), :isolated}

        true ->
          {args, :context}
      end

    {name, with} =
      case Regex.run(~r/\A(.+?)\s+with\s+(.+)\z/s, args) do
        [_all, name, with] when state.dialect in [:twig, :django] -> {name, with}
        _other -> {args, nil}
      end

    {name, ignore_missing?} =
      case Regex.run(~r/\A(.+?)\s+ignore\s+missing\z/s, name) do
        [_, name] when state.dialect in [:jinja, :twig] -> {name, true}
        [_, _name] -> {name, :unsupported}
        nil -> {name, false}
      end

    if ignore_missing? == :unsupported do
      error.("{% include … ignore missing %} isn't supported")
    else
      with {:ok, template} <- expression(name, offset, state),
           {:ok, bindings} <- bindings(with, offset, state) do
        if ignore_missing?,
          do: {:ok, {:include, template, bindings, scope, :ignore_missing}},
          else: {:ok, {:include, template, bindings, scope}}
      end
    end
  end

  defp hubl_module(args, offset, state) do
    with [_, name_source, fields_source] <-
           Regex.run(~r/\A\s*("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')\s*,?\s*(.+)\z/s, args),
         {:ok, {:call, "module", [{:literal, name}], fields}} <-
           parse("module(" <> name_source <> ", " <> fields_source <> ")", offset, state),
         {_, {:literal, path}} when is_binary(path) <- List.keyfind(fields, "path", 0),
         {:ok, fields} <- fields |> List.keydelete("path", 0) |> convert_hash(offset, state) do
      {:ok, {:hubl_module, name, path, fields}}
    else
      {:error, _error} = error ->
        error

      _other ->
        {:error, Dialect.error("module requires a literal name and path", state.source, offset)}
    end
  end

  defp bindings(nil, _offset, _state), do: {:ok, []}

  # Twig's `with {name: value, …}`.
  defp bindings("{" <> _ = hash, offset, state) do
    hash
    |> String.trim()
    |> String.slice(1..-2//1)
    |> split_top(",")
    |> Enum.reject(&(String.trim(&1) == ""))
    |> binding_pairs(~r/\A\s*(?:'([^']*)'|"([^"]*)"|(\w+))\s*:\s*(.+)\z/s, offset, state)
  end

  # Django's `with name=value …`.
  defp bindings(with, offset, state) do
    with
    |> String.split(~r/\s+(?=\w+\s*=)/)
    |> binding_pairs(~r/\A\s*()()(\w+)\s*=\s*(.+)\z/s, offset, state)
  end

  defp binding_pairs(pairs, pattern, offset, state) do
    Enum.reduce_while(pairs, {:ok, []}, fn pair, {:ok, acc} ->
      with [_all, a, b, c, value] <- Regex.run(pattern, pair),
           {:ok, value} <- expression(value, offset, state) do
        {:cont, {:ok, acc ++ [{a <> b <> c, value}]}}
      else
        {:error, error} ->
          {:halt, {:error, error}}

        nil ->
          {:halt,
           {:error,
            Dialect.error(
              "#{String.trim(pair)} isn't a variable to include with",
              state.source,
              offset
            )}}
      end
    end)
  end

  # Splits on `separator` outside quotes and brackets.
  defp split_top(string, separator) do
    {parts, current, _depth, _quote} =
      string
      |> String.graphemes()
      |> Enum.reduce({[], "", 0, nil}, fn
        char, {parts, current, depth, nil} when char in ["'", "\""] ->
          {parts, current <> char, depth, char}

        char, {parts, current, depth, quote} when char == quote ->
          {parts, current <> char, depth, nil}

        char, {parts, current, depth, nil} when char in ["(", "[", "{"] ->
          {parts, current <> char, depth + 1, nil}

        char, {parts, current, depth, nil} when char in [")", "]", "}"] ->
          {parts, current <> char, depth - 1, nil}

        ^separator, {parts, current, 0, nil} ->
          {[current | parts], "", 0, nil}

        char, {parts, current, depth, quote} ->
          {parts, current <> char, depth, quote}
      end)

    Enum.reverse([current | parts])
  end

  # A statement with its line and column, for a conversion's errors.
  defp at(statement, offset, state) do
    {line, column} = Dialect.position(state.source, offset)
    {:at, %{line: line, column: column}, statement}
  end

  defp if_block(name, args, offset, tokens, state) do
    closing = @end_tags[name]
    closers = if name == "if", do: ["elif", "else", closing], else: ["else", closing]

    # In an if, a test Jinja doesn't know is an error only when it's run.
    inner = %{state | conditional: true}

    with {:ok, condition} <- expression(args, offset, state),
         {:ok, program, rest} <- statements(tokens, inner, {name, offset, closers}),
         {:ok, inverse, rest} <- if_inverse(name, offset, rest, inner) do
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

  # Jinja's recursive loop, `{% for item in tree recursive %}…{{ loop(item.children) }}`: a
  # macro that loops over its items, called with the list, and by loop(…) in its body with the
  # children, a level deeper, which loop.depth gives.
  defp for_block(args, offset, tokens, state)
       when state.dialect in [:jinja, :hubl] and
              binary_part(args, byte_size(args) - 9, 9) == "recursive" and
              byte_size(args) > 9 do
    args = String.trim_trailing(binary_part(args, 0, byte_size(args) - 9))
    error = fn description -> {:error, Dialect.error(description, state.source, offset)} end
    {list_args, filter} = loop_filter(args)
    name = "__loop#{offset}"

    with {:ok, names, list_source, false} <- for_args(list_args, error),
         names = with({:unpack, names} <- names, do: names),
         {:ok, list} <- expression(list_source, offset, state) do
      inner_args =
        Enum.join(names, ", ") <> " in __items" <> if(filter, do: " if " <> filter, else: "")

      macro_state = %{
        state
        | params: ["__items", "__depth" | state.params],
          loops: 0,
          loop_stack: [offset | state.loop_stack],
          in_macro: true,
          recursive: {name, 1}
      }

      with {:ok, loop, rest} <- for_block(inner_args, offset, tokens, macro_state) do
        macro = {:macro, name, [{"__items", nil}, {"__depth", nil}], [loop]}
        call = {:macro_call, name, [list, Dialect.number(1)], [], nil}
        {:ok, [macro, {:output, call, false}], rest}
      end
    else
      {:ok, _names, _source, true} -> error.("A reversed loop can't be recursive")
      error -> error
    end
  end

  defp for_block(args, offset, tokens, state) do
    error = fn description -> {:error, Dialect.error(description, state.source, offset)} end
    closers = {"for", offset, ["else", "empty", "endfor"]}

    {list_args, filter} = loop_filter(args)

    with :ok <-
           if(filter != nil and state.dialect not in @loop_filter_dialects,
             do: error.("Loop filters, {% for … if … %}, aren't supported"),
             else: :ok
           ),
         {:ok, names, list_source, reversed?} <- for_args(list_args, error),
         {:ok, names, unpacked} <- unpack(names, filter, offset, state),
         {:ok, list} <- expression(list_source, offset, state),
         list = if(reversed?, do: Dialect.sub("reverse", [list]), else: list),
         inner = %{
           state
           | params: names ++ unpacked ++ state.params,
             loops: state.loops + 1,
             loop_stack: [offset | state.loop_stack]
         },
         {:ok, list} <- filtered_list(list, names, filter, offset, state),
         {:ok, program, rest} <- statements(tokens, inner, closers),
         {:ok, inverse, rest} <- for_inverse(rest, offset, state) do
      program = unpacked(program, names, unpacked)
      params = if match?([_key, _value], names), do: Enum.reverse(names), else: names
      {:ok, Dialect.block("each", [list], program, inverse, params), rest}
    end
  end

  # Python's unpacking, `for a, b, c in rows`: a loop over each row, with a, b and c set to its
  # items in each turn.
  defp unpack({:unpack, names}, filter, offset, state) do
    cond do
      state.dialect not in [:jinja, :hubl, :django] ->
        {:error, Dialect.error("A loop can't name more than two values", state.source, offset)}

      filter != nil ->
        {:error, Dialect.error("A loop filter can't read unpacked names", state.source, offset)}

      true ->
        {:ok, ["__row#{offset}"], names}
    end
  end

  defp unpack(names, _filter, _offset, _state), do: {:ok, names, []}

  defp unpacked(program, _row, []), do: program

  defp unpacked(program, [row], names) do
    pairs =
      names
      |> Enum.with_index()
      |> Enum.map(fn {name, i} -> {name, {:path, {:local, row}, [{:literal, i}]}} end)

    [{:let, pairs, program}]
  end

  # Jinja's loop filter, `for x in xs if x.ok`: the items the condition is true for, with the
  # loop's names set to each.
  defp filtered_list(list, _names, nil, _offset, _state), do: {:ok, list}

  defp filtered_list(list, names, filter, offset, state) do
    bind =
      case names do
        [name] -> {:item, name}
        [key, value] -> {:pair, key, value}
      end

    inner = %{state | params: names ++ state.params, loop_filter: true}

    with {:ok, condition} <- expression(filter, offset, inner),
         do: {:ok, {:select, list, bind, condition}}
  end

  # A loop's arguments, and the condition after their first `if` outside strings and
  # brackets, or nil.
  defp loop_filter(args) do
    case split_top(args, " ") |> Enum.split_while(&(&1 != "if")) do
      {_list, []} -> {args, nil}
      {list, ["if" | condition]} -> {Enum.join(list, " "), Enum.join(condition, " ")}
    end
  end

  defp for_args(args, error) do
    case Regex.run(~r/\A(\w+(?:\s*,\s*\w+){2,})\s+in\s+(.+?)(\s+reversed)?\z/s, String.trim(args)) do
      [_all, names, list | reversed] ->
        {:ok, {:unpack, String.split(names, ~r/\s*,\s*/)}, list, reversed != []}

      nil ->
        for_pair_args(args, error)
    end
  end

  defp for_pair_args(args, error) do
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
    embeds = for {:tag, "embed", _args, offset} <- tokens, into: MapSet.new(), do: offset

    {sets, _stack} =
      Enum.reduce(tokens, {[], []}, fn
        # A variable set in a block is the block's, as one set in a loop is the loop's.
        {:tag, tag, _args, offset}, {sets, stack}
        when tag in ["for", "block", "embed", "macro", "call", "with", "autoescape"] ->
          {sets, [offset | stack]}

        {:tag, tag, _args, _offset}, {sets, stack}
        when tag in [
               "endfor",
               "endblock",
               "endembed",
               "endmacro",
               "endcall",
               "endwith",
               "endautoescape"
             ] ->
          {sets, Enum.drop(stack, 1)}

        {:tag, tag, args, offset}, {sets, stack} when tag in ["set", "set_global"] ->
          case Regex.run(~r/\A\s*(\w+)\s*(=)?/, args) do
            [_all, name | assign] ->
              loop = if tag == "set", do: List.first(stack)

              loop =
                if dialect in [:jinja, :hubl, :tera] or macro?(loop, tokens) do
                  loop
                else
                  Enum.find(stack, &MapSet.member?(embeds, &1))
                end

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

  # Whether the scope at `offset` is a macro's or a call's, whose variables are its own in every
  # dialect.
  defp macro?(nil, _tokens), do: false

  defp macro?(offset, tokens),
    do: Enum.any?(tokens, &match?({:tag, tag, _args, ^offset} when tag in ["macro", "call"], &1))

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
    if super?(String.trim(inner), state.dialect),
      do: {:ok, :super},
      else: parsed_output(inner, offset, state)
  end

  defp super?("block.super", :django), do: true
  defp super?("parent()", :twig), do: true
  defp super?("super()", dialect), do: dialect not in [:django, :twig]
  defp super?(_inner, _dialect), do: false

  defp parsed_output(inner, offset, state) do
    with {:ok, tree} <- parse(inner, offset, state) do
      {tree, escaped} = escaping(tree, state.escape)

      escaped = if captured?(tree, offset, state), do: false, else: escaped

      with {:ok, expression} <- tree(tree, offset, state) do
        case expression do
          # {{@first}} would call the `first` helper: write the boolean as the language does.
          {:loop, field, _up} when field in [:first, :last] ->
            {yes, no} = booleans(state.dialect)
            {:ok, Dialect.block("if", [expression], [Dialect.text(yes)], [Dialect.text(no)])}

          {:literal, value} ->
            text = literal_text(value, state.dialect)

            if escaped != false and text =~ ~r/[&<>"'\/]/,
              do: {:ok, Dialect.out(expression, escaped)},
              else: {:ok, Dialect.text(text)}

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

  # Final ordinary escape and safe filters can be represented by the output flag.
  # Keep earlier filters as expressions so their results are available to later filters.
  defp escaping({:filter, "safe", input, [], []}, _escape),
    do: {input, false}

  defp escaping({:filter, name, input, [], []}, _escape)
       when name in ["escape", "e", "escape_html"],
       do: {input, true}

  defp escaping(tree, escape), do: {tree, escape}

  # Jinja writes its line endings as "\n", and leaves out the template's last newline.
  defp newlines(source, :jinja) do
    source = String.replace(source, ~r/\r\n|\r/, "\n")

    if String.ends_with?(source, "\n"),
      do: binary_part(source, 0, byte_size(source) - 1),
      else: source
  end

  defp newlines(source, _dialect), do: source

  @doc false
  # Which values each dialect takes as false.
  def truth(:nunjucks), do: :javascript
  def truth(:twig), do: :php
  def truth(_dialect), do: :python

  defp booleans(dialect) when dialect in [:nunjucks, :tera], do: {"true", "false"}
  defp booleans(:twig), do: {"1", ""}
  defp booleans(_dialect), do: {"True", "False"}

  # A literal written as the dialect writes it: `{{ none }}` is None in Jinja.
  defp literal_text(nil, dialect) when dialect in [:jinja, :django, :hubl], do: "None"
  defp literal_text(value, :hubl), do: literal_text(value, :jinja)
  defp literal_text(value, dialect), do: Braces.Jinja.Runtime.text(value, dialect)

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
    "//" => "floordiv",
    "**" => "power",
    "%" => "modulo",
    "~" => "concat",
    "and" => "and",
    "or" => "or",
    "in" => "in"
  }

  defp imported_macro?(name, state) do
    case String.split(name, ".") do
      [name] ->
        name in state.imported_names

      [namespace, name] ->
        namespace in state.imported_namespaces and not String.starts_with?(name, "_")

      _parts ->
        false
    end
  end

  defp tree({:literal, value}, _offset, _state) when is_binary(value),
    do: {:ok, Dialect.string(value)}

  defp tree({:literal, value}, _offset, _state) when is_number(value),
    do: {:ok, Dialect.number(value)}

  defp tree({:literal, value}, _offset, _state) when is_boolean(value),
    do: {:ok, Dialect.boolean(value)}

  defp tree({:literal, nil}, _offset, _state), do: {:ok, Dialect.null()}
  defp tree({:literal, :undefined}, _offset, _state), do: {:ok, {:literal, :undefined}}

  defp tree({:literal, empty}, _offset, _state) when empty in [[], %{}],
    do: {:ok, {:literal, empty}}

  defp tree({:var, [head | rest] = parts}, offset, state) do
    loop = loop_name(state.dialect)

    cond do
      head in state.params ->
        {:ok, {:path, {:local, head}, rest}}

      head == loop and state.loop_filter ->
        {:error, Dialect.error("#{loop} isn't defined in a loop filter", state.source, offset)}

      head == loop and state.loops > 0 and rest == [] and
          state.dialect in [:jinja, :hubl, :nunjucks] ->
        {:ok, {:loop, :object, 0}}

      head == loop and state.loops > 0 ->
        loop_variable(rest, offset, state)

      set = variable(head, offset, state) ->
        {:ok, {:path, {:local, variable_name(set)}, rest}}

      true ->
        {:ok, {:path, :root, parts}}
    end
  end

  # loop(children) in a recursive loop: the loop's macro, a level deeper.
  defp tree({:call, "loop", [items], []}, offset, %{recursive: {name, level}} = state)
       when state.loops == level do
    with {:ok, items} <- tree(items, offset, state) do
      depth = Dialect.sub("add", [{:path, {:local, "__depth"}, []}, Dialect.number(1)])
      {:ok, {:macro_call, name, [items, depth], [], nil}}
    end
  end

  # Jinja's loop.changed(x): whether x differs from what it was the turn before.
  defp tree({:call, "loop.changed", args, []}, offset, state)
       when state.loops > 0 and state.dialect in [:jinja, :hubl] do
    with {:ok, args} <- convert_all(args, offset, state), do: {:ok, {:changed, args}}
  end

  defp tree({:get, value, key}, offset, state) do
    with {:ok, [value, key]} <- convert_all([value, key], offset, state) do
      segment =
        case key do
          {:literal, key} when is_binary(key) -> key
          {:literal, key} when is_integer(key) -> Integer.to_string(key)
          key -> key
        end

      case value do
        {:path, base, segments} -> {:ok, {:path, base, segments ++ [segment]}}
        {:get, value, segments} -> {:ok, {:get, value, segments ++ [segment]}}
        value -> {:ok, {:get, value, [segment]}}
      end
    end
  end

  # Python's slice, value[start:stop:step].
  defp tree({:slice, value, parts}, offset, state) do
    parts = parts ++ List.duplicate(nil, 3 - length(parts))

    with {:ok, [value | parts]} <-
           convert_all([value | Enum.map(parts, &(&1 || {:literal, nil}))], offset, state),
         do: {:ok, Dialect.sub("python_slice", [value | parts])}
  end

  defp tree({:cond, test, a, b}, offset, state) do
    with {:ok, [test, a, b]} <- convert_all([test, a, b], offset, state),
         do: {:ok, {:cond, test, a, b}}
  end

  # Python's tuple: a call, which Braces.Jinja.Runtime makes a tuple, and other languages a list.
  defp tree({:tuple, items}, offset, state) do
    with {:ok, items} <- convert_all(items, offset, state), do: {:ok, {:call, "tuple", items, []}}
  end

  defp tree({:list, items}, offset, state) do
    with {:ok, items} <- convert_all(items, offset, state), do: {:ok, {:list, items}}
  end

  defp tree({:list_pop, receiver, index}, offset, state) do
    with {:ok, [receiver, index]} <- convert_all([receiver, index], offset, state),
         do: {:ok, {:jinja_list_pop, receiver, index}}
  end

  defp tree({:map, pairs}, offset, state) do
    Enum.reduce_while(pairs, {:ok, []}, fn {key, value}, {:ok, acc} ->
      case convert_all([key, value], offset, state) do
        {:ok, [key, value]} -> {:cont, {:ok, acc ++ [{key, value}]}}
        error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, pairs} -> {:ok, {:map, pairs}}
      error -> error
    end
  end

  defp tree({:range, from, to}, offset, state) do
    with {:ok, [from, to]} <- convert_all([from, to], offset, state),
         do: {:ok, Dialect.sub("liquid_range", [from, to])}
  end

  # `+x` is x as a number.
  defp tree({:positive, value}, offset, state) do
    with {:ok, value} <- tree(value, offset, state),
         do: {:ok, Dialect.sub("add", [Dialect.number(0), value])}
  end

  defp tree({:not, value}, offset, state) do
    with {:ok, value} <- tree(value, offset, state), do: {:ok, {:not, value}}
  end

  defp tree({:negate, value}, offset, state) do
    with {:ok, value} <- tree(value, offset, state),
         do: {:ok, Dialect.sub("subtract", [Dialect.number(0), value])}
  end

  defp tree({:binary, op, left, right}, offset, state)
       when op in ["twig_starts_with", "twig_ends_with", "twig_matches"] do
    with {:ok, args} <- convert_all([left, right], offset, state),
         do: {:ok, Dialect.sub(op, args)}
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

  # Jinja's comparison tests, `x is eq 1` and `x is in list`, are its comparisons.
  defp tree({:test, negate, value, test, [arg]}, offset, state)
       when is_map_key(@comparison_tests, test) and state.dialect in [:jinja, :hubl, :nunjucks] do
    tree = {:binary, @comparison_tests[test], value, arg}
    tree(if(negate, do: {:not, tree}, else: tree), offset, state)
  end

  # A literal is always defined, None too.
  defp tree({:test, negate, {:literal, _value}, test, []}, _offset, _state)
       when test in ["defined", "undefined"],
       do: {:ok, {:literal, test == "defined" != negate}}

  defp tree({:test, negate, value, test, args}, offset, state) do
    tests = Map.merge(@tests, Map.get(@dialect_tests, state.dialect, %{}))

    case Map.fetch(tests, test) do
      {:ok, name} ->
        with {:ok, [value | args]} <- convert_all([value | args], offset, state) do
          test = Dialect.sub("is", [value, Dialect.string(name) | args])
          {:ok, if(negate, do: Dialect.sub("not", [test]), else: test)}
        end

      :error when state.conditional and state.dialect in [:jinja, :hubl] ->
        {:ok, {:call, "undefined_test", [Dialect.string(test)], []}}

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

  defp tree({:call, "caller", args, []}, offset, %{in_macro: true} = state) do
    with {:ok, args} <- convert_all(args, offset, state), do: {:ok, {:caller, args}}
  end

  defp tree({:call, name, args, kwargs}, offset, state) do
    macro =
      case String.split(name, ".") do
        [name] -> name
        [alias, name] -> if alias in state.macro_aliases, do: name
        _parts -> nil
      end

    with {:ok, args} <- convert_all(args, offset, state),
         {:ok, kwargs} <- convert_hash(kwargs, offset, state) do
      cond do
        macro in state.macros ->
          {:ok, {:macro_call, macro, args, kwargs, nil}}

        imported_macro?(name, state) ->
          {:ok, {:macro_call, name, args, kwargs, nil}}

        state.dialect == :jinja and args == [] and kwargs == [] and
            String.ends_with?(name, ".items") ->
          path = name |> String.split(".") |> Enum.drop(-1)
          tree({:filter, "items", {:var, path}, [], []}, offset, state)

        state.dialect == :jinja and length(args) <= 1 and kwargs == [] and
            String.ends_with?(name, ".pop") ->
          path = name |> String.split(".") |> Enum.drop(-1)

          with {:ok, receiver} <- tree({:var, path}, offset, state) do
            {:ok, {:jinja_list_pop, receiver, List.first(args, {:literal, -1})}}
          end

        String.contains?(name, ".") ->
          {:error, Dialect.error("#{name}() isn't supported", state.source, offset)}

        name == "range" ->
          range(args, kwargs, offset, state)

        true ->
          {:ok, Dialect.sub(name, args, kwargs)}
      end
    end
  end

  defp tree({:filter, name, input, args, _kwargs} = filter, offset, %{dialect: :django} = state) do
    {filters, _} = django_imports(state, offset)

    case Map.fetch(filters, name) do
      {:ok, target} ->
        with {:ok, values} <- convert_all([input | args], offset, state) do
          {:ok, {:django_library_call, name, target, values}}
        end

      :error ->
        tree_filter(filter, offset, state)
    end
  end

  defp tree({:filter, _, _, _, _} = filter, offset, state), do: tree_filter(filter, offset, state)

  # Twig's a ?? b.
  defp tree({:coalesce, a, b}, offset, state) do
    with {:ok, [a, b]} <- convert_all([a, b], offset, state),
         do: {:ok, {:default, a, b, :missing}}
  end

  defp tree({:interpolated, _value}, offset, state),
    do:
      {:error,
       Dialect.error("String interpolation, \"#{"#"}{…}\", isn't supported", state.source, offset)}

  # Python's range, which stops before its end; Twig's, which ends with it, as Liquid's does.
  defp range(args, [], _offset, %{dialect: :twig}) when length(args) == 2,
    do: {:ok, Dialect.sub("liquid_range", args)}

  defp range(_args, _kwargs, offset, %{dialect: :twig} = state),
    do: {:error, Dialect.error("Twig's range with a step isn't supported", state.source, offset)}

  defp range([], kwargs, _offset, %{dialect: :tera}) do
    args =
      Enum.map(["start", "end", "step_by"], fn key ->
        case List.keyfind(kwargs, key, 0) do
          {^key, value} -> value
          nil -> if key == "step_by", do: Dialect.number(1), else: Dialect.number(0)
        end
      end)

    {:ok, Dialect.sub("range", args)}
  end

  defp range(args, [], _offset, _state) when length(args) in 1..3,
    do: {:ok, Dialect.sub("range", args)}

  defp range(_args, _kwargs, offset, state),
    do: {:error, Dialect.error("range takes 1 to 3 numbers", state.source, offset)}

  defp tree_filter({:filter, name, input, args, kwargs}, offset, state) do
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
  defp filter(:twig, name, args, [])
       when name in ["escape", "e"] and length(args) in [1, 2],
       do: {"twig_escape", args, []}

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

  # Braces.IR's sort takes Jinja's arguments by name: Jinja's and Nunjucks' sort ignores case,
  # and Twig's, Tera's and Django's dictsort don't.
  defp filter(dialect, name, args, kwargs)
       when dialect in [:jinja, :hubl, :nunjucks] and is_map_key(@keyword_arguments, name) do
    {positional, named} = Enum.split(args, @keyword_arguments[name].positional)
    {name, positional, Enum.zip(@keyword_arguments[name].named, named) ++ kwargs}
  end

  defp filter(dialect, "sort", [], kwargs) when dialect in [:twig, :tera],
    do: {"sort", [], [{"case_sensitive", {:literal, true}} | kwargs]}

  defp filter(:django, name, [attribute], []) when name in ["dictsort", "dictsortreversed"] do
    reverse = if name == "dictsortreversed", do: [{"reverse", {:literal, true}}], else: []

    {"sort", [], [{"case_sensitive", {:literal, true}}, {"attribute", attribute}] ++ reverse}
  end

  defp filter(_dialect, name, args, kwargs), do: {name, args, kwargs}

  # Filters whose names differ from Braces.Jinja.Helpers'.
  defp filter_name(:twig, "raw"), do: "safe"
  defp filter_name(_dialect, "forceescape"), do: "force_escape"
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
  # Jinja's own: the items before and after this one.
  @jinja_loop_fields %{"previtem" => :previtem, "nextitem" => :nextitem}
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

  # loop.depth, from 1, and loop.depth0, of a recursive loop, and of any other, at 1.
  defp loop_variable([field], 0, _offset, state)
       when field in ["depth", "depth0"] and state.dialect in [:jinja, :hubl] do
    depth =
      case state.recursive do
        {_name, level} when level == state.loops -> {:path, {:local, "__depth"}, []}
        _other -> Dialect.number(1)
      end

    if field == "depth",
      do: {:ok, depth},
      else: {:ok, Dialect.sub("subtract", [depth, Dialect.number(1)])}
  end

  # A key of the item before or after, loop.previtem.a.
  defp loop_variable([field | keys], 0, _offset, state)
       when field in ["previtem", "nextitem"] and keys != [] and state.dialect in [:jinja, :hubl],
       do: {:ok, {:get, {:loop, String.to_existing_atom(field), 0}, keys}}

  defp loop_variable([field], up, offset, state) when up < state.loops do
    fields =
      case state.dialect do
        :django -> @forloop_fields
        :tera -> Map.drop(@loop_fields, ~w(length revindex revindex0))
        dialect when dialect in [:jinja, :hubl] -> Map.merge(@loop_fields, @jinja_loop_fields)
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
         {:ok, tree, []} <- parse_cond(tokens, state.dialect) do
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

  # Python numbers include digit separators, exponents, and explicit bases.
  defp number("0" <> <<base, digits::binary>>) when base in ~c"xXoObB" do
    radix =
      case base do
        base when base in ~c"xX" -> 16
        base when base in ~c"oO" -> 8
        _binary -> 2
      end

    String.to_integer(digits, radix)
  end

  defp number(text) do
    cond do
      text =~ ~r/[eE]/ ->
        [mantissa, exponent] = String.split(text, ~r/[eE]/)
        mantissa = if String.contains?(mantissa, "."), do: mantissa, else: mantissa <> ".0"
        String.to_float(mantissa <> "e" <> exponent)

      String.contains?(text, ".") ->
        String.to_float(text)

      true ->
        String.to_integer(text)
    end
  end

  defp lex("", acc), do: {:ok, Enum.reverse(acc)}

  defp lex(<<char, rest::binary>>, acc) when char in ~c" \t\r\n", do: lex(rest, acc)

  defp lex(<<quote, _::binary>> = source, acc) when quote in [?', ?"] do
    case Combinators.jinja_string(source) do
      {:ok, [<<^quote, inner::binary>>], rest, _context, _line, _offset} ->
        case string(inner, quote, "") do
          {:ok, value, ""} ->
            token = if quote == ?", do: string_token(value), else: {:literal, value}
            lex(rest, [token | acc])

          _invalid ->
            {:error, "a string with no end"}
        end

      {:error, _reason, _rest, _context, _line, _offset} ->
        {:error, "a string with no end"}
    end
  end

  # An index after a dot, as in `a.0.1`, which isn't the number 0.1.
  defp lex(<<digit, _::binary>> = source, [{:op, "."} | _] = acc) when digit in ?0..?9 do
    {:ok, [index], rest, _context, _line, _offset} = Combinators.jinja_index(source)
    lex(rest, [{:literal, String.to_integer(index)} | acc])
  end

  defp lex(source, acc) do
    case Combinators.jinja_token(source) do
      {:ok, [{:number, text}], rest, _context, _line, _offset} ->
        lex(rest, [{:literal, number(String.replace(text, "_", ""))} | acc])

      {:ok, [{:name, name}], rest, _context, _line, _offset} ->
        lex(rest, [word(name) | acc])

      {:ok, [operator], rest, _context, _line, _offset} ->
        lex(rest, [operator | acc])

      {:error, _reason, _rest, _context, _line, _offset} ->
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

  @string_escapes %{
    ?n => "\n",
    ?t => "\t",
    ?r => "\r",
    ?a => "\a",
    ?b => "\b",
    ?f => "\f",
    ?v => "\v",
    ?0 => <<0>>
  }

  # Python's \xhh, \uhhhh and \Uhhhhhhhh.
  defp string(<<"\\x", hex::binary-size(2), rest::binary>>, quote, acc),
    do: hex_escape(hex, rest, quote, acc, "\\x")

  defp string(<<"\\u", hex::binary-size(4), rest::binary>>, quote, acc),
    do: hex_escape(hex, rest, quote, acc, "\\u")

  defp string(<<"\\U", hex::binary-size(8), rest::binary>>, quote, acc),
    do: hex_escape(hex, rest, quote, acc, "\\U")

  defp string(<<"\\", char, rest::binary>>, quote, acc),
    do: string(rest, quote, acc <> Map.get(@string_escapes, char, <<char>>))

  defp string(<<quote, rest::binary>>, quote, acc), do: {:ok, acc, rest}
  defp string(<<char, rest::binary>>, quote, acc), do: string(rest, quote, acc <> <<char>>)
  defp string("", _quote, _acc), do: :error

  defp hex_escape(hex, rest, quote, acc, escape) do
    case Integer.parse(hex, 16) do
      {code, ""} -> string(rest, quote, acc <> <<code::utf8>>)
      _not_hex -> string(hex <> rest, quote, acc <> String.slice(escape, 1..-1//1))
    end
  end

  # `a if test else b`, and Twig's `test ? a : b` and `a ?: b`.
  defp parse_cond(tokens, dialect) do
    with {:ok, value, rest} <- parse_or(tokens, dialect) do
      case rest do
        [{:op, "if"} | rest] when dialect in [:jinja, :hubl, :nunjucks] ->
          with {:ok, test, rest} <- parse_or(rest, dialect) do
            case rest do
              [{:op, "else"} | rest] ->
                with {:ok, other, rest} <- parse_cond(rest, dialect),
                     do: {:ok, {:cond, test, value, other}, rest}

              rest ->
                fallback = if dialect == :jinja, do: :undefined, else: nil
                {:ok, {:cond, test, value, {:literal, fallback}}, rest}
            end
          end

        [{:op, "?"}, {:op, ":"} | rest] when dialect == :twig ->
          with {:ok, other, rest} <- parse_cond(rest, dialect),
               do: {:ok, {:cond, value, value, other}, rest}

        [{:op, "?"} | rest] when dialect == :twig ->
          with {:ok, a, rest} <- parse_cond(rest, dialect) do
            case rest do
              [{:op, ":"} | rest] ->
                with {:ok, b, rest} <- parse_cond(rest, dialect),
                     do: {:ok, {:cond, value, a, b}, rest}

              rest ->
                {:ok, {:cond, value, a, {:literal, nil}}, rest}
            end
          end

        rest ->
          {:ok, value, rest}
      end
    end
  end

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
    with {:ok, left, rest} <- parse_range(tokens, dialect) do
      case rest do
        [{:name, op}, {:name, "with"} | rest]
        when dialect == :twig and op in ["starts", "ends"] ->
          name = if op == "starts", do: "twig_starts_with", else: "twig_ends_with"

          with {:ok, right, rest} <- parse_range(rest, dialect),
               do: {:ok, {:binary, name, left, right}, rest}

        [{:name, "matches"} | rest] when dialect == :twig ->
          with {:ok, right, rest} <- parse_range(rest, dialect),
               do: {:ok, {:binary, "twig_matches", left, right}, rest}

        [{:op, op} | rest] when op in @comparisons ->
          with {:ok, right, rest} <- parse_range(rest, dialect),
               do: chain({:binary, op, left, right}, right, rest, dialect)

        [{:op, "in"} | rest] ->
          with {:ok, right, rest} <- parse_range(rest, dialect),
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

  # Python's chained comparisons: `a < b < c` is `a < b and b < c`.
  defp chain(comparison, left, [{:op, op} | rest], dialect) when op in @comparisons do
    with {:ok, right, rest} <- parse_range(rest, dialect),
         do: chain({:binary, "and", comparison, {:binary, op, left, right}}, right, rest, dialect)
  end

  defp chain(comparison, _left, rest, _dialect), do: {:ok, comparison, rest}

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

      [{:op, "in"} | rest] ->
        parse_test_argument(negate, value, "in", rest, dialect)

      [{:name, test} | rest] ->
        parse_test_argument(negate, value, test, rest, dialect)

      [{:literal, nil} | rest] ->
        {:ok, {:test, negate, value, "none", []}, rest}

      # `x is false` and `x is true`.
      [{:literal, boolean} = literal | rest] when is_boolean(boolean) ->
        {:ok, {:test, negate, value, "sameas", [literal]}, rest}

      _other ->
        {:error, "a test's name is missing"}
    end
  end

  # A test's argument without parentheses, as Jinja takes it: `x is divisibleby 3`,
  # `x is in [1, 2]`, `x is eq y`.
  defp parse_test_argument(negate, value, test, [token | _] = rest, dialect)
       when elem(token, 0) in [:name, :literal] or token in [{:op, "("}, {:op, "["}, {:op, "{"}] do
    with {:ok, arg, rest} <- parse_operand(rest, dialect),
         do: {:ok, {:test, negate, value, test, [arg]}, rest}
  end

  defp parse_test_argument(negate, value, test, rest, _dialect),
    do: {:ok, {:test, negate, value, test, []}, rest}

  # Twig's 1..5.
  defp parse_range(tokens, :twig) do
    with {:ok, left, rest} <- parse_sum(tokens, :twig) do
      case rest do
        [{:op, ".."} | rest] ->
          with {:ok, right, rest} <- parse_sum(rest, :twig),
               do: {:ok, {:range, left, right}, rest}

        rest ->
          {:ok, left, rest}
      end
    end
  end

  defp parse_range(tokens, dialect), do: parse_sum(tokens, dialect)

  defp parse_sum(tokens, dialect) do
    with {:ok, left, rest} <- parse_concat(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["+", "-"], &parse_concat/2)
  end

  defp parse_concat(tokens, dialect) do
    with {:ok, left, rest} <- parse_product(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["~"], &parse_product/2)
  end

  defp parse_product(tokens, dialect) do
    with {:ok, left, rest} <- parse_power(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["*", "/", "//", "%"], &parse_power/2)
  end

  # `**` binds tighter than `*` and looser than `-`, as in Jinja: `-2 ** 2` is 4.
  defp parse_power(tokens, dialect) do
    with {:ok, left, rest} <- parse_unary(tokens, dialect),
         do: binary_loop(left, rest, dialect, ["**"], &parse_unary/2)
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

  # `-x|abs` is `(-x)|abs`, as in Jinja: a filter takes the negated value.
  defp parse_unary([{:op, "-"} | rest], dialect) do
    with {:ok, value, rest} <- parse_operand(rest, dialect),
         do: postfix({:negate, value}, rest, dialect)
  end

  defp parse_unary([{:op, "+"} | rest], dialect) do
    with {:ok, value, rest} <- parse_operand(rest, dialect),
         do: postfix({:positive, value}, rest, dialect)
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

  # What `-` negates: a value with its keys and calls, without filters.
  defp parse_operand([{:op, "-"} | rest], dialect) do
    with {:ok, value, rest} <- parse_operand(rest, dialect), do: {:ok, {:negate, value}, rest}
  end

  defp parse_operand(tokens, dialect) do
    with {:ok, value, rest} <- primary(tokens, dialect),
         do: postfix(value, rest, dialect, false)
  end

  # Python's strings next to each other, "a" "b", are one string.
  defp primary([{:literal, a}, {:literal, b} | rest], dialect)
       when is_binary(a) and is_binary(b) and dialect in [:jinja, :hubl],
       do: primary([{:literal, a <> b} | rest], dialect)

  defp primary([{:literal, value} | rest], _dialect), do: {:ok, {:literal, value}, rest}

  defp primary([{:interpolated, value} | rest], :twig), do: {:ok, {:interpolated, value}, rest}
  defp primary([{:interpolated, value} | rest], _dialect), do: {:ok, {:literal, value}, rest}
  defp primary([{:name, name} | rest], _dialect), do: {:ok, {:var, [name]}, rest}

  defp primary([{:op, "["}, {:op, "]"} | rest], _dialect), do: {:ok, {:literal, []}, rest}
  defp primary([{:op, "{"}, {:op, "}"} | rest], _dialect), do: {:ok, {:literal, %{}}, rest}

  defp primary([{:op, "["} | rest], dialect) when dialect != :django do
    with {:ok, items, rest} <- items(rest, "]", dialect), do: {:ok, {:list, items}, rest}
  end

  defp primary([{:op, "{"} | rest], dialect) when dialect not in [:django, :tera] do
    with {:ok, pairs, rest} <- pairs(rest, dialect, []), do: {:ok, {:map, pairs}, rest}
  end

  # (a), or a tuple, (a, b), (a,) or (), which is Python's tuple, and a list in Nunjucks.
  defp primary([{:op, "("}, {:op, ")"} | rest], dialect) when dialect in [:jinja, :hubl],
    do: {:ok, {:tuple, []}, rest}

  defp primary([{:op, "("} | rest], dialect) do
    case parse_cond(rest, dialect) do
      {:ok, value, [{:op, ")"} | rest]} ->
        {:ok, value, rest}

      {:ok, value, [{:op, ","} | rest]} when dialect in [:jinja, :hubl] ->
        with {:ok, items, rest} <- items(rest, ")", dialect),
             do: {:ok, {:tuple, [value | items]}, rest}

      {:ok, value, [{:op, ","} | rest]} when dialect == :nunjucks ->
        with {:ok, items, rest} <- items(rest, ")", dialect),
             do: {:ok, {:list, [value | items]}, rest}

      {:ok, _value, _rest} ->
        {:error, "a ( has no )"}

      error ->
        error
    end
  end

  defp primary([token | _rest], _dialect), do: {:error, "unexpected #{show(token)}"}

  defp primary([], _dialect), do: {:error, "an expression is missing"}

  # The items of a list, up to `close`, with a comma after the last allowed.
  defp items([{:op, close} | rest], close, _dialect), do: {:ok, [], rest}

  defp items(tokens, close, dialect) do
    with {:ok, item, rest} <- parse_cond(tokens, dialect) do
      case rest do
        [{:op, ","} | rest] ->
          with {:ok, items, rest} <- items(rest, close, dialect), do: {:ok, [item | items], rest}

        [{:op, ^close} | rest] ->
          {:ok, [item], rest}

        _rest ->
          {:error, "a #{if close == "]", do: "[", else: "("} has no #{close}"}
      end
    end
  end

  # A map's keys and values, up to }: Twig's keys may be names, `{a: 1}`.
  defp pairs([{:op, "}"} | rest], _dialect, acc), do: {:ok, Enum.reverse(acc), rest}

  defp pairs(tokens, dialect, acc) do
    key =
      case tokens do
        [{:name, name}, {:op, ":"} | rest] when dialect == :twig ->
          {:ok, {:literal, name}, [{:op, ":"} | rest]}

        tokens ->
          parse_cond(tokens, dialect)
      end

    with {:ok, key, [{:op, ":"} | rest]} <- key,
         {:ok, value, rest} <- parse_cond(rest, dialect) do
      case rest do
        [{:op, ","} | rest] -> pairs(rest, dialect, [{key, value} | acc])
        [{:op, "}"} | rest] -> {:ok, Enum.reverse([{key, value} | acc]), rest}
        _rest -> {:error, "a { has no }"}
      end
    else
      {:ok, _key, _rest} -> {:error, "a map's key has no :"}
      error -> error
    end
  end

  # .name, .0, [key], (arguments) and |filter: a path for a variable's keys, and a get for
  # keys of anything else, `{'a': 1}.a`, or keys the template computes, `a[b]`. `filters?` is
  # false for what `-` negates.
  defp postfix(value, tokens, dialect, filters? \\ true)

  defp postfix({:var, parts}, [{:op, "."}, {:name, name} | rest], dialect, filters?),
    do: postfix({:var, parts ++ [name]}, rest, dialect, filters?)

  defp postfix({:var, parts}, [{:op, "."}, {:literal, index} | rest], dialect, filters?)
       when is_integer(index),
       do: postfix({:var, parts ++ [Integer.to_string(index)]}, rest, dialect, filters?)

  defp postfix({:var, parts}, [{:op, "["}, {:literal, key}, {:op, "]"} | rest], dialect, filters?)
       when is_binary(key) or is_integer(key),
       do: postfix({:var, parts ++ [to_string(key)]}, rest, dialect, filters?)

  defp postfix({:var, parts}, [{:op, "("} | rest], dialect, filters?) do
    with {:ok, args, kwargs, rest} <- arguments(rest, dialect),
         do: postfix({:call, Enum.join(parts, "."), args, kwargs}, rest, dialect, filters?)
  end

  defp postfix(
         {:filter, "attr", value, [{:literal, "items"}], []},
         [{:op, "("}, {:op, ")"} | rest],
         :jinja,
         filters?
       ),
       do: postfix({:filter, "items", value, [], []}, rest, :jinja, filters?)

  defp postfix(
         {:literal, separator},
         [{:op, "."}, {:name, "join"}, {:op, "("} | rest],
         :jinja,
         filters?
       )
       when is_binary(separator) do
    with {:ok, [items], [], rest} <- arguments(rest, :jinja) do
      postfix({:filter, "join", items, [{:literal, separator}], []}, rest, :jinja, filters?)
    else
      {:ok, _args, _kwargs, _rest} -> {:error, "join expects one argument"}
      error -> error
    end
  end

  defp postfix(receiver, [{:op, "."}, {:name, "pop"}, {:op, "("} | rest], :jinja, filters?) do
    with {:ok, args, [], rest} when length(args) <= 1 <- arguments(rest, :jinja) do
      index = List.first(args, {:literal, -1})
      postfix({:list_pop, receiver, index}, rest, :jinja, filters?)
    else
      {:ok, _args, _kwargs, _rest} -> {:error, "pop expects at most one argument"}
      error -> error
    end
  end

  defp postfix(value, [{:op, "."}, {:name, name} | rest], dialect, filters?),
    do: postfix({:get, value, {:literal, name}}, rest, dialect, filters?)

  defp postfix(value, [{:op, "."}, {:literal, index} | rest], dialect, filters?)
       when is_integer(index),
       do: postfix({:get, value, {:literal, index}}, rest, dialect, filters?)

  defp postfix(value, [{:op, "["} | rest], dialect, filters?) when dialect != :django do
    case slice_parts(rest, dialect, []) do
      {:ok, [key], rest} -> postfix({:get, value, key}, rest, dialect, filters?)
      {:ok, parts, rest} -> postfix({:slice, value, parts}, rest, dialect, filters?)
      error -> error
    end
  end

  defp postfix(value, [{:op, "|"}, {:name, name} | rest], dialect, true) do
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

  defp postfix(value, rest, _dialect, _filters?), do: {:ok, value, rest}

  # What's between [ and ]: a key, or a slice's start, stop and step, `[1:3]`, `[::-1]`, each
  # nil when it's left out.
  defp slice_parts([{:op, "]"} | rest], _dialect, parts) when parts != [],
    do: {:ok, Enum.reverse(parts), rest}

  defp slice_parts([{:op, ":"} | rest], dialect, []),
    do: slice_parts([{:op, ":"} | rest], dialect, [nil])

  defp slice_parts([{:op, ":"} | rest], dialect, parts) when length(parts) < 3 do
    case rest do
      [{:op, token} | _] when token in [":", "]"] ->
        slice_parts(rest, dialect, [nil | parts])

      rest ->
        with {:ok, part, rest} <- parse_cond(rest, dialect),
             do: slice_parts(rest, dialect, [part | parts])
    end
  end

  defp slice_parts(tokens, dialect, []) do
    with {:ok, key, rest} <- parse_cond(tokens, dialect), do: slice_parts(rest, dialect, [key])
  end

  defp slice_parts(_tokens, _dialect, _parts), do: {:error, "[ has no ]"}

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
    with {:ok, value, rest} <- parse_cond(rest, dialect),
         do: argument_end(rest, dialect, args, kwargs ++ [{key, value}])
  end

  defp arguments(tokens, dialect, args, kwargs) do
    with {:ok, value, rest} <- parse_cond(tokens, dialect),
         do: argument_end(rest, dialect, args ++ [value], kwargs)
  end

  defp argument_end([{:op, ","} | rest], dialect, args, kwargs),
    do: arguments(rest, dialect, args, kwargs)

  defp argument_end([{:op, ")"} | rest], _dialect, args, kwargs), do: {:ok, args, kwargs, rest}
  defp argument_end(_tokens, _dialect, _args, _kwargs), do: {:error, "a ( has no )"}
end
