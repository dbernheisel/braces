defmodule Braces.Mustache do
  @moduledoc """
  Mustache templates, rendered as the [Mustache spec](https://github.com/mustache/spec) (1.4)
  says.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{name}}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Mustache.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Mustache.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Mustache` with `only: :sigils` to compile templates with your code using `~MUSTACHE`.

  ## Sections and inverted sections

  A section repeats for each item in a list. An inverted section renders when the list is empty.

      iex> source = "{{#items}}[{{.}}]{{/items}}{{^items}}Empty{{/items}}"
      iex> Braces.Mustache.render_to_string(source, %{"items" => ["tea", "cake"]})
      {:ok, "[tea][cake]"}
      iex> Braces.Mustache.render_to_string(source, %{"items" => []})
      {:ok, "Empty"}

  ## Partials inside sections

  A partial reads the current item and can also look up names in enclosing contexts.

      iex> source = "{{#items}}{{> row}}{{/items}}"
      iex> Braces.Mustache.render_to_string(source, %{"items" => [%{"name" => "Tea"}], "shop" => "Ada's"},
      ...>   partials: %{"row" => "{{name}} at {{shop}}"}
      ...> )
      {:ok, "Tea at Ada&#x27;s"}

  `Braces.Mustache.Phoenix.Engine` renders `.mustache` files in Phoenix.

  ## What renders

    - **A name is looked up in every enclosing context.** In `{{#user}}{{site}}{{/user}}`, `site`
      is read from `user`, and then from the data around it. Once the first part of a dotted
      name is found, `{{a.b}}`, the rest is read from there.
    - **Sections repeat for a list,** render once with their value as the context for any other
      value that's true, and not at all for `nil`, `false`, `[]` or a missing value. Inverted
      sections, `{{^name}}`, render when it's one of those.
    - **Delimiters can change:** `{{=<% %>=}}` makes the tags `<% name %>`, until they change again.
    - **Partials,** `{{> name}}`, from `partials:`.

  A tag alone on its line, a section, inverted section, closing tag, comment, partial or
  delimiter change, takes its line with it, and a partial alone on its line is indented as the
  tag is.

  Values are HTML-escaped in `{{name}}`, and written as they are in `{{{name}}}` and
  `{{&name}}`. Maps are read by string keys, then by atom keys, so data from JSON, structs and
  maps with atom keys all work.

  Lambdas, dynamic partial names and template inheritance, the spec's optional parts, aren't
  supported: a function in the data is a value like any other.
  """

  alias Braces.Mustache.{ParseError, Template}

  @standalone [:section, :inverted, :close, :comment, :partial, :delimiters]
  @max_partial_depth 256

  @doc """
  Parses a Mustache template, giving a `Braces.Mustache.Template` or a
  `Braces.Mustache.ParseError`.
  """
  def compile(source) when is_binary(source) do
    with {:ok, tokens} <- tokenize(source, "{{", "}}", 0, []),
         {:ok, tree} <- tree(tokens |> lines() |> standalone(), source) do
      {:ok, %Template{source: source, tree: tree}}
    end
  end

  @doc """
  Like `compile/1`, raising `Braces.Mustache.ParseError` when the template doesn't parse.
  """
  def compile!(source) do
    case compile(source) do
      {:ok, template} -> template
      {:error, error} -> raise error
    end
  end

  @doc """
  The `~MUSTACHE` sigil: a Mustache template parsed when your code compiles, so a template
  that doesn't parse is a `CompileError` at its line. Import it with
  `import Braces.Mustache, only: :sigils`.

      iex> import Braces.Mustache, only: :sigils
      iex> Braces.Mustache.render_to_string(~MUSTACHE"Hi {{name}}!", %{"name" => "Ada"})
      {:ok, "Hi Ada!"}
  """
  defmacro sigil_MUSTACHE({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    line = Braces.Handlebars.Sigil.__line__(meta, __CALLER__)

    case compile(source) do
      {:ok, template} ->
        Macro.escape(template)

      {:error, error} ->
        Braces.Template.__compile_error__(__CALLER__.file, line, "Mustache", error)
    end
  end

  @doc """
  Renders a template, or Mustache source, with `data`, to iodata.

    * `partials:` a map of names to Mustache source or templates, for `{{> name}}`. A partial
      that isn't there renders nothing, as the spec says.
    * `escape: false` writes values without HTML escaping, for text that isn't HTML.
  """
  def render(template, data, opts \\ [])

  def render(source, data, opts) when is_binary(source) do
    with {:ok, template} <- compile(source), do: render(template, data, opts)
  end

  def render(%Template{tree: tree}, data, opts) do
    opts = Keyword.validate!(opts, partials: %{}, escape: true)

    state = %{
      partials: Map.new(opts[:partials], fn {k, v} -> {to_string(k), v} end),
      escape: opts[:escape]
    }

    {:ok, nodes(tree, [data], state, 0)}
  catch
    {:mustache_error, error} -> {:error, error}
  end

  @doc """
  Like `render/3`, returning iodata on success. The output can be passed directly
  to functions that accept iodata, such as `IO.binwrite/2`.
  """
  @spec to_iodata(String.t() | Template.t(), term, keyword) ::
          {:ok, iodata} | {:error, Exception.t()}
  def to_iodata(template, data, opts \\ []), do: render(template, data, opts)

  @doc """
  Like `render/3`, giving a string.
  """
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

  ## Tokens

  defp tokenize(source, open, close, position, acc) do
    case :binary.match(source, open, scope: {position, byte_size(source) - position}) do
      :nomatch ->
        {:ok,
         Enum.reverse(text(binary_part(source, position, byte_size(source) - position), acc))}

      {start, _length} ->
        acc = text(binary_part(source, position, start - position), acc)

        with {:ok, tag, next, open, close} <- tag(source, open, close, start) do
          tokenize(source, open, close, next, [tag | acc])
        end
    end
  end

  # Text split after each newline, so a line's tokens can be found.
  defp text("", acc), do: acc

  defp text(text, acc) do
    text
    |> String.split(~r/(?<=\n)/)
    |> Enum.reject(&(&1 == ""))
    |> Enum.reduce(acc, &[{:text, &1} | &2])
  end

  defp tag(source, open, close, start) do
    inner_start = start + byte_size(open)
    triple? = binary_part(source, inner_start, min(1, byte_size(source) - inner_start)) == "{"
    closing = if triple?, do: "}" <> close, else: close
    from = if triple?, do: inner_start + 1, else: inner_start

    case :binary.match(source, closing, scope: {from, byte_size(source) - from}) do
      :nomatch ->
        {:error, ParseError.new("#{open} has no #{closing}", source, start)}

      {stop, length} ->
        inner = binary_part(source, from, stop - from)
        next = stop + length
        token = if triple?, do: {:ok, {:var, false, name(inner)}}, else: classify(inner)

        case token do
          {:ok, {:delimiters, open, close}} ->
            {:ok, {:tag, :delimiters, nil, start, nil}, next, open, close}

          {:ok, {kind, escaped, name}} ->
            {:ok, {:tag, kind, name, start, escaped}, next, open, close}

          {:error, description} ->
            {:error, ParseError.new(description, source, start)}
        end
    end
  end

  defp classify(inner) do
    case String.trim_leading(inner) do
      "!" <> _comment -> {:ok, {:comment, nil, nil}}
      "#" <> name -> named(:section, name)
      "^" <> name -> named(:inverted, name)
      "/" <> name -> named(:close, name)
      ">" <> name -> named(:partial, name)
      "&" <> name -> named(:var, name, false)
      "=" <> rest -> delimiters(rest)
      name -> named(:var, name, true)
    end
  end

  defp named(kind, name, escaped \\ nil) do
    case name(name) do
      "" -> {:error, "A tag's name is missing"}
      name -> {:ok, {kind, escaped, name}}
    end
  end

  defp name(text), do: String.trim(text)

  defp delimiters(rest) do
    with true <- String.ends_with?(rest, "="),
         [open, close] <- rest |> String.trim_trailing("=") |> String.split() do
      {:ok, {:delimiters, open, close}}
    else
      _invalid -> {:error, "{{=#{rest}}} doesn't set two delimiters"}
    end
  end

  # Tokens by line: a line ends with a text that ends with a newline.
  defp lines(tokens) do
    {lines, last} =
      Enum.reduce(tokens, {[], []}, fn
        {:text, text} = token, {lines, line} ->
          if String.ends_with?(text, "\n"),
            do: {[Enum.reverse([token | line]) | lines], []},
            else: {lines, [token | line]}

        token, {lines, line} ->
          {lines, [token | line]}
      end)

    Enum.reverse([Enum.reverse(last) | lines])
  end

  # A line holding one standalone tag and whitespace is the tag alone; a standalone partial
  # keeps the whitespace before it as its indentation.
  defp standalone(lines) do
    Enum.flat_map(lines, fn line ->
      {tags, texts} = Enum.split_with(line, &match?({:tag, _, _, _, _}, &1))

      case tags do
        [{:tag, kind, name, offset, _escaped}] when kind in @standalone ->
          if Enum.all?(texts, fn {:text, text} -> String.trim(text) == "" end) do
            indent =
              line
              |> Enum.take_while(&match?({:text, _}, &1))
              |> Enum.map_join(fn {:text, text} -> text end)

            [{:tag, kind, name, offset, if(kind == :partial, do: indent)}]
          else
            line
          end

        _other ->
          line
      end
    end)
  end

  @doc false
  # The template as a Braces.IR, for Braces.variables/2 and Braces.unescaped_outputs/2: its
  # values and sections, with where each value is. It isn't rendered.
  def __ir__(%Template{source: source, tree: tree}),
    do: %Braces.IR{body: ir(tree, source), truth: :mustache, language: :mustache}

  defp ir(tree, source) do
    Enum.flat_map(tree, fn
      {:var, name, escaped, offset} ->
        [{:at, location(source, offset), {:output, ir_path(name), escaped}}]

      {kind, name, children} when kind in [:section, :inverted] ->
        [{:section, ir_path(name), kind == :inverted, ir(children, source)}]

      _other ->
        []
    end)
  end

  defp ir_path("."), do: {:path, :this, []}
  defp ir_path(name), do: {:path, :search, String.split(name, ".")}

  defp location(source, offset) do
    lines = source |> binary_part(0, offset) |> String.split("\n")
    %{line: length(lines), column: String.length(List.last(lines))}
  end

  ## Tree

  defp tree(tokens, source) do
    case nest(tokens, source, nil) do
      {:ok, tree, []} -> {:ok, tree}
      {:error, error} -> {:error, error}
    end
  end

  defp nest(tokens, source, opening), do: nest(tokens, source, opening, [])

  defp nest([], _source, nil, acc), do: {:ok, Enum.reverse(acc), []}

  defp nest([], source, {name, offset}, _acc),
    do: {:error, ParseError.new("Section #{name} isn't closed", source, offset)}

  defp nest([{:text, text} | rest], source, opening, acc),
    do: nest(rest, source, opening, [{:text, text} | acc])

  defp nest([{:tag, kind, name, offset, extra} | rest], source, opening, acc) do
    case kind do
      :var ->
        nest(rest, source, opening, [{:var, name, extra, offset} | acc])

      :partial ->
        nest(rest, source, opening, [{:partial, name, extra || ""} | acc])

      kind when kind in [:comment, :delimiters] ->
        nest(rest, source, opening, acc)

      kind when kind in [:section, :inverted] ->
        with {:ok, children, rest} <- nest(rest, source, {name, offset}) do
          nest(rest, source, opening, [{kind, name, children} | acc])
        end

      :close ->
        case opening do
          {^name, _offset} ->
            {:ok, Enum.reverse(acc), rest}

          {open, _offset} ->
            {:error, ParseError.new("Section #{open} is closed by #{name}", source, offset)}

          nil ->
            {:error, ParseError.new("Section #{name} closes but isn't open", source, offset)}
        end
    end
  end

  ## Rendering

  defp nodes(tree, stack, state, depth), do: Enum.map(tree, &node(&1, stack, state, depth))

  defp node({:text, text}, _stack, _state, _depth), do: text

  defp node({:var, name, escaped, _offset}, stack, state, _depth) do
    text = name |> lookup(stack) |> text()
    if escaped and state.escape, do: Braces.Handlebars.escape(text), else: text
  end

  defp node({:section, name, children}, stack, state, depth) do
    case lookup(name, stack) do
      falsy when falsy in [nil, false, []] -> []
      list when is_list(list) -> Enum.map(list, &nodes(children, [&1 | stack], state, depth))
      value -> nodes(children, [value | stack], state, depth)
    end
  end

  defp node({:inverted, name, children}, stack, state, depth) do
    if lookup(name, stack) in [nil, false, []], do: nodes(children, stack, state, depth), else: []
  end

  defp node({:partial, name, indent}, stack, state, depth) do
    if depth >= @max_partial_depth,
      do:
        throw(
          {:mustache_error,
           %ArgumentError{message: "Partials nest more than #{@max_partial_depth} deep"}}
        )

    case Map.fetch(state.partials, name) do
      {:ok, partial} -> nodes(partial_tree(partial, indent, name), stack, state, depth + 1)
      :error -> []
    end
  end

  defp partial_tree(partial, indent, name) do
    source = if is_binary(partial), do: partial, else: partial.source

    source =
      if indent == "",
        do: source,
        else: indent <> Regex.replace(~r/\n(?!\z)/, source, "\n" <> indent)

    case compile(source) do
      {:ok, template} ->
        template.tree

      {:error, error} ->
        throw({:mustache_error, %{error | message: "The partial #{name}: " <> error.message}})
    end
  end

  # The first part of a name is looked up in each context, innermost first; the rest is read
  # from what it found.
  defp lookup(".", [context | _stack]), do: context

  defp lookup(name, stack) do
    [first | rest] = String.split(name, ".")

    case Enum.find_value(stack, &fetch(&1, first)) do
      nil -> nil
      {:ok, value} -> Enum.reduce_while(rest, value, &step/2)
    end
  end

  defp step(key, value) do
    case fetch(value, key) do
      {:ok, found} -> {:cont, found}
      nil -> {:halt, nil}
    end
  end

  defp fetch(%_{} = struct, key), do: struct |> Map.from_struct() |> fetch(key)

  defp fetch(map, key) when is_map(map) do
    case Map.fetch(map, key) do
      {:ok, value} -> {:ok, value}
      :error -> fetch_atom(map, key)
    end
  end

  defp fetch(_value, _key), do: nil

  defp fetch_atom(map, key) do
    atom = String.to_existing_atom(key)
    if is_map_key(map, atom), do: {:ok, Map.fetch!(map, atom)}
  rescue
    ArgumentError -> nil
  end

  defp text(nil), do: ""
  defp text(text) when is_binary(text), do: text
  defp text(number) when is_number(number), do: Braces.Handlebars.Printer.js_number(number)
  defp text(%Braces.Handlebars.SafeString{} = safe), do: to_string(safe)
  defp text(list) when is_list(list), do: Enum.map_join(list, ",", &text/1)

  defp text(value) do
    if String.Chars.impl_for(value), do: to_string(value), else: inspect(value)
  end
end
