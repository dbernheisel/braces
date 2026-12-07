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
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Mustache` with `only: :sigils` to compile templates with your code using `~MUSTACHE`.

  ## Interpolation and delimiters

  Double braces escape HTML values. Triple braces write the value as supplied.
  A delimiter-change tag changes the opening and closing delimiters for the rest
  of the template, until the next change.

      iex> source = "{{name}} / {{{name}}} {{=<% %>=}}<% name %>"
      iex> Braces.Mustache.render_to_string(source, %{"name" => "<Ada>"})
      {:ok, "&lt;Ada&gt; / <Ada> &lt;Ada&gt;"}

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

  ## Reusing template logic

  Use sections for conditional or repeated output and `partials:` for reusable markup.
  Pass values or application-provided lambdas in the data map.

  ## More rendering examples

  ### Resolve values through the enclosing context

  A section can read the current object and then look up missing names in the enclosing context.

      iex> source = "{{#user}}{{name}} at {{site}}{{/user}}"
      iex> Braces.Mustache.render_to_string(source, %{"user" => %{"name" => "Ada"}, "site" => "Acme"})
      {:ok, "Ada at Acme"}

  ### Indent a standalone partial

  The whitespace before a standalone partial indents every line that it renders.

      iex> source = "Employees:\\n  {{> row}}\\n"
      iex> Braces.Mustache.render_to_string(source, %{"name" => "Ada"}, partials: %{"row" => "Name: {{name}}\\nActive\\n"})
      {:ok, "Employees:\\n  Name: Ada\\n  Active\\n"}

  ## Dynamic partials and inheritance

  `{{>*card}}` reads the partial name from `card`. It uses the same
  `partials:` map as a static partial. A parent uses `{{<layout}}…{{/layout}}`,
  and `{{$body}}…{{/body}}` defines a named block. Give a block inside the
  parent call to override the layout's default content.

      iex> Braces.Mustache.render_to_string("{{<layout}}{{$body}}Hi {{name}}{{/body}}{{/layout}}",
      ...>   %{"name" => "Ada"}, partials: %{"layout" => "<main>{{$body}}Default{{/body}}</main>"})
      {:ok, "<main>Hi Ada</main>"}

  ## Lambdas

  Supply a zero-arity function for interpolation or a one-arity function for a
  section. The section function receives its original template text. Both
  functions return source that is rendered in the current context.

      iex> data = %{"name" => "Ada", "greeting" => fn -> "Hi {{name}}" end}
      iex> Braces.Mustache.render_to_string("{{greeting}}!", data)
      {:ok, "Hi Ada!"}

  Pass `lambdas: false` to keep functions in data from being invoked.

  ## Filters

  Mustache has no pipe filters. Supply a prepared value in the data map or use
  a [lambda](#module-lambdas) for application-provided rendering logic.

  ## Compatibility notes

  Braces runs the Mustache specification fixtures, including the optional
  lambda, dynamic partial name, and inheritance suites. Lambdas are Elixir
  functions. Pass `lambdas: false` to disable invocation.

  Braces uses Handlebars-style HTML escaping for interpolated values. In
  mustache.js, `/` is also escaped as `&#x2F;`. In Braces it stays `/`.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Mustache engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, mustache: Braces.Mustache.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.mustache` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  """

  alias Braces.Parser.{Combinators, Syntax}

  alias Braces.{IR, ParseError, Template}
  alias Braces.Mustache.Runtime

  @standalone [:section, :inverted, :close, :comment, :partial, :parent, :block, :delimiters]

  @doc """
  Parses a Mustache template, giving a `Braces.Template` or a
  `Braces.ParseError`.
  """
  def compile(source, opts \\ []) when is_binary(source) do
    with {:ok, ir} <- to_ir(source, opts) do
      {:ok, %Template{language: :mustache, source: source, template: ir}}
    end
  end

  @doc """
  Reads Mustache source into the `Braces.IR` used for rendering and conversion.
  """
  def to_ir(source, opts \\ []) when is_binary(source) do
    opts = Keyword.validate!(opts, escape: true)
    parse_ir(source, "{{", "}}", opts[:escape])
  end

  @doc "Writes portable text and interpolations in Mustache syntax."
  def from_ir(%Braces.IR{} = ir, _opts \\ []),
    do: Braces.InterpolationTarget.print(ir, :mustache)

  @doc false
  def parse_ir(source, open, close, escape) do
    with {:ok, tokens} <- tokenize(source, open, close, 0, []),
         {:ok, body, [], nil} <-
           nest(
             tokens |> mark_inheritance_closes() |> lines() |> standalone(),
             source,
             nil,
             escape
           ) do
      {:ok, %IR{body: body, truth: :mustache, language: :mustache}}
    end
  end

  @doc """
  Like `compile/2`, raising `Braces.ParseError` when the template doesn't parse.
  """
  def compile!(source, opts \\ []) do
    case compile(source, opts) do
      {:ok, template} -> template
      {:error, error} -> raise error
    end
  end

  @doc """
  The `~MUSTACHE` sigil: a Mustache template parsed when your code compiles, so a template
  that doesn't parse is a `CompileError` at its line. Import it with
  `import Braces.Mustache, only: :sigils`.

      iex> import Braces.Mustache, only: :sigils
      iex> template = ~MUSTACHE"Hi {{name}}!"
      iex> template.language
      :mustache
      iex> Braces.render_to_string(template, %{"name" => "Ada"})
      {:ok, "Hi Ada!"}
  """
  defmacro sigil_MUSTACHE({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    line = Braces.Handlebars.__line__(meta, __CALLER__)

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
    * `lambdas: false` disables invocation of function values.
  """
  def render(template, data, opts \\ [])

  def render(source, data, opts) when is_binary(source) do
    with {:ok, template} <- compile(source), do: render(template, data, opts)
  end

  def render(%Template{language: :mustache, template: %IR{} = ir}, data, opts) do
    opts = Keyword.validate!(opts, partials: %{}, escape: true, lambdas: true)
    partials = Map.new(opts[:partials], fn {key, value} -> {to_string(key), value} end)

    IR.Renderer.render(ir, data, Runtime,
      escape: opts[:escape],
      mustache_lambdas: opts[:lambdas],
      load_partial: &load_partial(partials, &1, &2)
    )
  end

  defp load_partial(partials, name, indent) do
    case Map.fetch(partials, name) do
      {:ok, %Template{language: :mustache, template: ir}} when indent == "" ->
        {:ok, ir}

      {:ok, partial} ->
        source = if is_binary(partial), do: partial, else: partial.source

        source =
          if indent == "",
            do: source,
            else: indent <> Regex.replace(~r/\n(?!\z)/, source, "\n" <> indent)

        case to_ir(source) do
          {:ok, ir} ->
            {:ok, ir}

          {:error, error} ->
            {:error, %{error | message: "The partial #{name}: " <> error.message}}
        end

      :error ->
        :missing
    end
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

  @doc false
  def format_spans(source), do: format_spans(source, "{{", "}}", 0, [])

  defp format_spans(source, open, close, position, acc) do
    case delimiter(source, open, position) do
      :nomatch ->
        Enum.reverse(acc)

      {start, _length} ->
        case tag(source, open, close, start) do
          {:ok, {:tag, kind, _, _, _}, next, next_open, next_close} ->
            acc =
              if kind in [:delimiters, :comment] do
                acc
              else
                extra = if triple?(source, start + byte_size(open)), do: 1, else: 0
                [{start, next - start, byte_size(open) + extra, byte_size(close) + extra} | acc]
              end

            format_spans(source, next_open, next_close, next, acc)

          {:error, _} ->
            []
        end
    end
  end

  defp delimiter(source, "{{", position), do: Syntax.next(source, position, :mustache_open)
  defp delimiter(source, "}}", position), do: Syntax.next(source, position, :mustache_close)

  defp delimiter(source, "}}}", position),
    do: Syntax.next(source, position, :mustache_triple_close)

  defp delimiter(source, delimiter, position),
    do: Syntax.delimiter(source, position, delimiter)

  defp triple?(source, offset),
    do: byte_size(source) > offset and :binary.at(source, offset) == ?{

  defp tokenize(source, open, close, position, acc) do
    case delimiter(source, open, position) do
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
    triple? = triple?(source, inner_start)
    closing = if triple?, do: "}" <> close, else: close
    from = if triple?, do: inner_start + 1, else: inner_start

    case delimiter(source, closing, from) do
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
            extra =
              if kind in [:section, :block, :parent], do: {next, open, close, ""}, else: escaped

            {:ok, {:tag, kind, name, start, extra}, next, open, close}

          {:error, description} ->
            {:error, ParseError.new(description, source, start)}
        end
    end
  end

  defp classify(inner) do
    text = String.trim_leading(inner)

    case Combinators.mustache_prefix(text) do
      {:ok, [:comment], _rest, _, _, _} -> {:ok, {:comment, nil, nil}}
      {:ok, [:unescaped], name, _, _, _} -> named(:var, name, false)
      {:ok, [:delimiters], rest, _, _, _} -> delimiters(rest)
      {:ok, [kind], name, _, _, _} -> named(kind, name)
      {:error, _, _, _, _, _} -> named(:var, text, true)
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

  defp mark_inheritance_closes(tokens) do
    {tokens, _stack} =
      Enum.map_reduce(tokens, [], fn
        {:tag, kind, _, _, _} = tag, stack when kind in [:parent, :block, :section, :inverted] ->
          {tag, [kind | stack]}

        {:tag, :close, name, offset, _}, [kind | stack] when kind in [:parent, :block] ->
          {{:tag, :inheritance_close, name, offset, nil}, stack}

        {:tag, :close, _, _, _} = tag, [_ | stack] ->
          {tag, stack}

        token, stack ->
          {token, stack}
      end)

    tokens
  end

  # A line holding a standalone tag and whitespace is reduced to that tag.
  # Parent and block tags can share a standalone line with their closing tags.
  defp standalone(lines) do
    Enum.flat_map(lines, fn line ->
      {tags, texts} = Enum.split_with(line, &match?({:tag, _, _, _, _}, &1))

      if standalone_tags?(tags) and
           Enum.all?(texts, fn {:text, text} -> String.trim(text) == "" end) do
        standalone_line(
          line,
          Enum.any?(texts, fn {:text, text} -> String.ends_with?(text, "\n") end)
        )
      else
        line
      end
    end)
  end

  defp standalone_tags?([{:tag, kind, _, _, _}]),
    do: kind in @standalone or kind == :inheritance_close

  defp standalone_tags?([]), do: false

  defp standalone_tags?(tags),
    do:
      Enum.all?(tags, fn {:tag, kind, _, _, _} ->
        kind in [:parent, :block, :inheritance_close]
      end)

  defp standalone_line(line, newline?) do
    {tags, _indent} =
      Enum.reduce(line, {[], ""}, fn
        {:text, text}, {tags, indent} ->
          {tags, indent <> text}

        {:tag, kind, name, offset, extra}, {tags, indent} ->
          extra =
            case {kind, extra} do
              {:inheritance_close, _} ->
                true

              {:partial, _} ->
                indent

              {:block, {next, open, close, _}} ->
                {next, open, close, {indent, newline?}}

              {:parent, {next, open, close, _}} ->
                {next, open, close, indent}

              _ ->
                extra
            end

          {[{:tag, kind, name, offset, extra} | tags], ""}
      end)

    Enum.reverse(tags)
  end

  defp ir_path("."), do: {:path, :this, []}
  defp ir_path(name), do: {:path, :search, String.split(name, ".")}

  defp location(source, offset) do
    lines = source |> binary_part(0, offset) |> String.split("\n")
    %{line: length(lines), column: String.length(List.last(lines))}
  end

  ## IR

  defp nest(tokens, source, opening, escape), do: nest(tokens, source, opening, escape, [])

  defp nest([], _source, nil, _escape, acc), do: {:ok, Enum.reverse(acc), [], nil}

  defp nest([], source, {name, offset}, _escape, _acc),
    do: {:error, ParseError.new("Section #{name} isn't closed", source, offset)}

  defp nest([{:text, text} | rest], source, opening, escape, acc),
    do: nest(rest, source, opening, escape, [{:text, text} | acc])

  defp nest([{:tag, kind, name, offset, extra} | rest], source, opening, escape, acc) do
    case kind do
      :var ->
        output = {:output, ir_path(name), escape and extra}
        nest(rest, source, opening, escape, [{:at, location(source, offset), output} | acc])

      :partial ->
        partial = {:partial, partial_name(name), extra || ""}
        nest(rest, source, opening, escape, [{:at, location(source, offset), partial} | acc])

      kind when kind in [:comment, :delimiters] ->
        nest(rest, source, opening, escape, acc)

      kind when kind in [:section, :inverted, :parent, :block] ->
        with {:ok, children, rest, close_offset} <- nest(rest, source, {name, offset}, escape) do
          loc = location(source, offset)

          {instruction, loc} =
            nested(kind, name, children, loc, source, extra, close_offset, escape)

          nest(rest, source, opening, escape, [{:at, loc, instruction} | acc])
        end

      kind when kind in [:close, :inheritance_close] ->
        case opening do
          {^name, _offset} ->
            {:ok, Enum.reverse(acc), rest, {offset, extra == true}}

          {open, _offset} ->
            {:error, ParseError.new("Section #{open} is closed by #{name}", source, offset)}

          nil ->
            {:error, ParseError.new("Section #{name} closes but isn't open", source, offset)}
        end
    end
  end

  defp partial_name("*" <> name), do: ir_path(String.trim(name))
  defp partial_name(name), do: name

  defp nested(
         :section,
         name,
         body,
         loc,
         source,
         {next, open, close, _indent},
         {stop, _standalone?},
         escape
       ) do
    raw = binary_part(source, next, stop - next)

    {{:section, ir_path(name), false, body},
     Map.put(loc, :mustache_section, {raw, open, close, escape})}
  end

  defp nested(:inverted, name, body, loc, _source, _extra, _stop, _escape),
    do: {{:section, ir_path(name), true, body}, loc}

  defp nested(
         :block,
         name,
         body,
         loc,
         source,
         {next, open, close, padding},
         {stop, standalone_close?},
         escape
       ) do
    {indent, newline?} = if padding == "", do: {"", false}, else: padding
    raw = binary_part(source, next, stop - next)
    raw = if padding == "", do: raw, else: Regex.replace(~r/\A[ \t]*\r?\n/, raw, "")
    raw = if standalone_close?, do: Regex.replace(~r/(?<=\n)[ \t]+\z/, raw, ""), else: raw

    metadata = %{
      source: raw,
      open: open,
      close: close,
      indent: indent,
      newline?: newline?,
      escape: escape
    }

    {{:mustache_block, name, body, metadata}, loc}
  end

  defp nested(:parent, name, body, loc, _source, {_next, _open, _close, indent}, _stop, _escape) do
    overrides =
      for {:at, _, {:mustache_block, key, content, metadata}} <- body,
          into: %{},
          do: {key, {content, metadata}}

    {{:mustache_parent, partial_name(name), overrides, indent}, loc}
  end
end
