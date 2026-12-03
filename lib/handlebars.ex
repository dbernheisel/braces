defmodule Handlebars do
  @moduledoc """
  Handlebars templates in Elixir: a parser ported from Handlebars.js's
  [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser), a printer back to
  source (`to_string/1`), the `~HANDLEBARS` sigil (`Handlebars.Sigil`), and converters to
  Liquid (`to_liquid/1`) and, when [Solid](https://hex.pm/packages/solid) is installed, from
  Liquid (`from_liquid/2`, explained in `Handlebars.Liquid`).

  The parser gives the same AST as handlebars-parser, as `Handlebars.AST` structs, with each
  node's `loc` (`line` from 1, `column` from 0, in UTF-16 code units as Handlebars.js counts). `parse/2` applies Handlebars' whitespace
  control: `~` strips, and block, comment and partial tags alone on a line take the line
  with them. `parse_without_processing/1` leaves the text as written.
  """

  import Kernel, except: [to_string: 1]

  alias Handlebars.{AST, Parser, Renderer, RenderError, SafeString, Source, Template}
  alias Handlebars.WhitespaceControl

  @doc """
  Parses a Handlebars template into its AST, after whitespace control.

  Pass `ignore_standalone: true` to keep the lines around block, comment and partial tags
  alone on their line, as Handlebars.js's `ignoreStandalone` does.

      iex> {:ok, ast} = Handlebars.parse("Hi {{name}}")
      iex> [%Handlebars.AST.ContentStatement{value: "Hi "}, %Handlebars.AST.MustacheStatement{}] = ast.body

      iex> {:error, error} = Handlebars.parse("{{#if a}}{{/each}}")
      iex> error.description
      "if doesn't match each - 1:3"
      iex> error.message
      "if doesn't match each - 1:3\\n\\n    {{#if a}}{{/each}}\\n       ^"
  """
  def parse(source, opts \\ []) when is_binary(source) do
    with {:ok, program} <- Parser.parse(source) do
      {:ok, WhitespaceControl.process(program, opts)}
    end
  end

  @doc """
  Like `parse/2`, raising `Handlebars.ParseError` when the template doesn't parse.
  """
  def parse!(source, opts \\ []) do
    case parse(source, opts) do
      {:ok, program} -> program
      {:error, error} -> raise error
    end
  end

  @doc """
  Parses a Handlebars template into its AST with no whitespace control: each
  `Handlebars.AST.ContentStatement`'s `value` is the text as written.
  """
  def parse_without_processing(source) when is_binary(source), do: Parser.parse(source)

  @doc """
  Parses a template for `render/3`: a `Handlebars.Template` with its source and AST. Takes the
  options of `parse/2`. A `~HANDLEBARS` template (`Handlebars.Sigil`) is the same struct,
  parsed and compiled into Elixir code when your module compiles.

      iex> {:ok, template} = Handlebars.compile("Hi {{name}}")
      iex> Handlebars.render_to_string(template, %{"name" => "Ana"})
      {:ok, "Hi Ana"}
  """
  def compile(source, opts \\ []) when is_binary(source) do
    with {:ok, ast} <- parse(source, opts), do: {:ok, %Template{source: source, ast: ast}}
  end

  @doc """
  Like `compile/2`, raising `Handlebars.ParseError` when the template doesn't parse.
  """
  def compile!(source, opts \\ []) do
    case compile(source, opts) do
      {:ok, template} -> template
      {:error, error} -> raise error
    end
  end

  @doc """
  Renders a template with `data`, as Handlebars.js 4.7.10 renders it, to iodata.

  Takes a `Handlebars.Template`, from `compile/2` or `~HANDLEBARS`, or an AST from `parse/2`.
  A template from `compile/2`, or an AST, is read as it renders: nothing is compiled to code and
  no atoms are created. A `~HANDLEBARS` template runs the code compiled from it, which renders
  the same.

  Values are looked up and written as Handlebars.js does:

    * a path looks up each key in maps, then in struct fields; a key is tried as a string
      first, then as an atom that already exists, so decoded JSON and atom-keyed maps both
      work. Lists have `length` and indexes (`items.[0]`), and strings have `length`;
    * a list of `{key, value}` tuples with string keys, as `decode_json/1` gives, is an object
      whose keys keep their order;
    * `false`, `nil`, `""`, `0` and `[]` are false in `#if` and `#unless` (`includeZero=true`
      counts `0` as true), and all but `0` are empty in `#with`;
    * numbers, `true` and `false` are written as JavaScript writes them, lists as their
      elements joined with commas, and maps and objects as `[object Object]`. Structs that
      implement `String.Chars`, such as `Date`, are written with it;
    * `{{value}}` escapes `&<>"'` `` ` `` and `=` as Handlebars.js does. `{{{value}}}`,
      `{{&value}}` and values made with `safe/1`, or `{:safe, iodata}` tuples, aren't escaped.

  The built-in helpers are those of Handlebars.js: `if`, `unless`, `each`, `with`, `lookup` and
  `log` (to `Logger`), with `{{else}}` and `{{else if}}`. `#each` over an object walks keys that
  are array indexes in numeric order, as JavaScript does, then the others in the list's order,
  or sorted in a map, since Elixir maps don't keep the order keys were added in. Partials,
  decorators and other helpers are `RenderError`s.

  Options:

    * `strict: true` makes a missing value an error, as Handlebars.js's `strict` option does;
    * `no_escape: true` writes `{{value}}` without escaping;
    * `data: %{...}` adds `@` variables, as Handlebars.js's `data` runtime option does.

  Returns `{:error, %Handlebars.RenderError{}}` with the line and column of what failed.

      iex> template = Handlebars.compile!("{{#each items}}<li>{{name}}</li>{{else}}None{{/each}}")
      iex> {:ok, iodata} = Handlebars.render(template, %{"items" => [%{"name" => "Tea & cake"}]})
      iex> IO.iodata_to_binary(iodata)
      "<li>Tea &amp; cake</li>"

      iex> {:error, error} = Handlebars.render(Handlebars.compile!("Hi {{name}}"), %{}, strict: true)
      iex> error.message
      ~s("name" not defined in [object Object] - 1:5\\n\\n    Hi {{name}}\\n         ^)
  """
  def render(template, data, opts \\ [])

  def render(%Template{render: render, source: source, ast: ast}, data, opts) do
    if compiled?(render),
      do: __render__(render, source, data, opts),
      else: __render__(ast, source, data, opts)
  end

  def render(%AST.Program{} = ast, data, opts), do: __render__(ast, nil, data, opts)

  defp compiled?(nil), do: false

  defp compiled?(render) do
    case Function.info(render, :type) do
      {:type, :external} ->
        {:module, module} = Function.info(render, :module)
        {:name, name} = Function.info(render, :name)

        function_exported?(module, name, 2) or
          (Code.ensure_loaded?(module) and function_exported?(module, name, 2))

      {:type, :local} ->
        true
    end
  end

  @doc false
  def __render__(template, source, data, opts) do
    opts = Keyword.validate!(opts, strict: false, no_escape: false, data: nil)

    case Renderer.render(template, data, opts) do
      {:ok, iodata} ->
        {:ok, iodata}

      {:error, description, loc} ->
        {:error, RenderError.exception(description: description, loc: loc, source: source)}
    end
  end

  @doc """
  Like `render/3`, raising `Handlebars.RenderError` when the template can't be rendered.
  """
  def render!(template, data, opts \\ []) do
    case render(template, data, opts) do
      {:ok, iodata} -> iodata
      {:error, error} -> raise error
    end
  end

  @doc """
  Like `render/3`, giving a string.
  """
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

  @doc """
  Decodes JSON for `render/3`, keeping each object's keys in the order they're written, which
  Elixir maps don't keep. An object is a list of `{key, value}` tuples, which `render/3` reads
  as an object, so `#each` walks it as Handlebars.js does. A key written twice keeps its first
  place and its last value, as `JSON.parse` does. An empty object is `%{}`, since `[]` is an
  empty array. Errors are those of `JSON.decode/1`.

      iex> Handlebars.decode_json(~s({"b": 1, "a": {"c": [true, null]}, "e": {}, "b": 2}))
      {:ok, [{"b", 2}, {"a", [{"c", [true, nil]}]}, {"e", %{}}]}

      iex> Handlebars.decode_json(~s({"a": 1}x))
      {:error, {:invalid_byte, 8, ?x}}
  """
  def decode_json(json) when is_binary(json) do
    case JSON.decode(json, :ok, object_finish: &object_finish/2) do
      {decoded, :ok, rest} ->
        if json_whitespace?(rest),
          do: {:ok, decoded},
          else: {:error, {:invalid_byte, byte_size(json) - byte_size(rest), :binary.at(rest, 0)}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp json_whitespace?(<<char, rest::binary>>) when char in ~c" \t\n\r",
    do: json_whitespace?(rest)

  defp json_whitespace?(rest), do: rest == ""

  defp object_finish([], old_acc), do: {%{}, old_acc}

  defp object_finish(reversed_pairs, old_acc) do
    pairs = Enum.reverse(reversed_pairs)
    values = Map.new(pairs)

    pairs =
      if map_size(values) == length(pairs),
        do: pairs,
        else: for({key, _value} <- pairs, uniq: true, do: {key, Map.fetch!(values, key)})

    {pairs, old_acc}
  end

  @doc """
  Imports `embed_templates/2` and the `~HANDLEBARS` sigil (`Handlebars.Sigil`).

      defmodule MyApp.Emails do
        use Handlebars

        embed_templates "emails/*.hbs"
      end
  """
  defmacro __using__(opts) do
    Keyword.validate!(opts, [])

    quote do
      import Handlebars, only: [embed_templates: 1, embed_templates: 2]
      import Handlebars.Sigil
      Module.register_attribute(__MODULE__, :handlebars_embeds, accumulate: true)
      @before_compile Handlebars
    end
  end

  @doc """
  Compiles each Handlebars file that matches `pattern` into a function of your module, named
  after the file up to its first dot: `emails/welcome.hbs` becomes `welcome(data, opts \\\\ [])`,
  which renders it to iodata as `render!/3` does, running code compiled from the template as
  `~HANDLEBARS` does, so what can't be rendered raises a `Handlebars.RenderError`. It renders in
  strict mode unless you pass `strict: false`: a missing value is an error. It takes the other
  options of `render/3` too. This is the signature of the functions Phoenix's `embed_templates`
  defines. Call it after `use Handlebars`.

  `pattern` is a wildcard (`Path.wildcard/1`) relative to the directory of the module's file, or
  to `:root`, itself relative to that directory. Each file is an `@external_resource`, so editing
  one recompiles the module, as does adding or removing a file that matches the pattern.

  A file that doesn't parse, or that can't render whatever its data, raises a `CompileError` at
  its line in the file, with the line and a caret under the error.
  """
  defmacro embed_templates(pattern, opts \\ []) do
    unless is_binary(pattern), do: raise(ArgumentError, "embed_templates takes a string pattern")
    opts = Keyword.validate!(opts, [:root])
    dir = Path.dirname(__CALLER__.file)
    root = Path.expand(opts[:root] || ".", dir)
    paths = root |> Path.join(pattern) |> Path.expand() |> Path.wildcard() |> Enum.sort()
    templates = Enum.map(paths, &{template_name(&1), &1})

    templates
    |> Enum.frequencies_by(&elem(&1, 0))
    |> Enum.each(fn
      {name, 1} ->
        name

      {name, _count} ->
        raise ArgumentError, "embed_templates: more than one file is named #{name}"
    end)

    functions = Enum.map(templates, fn {name, path} -> embed_template(name, path) end)

    quote do
      @handlebars_embeds {unquote(root), unquote(pattern), unquote(:erlang.md5(paths))}
      unquote_splicing(functions)
    end
  end

  defp template_name(path) do
    name = path |> Path.basename() |> String.split(".") |> hd()

    if name =~ ~r/\A[a-z_][a-zA-Z0-9_]*\z/,
      do: String.to_atom(name),
      else: raise(ArgumentError, "embed_templates: #{path} doesn't name a function")
  end

  defp embed_template(name, path) do
    source = File.read!(path)
    {_ast, {args, body}} = Handlebars.Compiler.compile!(source, path, & &1)
    render = :"__handlebars_#{name}__"

    quote do
      @external_resource unquote(path)
      @doc """
      Renders `#{unquote(Path.basename(path))}` with `data` to iodata, in strict mode unless
      `opts` has `strict: false`. Raises `Handlebars.RenderError`. See `Handlebars.embed_templates/2`.
      """
      def unquote(name)(data, opts \\ []) do
        template = &(unquote(Macro.var(render, nil)) / 2)
        opts = Keyword.put_new(opts, :strict, true)

        case Handlebars.__render__(template, unquote(source), data, opts) do
          {:ok, iodata} -> iodata
          {:error, error} -> raise error
        end
      end

      defp unquote(render)(unquote_splicing(args)), do: unquote(body)
    end
  end

  @doc false
  defmacro __before_compile__(env) do
    embeds = Module.get_attribute(env.module, :handlebars_embeds)

    if embeds != [] do
      quote do
        @doc false
        def __mix_recompile__? do
          Enum.any?(unquote(Macro.escape(embeds)), fn {root, pattern, hash} ->
            paths = root |> Path.join(pattern) |> Path.expand() |> Path.wildcard() |> Enum.sort()
            :erlang.md5(paths) != hash
          end)
        end
      end
    end
  end

  @doc """
  Marks text as safe, so `render/3` writes it without escaping, even in `{{value}}`.

      iex> template = Handlebars.compile!("{{link}}")
      iex> Handlebars.render_to_string(template, %{link: Handlebars.safe(~s(<a href="/">Home</a>))})
      {:ok, ~s(<a href="/">Home</a>)}
  """
  def safe(iodata), do: %SafeString{value: iodata}

  @doc """
  Prints an AST as Handlebars source.

  The text is printed as it is in the AST, so print what `parse_without_processing/1` gives, or
  an AST you built: printing what `parse/2` gives and parsing the result would apply whitespace
  control twice. Raises `ArgumentError` for an AST that no source parses to, such as text
  ending in `{` right before a tag.

      iex> Handlebars.to_string(Handlebars.parse!("{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"))
      "{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"
  """
  def to_string(%Handlebars.AST.Program{} = program), do: Source.print(program)

  @doc """
  Converts a Handlebars AST, as `parse/2` gives it, to a Liquid template that Solid renders as
  Handlebars.js renders the Handlebars. It covers templates without custom helpers: variables,
  paths, `#if`, `#unless`, `#each` and `#with` with `{{else}}`, and `@index`, `@first`, `@last`
  and `@key` in `#each`. Anything else, such as helpers, partials or `{{^…}}`, is a
  `Handlebars.ConversionError` with its line and column.

  Values are written as JavaScript writes them, and HTML-escaped as Handlebars escapes them.
  The data has to be what JSON gives, with lists for `#each`. See the README for the few
  values that render differently.

  When Solid is installed, the Liquid is checked with `Solid.parse/2` before it's returned.

      iex> {:ok, liquid} = Handlebars.to_liquid(Handlebars.parse!("{{#each items}}{{@index}}: {{{name}}} {{/each}}"))
      iex> liquid
      ~s({% for __each_1 in items %}{{ forloop.index0 | join: "," | escape | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;" }}: {{ __each_1.name | join: "," }} {% endfor %})

      iex> {:error, error} = Handlebars.to_liquid(Handlebars.parse!("Hi\\n{{> footer}}"))
      iex> error.message
      "Partials aren't supported on line 2, column 0"
  """
  def to_liquid(%Handlebars.AST.Program{} = program) do
    with {:ok, liquid} <- Handlebars.ToLiquid.convert(program),
         :ok <- check_liquid(liquid) do
      {:ok, liquid}
    end
  end

  if Code.ensure_loaded?(Solid) do
    defp check_liquid(liquid) do
      case Solid.parse(liquid) do
        {:ok, _template} ->
          :ok

        {:error, error} ->
          description = "Solid can't parse the Liquid: " <> Exception.message(error)
          {:error, Handlebars.ConversionError.exception(description: description, loc: nil)}
      end
    end
  else
    defp check_liquid(_liquid), do: :ok
  end

  @doc """
  Like `to_liquid/1`, raising `Handlebars.ConversionError` when the template can't be converted.
  """
  def to_liquid!(program) do
    case to_liquid(program) do
      {:ok, liquid} -> liquid
      {:error, error} -> raise error
    end
  end

  if Code.ensure_loaded?(Solid) do
    @doc """
    Converts a Liquid template to Handlebars: a `Handlebars.Liquid.Conversion` with the
    Handlebars AST, its source, and the values template that computes its variables. Solid
    parses the Liquid, so this is only defined when Solid is installed. See `Handlebars.Liquid`
    for how it converts.

    Returns a `Handlebars.Liquid.Error` with the line and column of the first thing that can't be
    converted: a syntax error or unknown tag, as Solid reports it, a filter Solid doesn't have,
    or `render`.

    ## Options

      * `:filters` - names of custom filters your Solid renderer knows, on top of Solid's
        standard filters.

    ## Examples

        iex> {:ok, conversion} = Handlebars.from_liquid("{% if vip %}Welcome back{% else %}Hello{% endif %}")
        iex> conversion.handlebars
        "{{#if if_vip}}Welcome back{{else}}Hello{{/if}}"
        iex> [%Handlebars.AST.BlockStatement{path: %{original: "if"}}] = conversion.ast.body

        iex> {:error, error} = Handlebars.from_liquid("Hi\\n{{ name | shout }}")
        iex> {error.description, error.line, error.column}
        {"Unknown filter 'shout'", 2, 11}
        iex> error.message
        "Unknown filter 'shout' on line 2, column 11\\n\\n    {{ name | shout }}\\n              ^"
    """
    def from_liquid(liquid, opts \\ []) when is_binary(liquid),
      do: Handlebars.Liquid.convert(liquid, opts)

    @doc """
    Like `from_liquid/2`, raising `Handlebars.Liquid.Error` when the template can't be converted.
    """
    def from_liquid!(liquid, opts \\ []) do
      case from_liquid(liquid, opts) do
        {:ok, conversion} -> conversion
        {:error, error} -> raise error
      end
    end
  end
end
