defmodule Braces.Handlebars do
  @moduledoc """
  Handlebars templates in Elixir, rendered as Handlebars.js 4.7.10 renders them.

      iex> template = Braces.Handlebars.compile!("Hi {{name}}!")
      iex> Braces.Handlebars.render_to_string(template, %{name: "Ada & Co"})
      {:ok, "Hi Ada &amp; Co!"}

    * **Rendering**: `compile/2` parses a template once, and `render/3` renders it with your
      data, helpers and partials. See [Rendering templates](rendering.md) and
      [Helpers and partials](helpers-and-partials.md).
    * **Compiled templates**: `use Braces.Handlebars` with `embed_templates/2` or `~HBS`
      compiles templates into your module, as HEEx compiles `~H`. See
      [Compiled templates](compiled-templates.md).
    * **Parsing**: `parse/2` gives the same AST as Handlebars.js's
      [handlebars-parser](https://github.com/handlebars-lang/handlebars-parser), as
      `Braces.Handlebars.AST` structs, and `to_string/1` prints it back. See
      [Parser and AST](parser.md).
    * **Liquid**: `to_liquid/1` converts to Liquid, and, when
      [Solid](https://hex.pm/packages/solid) is installed, `from_liquid/2` converts from it.
      See [Liquid to Handlebars](liquid-to-handlebars.md).

  For Phoenix and Swoosh, see the [Phoenix](phoenix.md) and [Swoosh](swoosh.md) guides.
  """

  import Kernel, except: [to_string: 1]

  alias Braces.Handlebars.{
    AST,
    Compiler,
    Parser,
    Renderer,
    RenderError,
    SafeString,
    Source,
    Template
  }

  alias Braces.Handlebars.WhitespaceControl

  @doc group: "Parsing"
  @doc """
  Parses a Handlebars template into its AST, after whitespace control.

  Pass `ignore_standalone: true` to keep the lines around block, comment and partial tags
  alone on their line, as Handlebars.js's `ignoreStandalone` does.

      iex> {:ok, ast} = Braces.Handlebars.parse("Hi {{name}}")
      iex> [%Braces.Handlebars.AST.ContentStatement{value: "Hi "}, %Braces.Handlebars.AST.MustacheStatement{}] = ast.body

      iex> {:error, error} = Braces.Handlebars.parse("{{#if a}}{{/each}}")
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

  @doc group: "Parsing"
  @doc """
  Like `parse/2`, raising `Braces.Handlebars.ParseError` when the template doesn't parse.
  """
  def parse!(source, opts \\ []) do
    case parse(source, opts) do
      {:ok, program} -> program
      {:error, error} -> raise error
    end
  end

  @doc group: "Parsing"
  @doc """
  Parses a Handlebars template into its AST with no whitespace control: each
  `Braces.Handlebars.AST.ContentStatement`'s `value` is the text as written.
  """
  def parse_without_processing(source) when is_binary(source), do: Parser.parse(source)

  @doc group: "Rendering"
  @doc """
  Parses a template for `render/3`: a `Braces.Handlebars.Template` with its source and AST. Takes the
  options of `parse/2`. A `~HBS` template (`Braces.Handlebars.Sigil`) is the same struct,
  parsed and compiled into Elixir code when your module compiles.

      iex> {:ok, template} = Braces.Handlebars.compile("Hi {{name}}")
      iex> Braces.Handlebars.render_to_string(template, %{"name" => "Ana"})
      {:ok, "Hi Ana"}
  """
  def compile(source, opts \\ []) when is_binary(source) do
    with {:ok, ast} <- parse(source, opts), do: {:ok, %Template{source: source, ast: ast}}
  end

  @doc group: "Rendering"
  @doc """
  Like `compile/2`, raising `Braces.Handlebars.ParseError` when the template doesn't parse.
  """
  def compile!(source, opts \\ []) do
    case compile(source, opts) do
      {:ok, template} -> template
      {:error, error} -> raise error
    end
  end

  @doc group: "Rendering"
  @doc """
  Renders a template with `data`, as Handlebars.js 4.7.10 renders it, to iodata.

  Takes a `Braces.Handlebars.Template`, from `compile/2` or `~HBS`, or an AST from `parse/2`.
  A template from `compile/2`, or an AST, is read as it renders: nothing is compiled to code and
  no atoms are created. A `~HBS` template runs the code compiled from it, which renders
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
  or sorted in a map, since Elixir maps don't keep the order keys were added in. Helpers and
  partials that aren't given, and decorators other than `{{#*inline}}`, are `RenderError`s.

  Options:

    * `strict: true` makes a missing value an error, as Handlebars.js's `strict` option does;
    * `no_escape: true` writes `{{value}}` without escaping;
    * `data: %{...}` adds `@` variables, as Handlebars.js's `data` runtime option does;
    * `helpers:` adds helpers: a module that uses `Braces.Handlebars.Helpers`, a map of names to
      functions, or a list of them (see `Braces.Handlebars.Helpers`);
    * `partials: %{name => partial}` adds partials, each a `Braces.Handlebars.Template` from
      `~HBS` or `compile/2`, so it's checked before it renders. An AST or source text is
      taken too, but source is only parsed when a render calls it. `{{#*inline}}` partials take
      the place of these in their block.

  A `~HBS` template takes its helpers and partials from its module's `use Braces.Handlebars`
  instead, and raises `ArgumentError` when given `helpers:` or `partials:`.

      iex> template = Braces.Handlebars.compile!("{{> greeting}} {{shout name}}")
      iex> Braces.Handlebars.render_to_string(template, %{"name" => "ada"},
      ...>   partials: %{"greeting" => Braces.Handlebars.compile!("Hi")},
      ...>   helpers: %{"shout" => fn text, _options -> String.upcase(text) end}
      ...> )
      {:ok, "Hi ADA"}

  Returns `{:error, %Braces.Handlebars.RenderError{}}` with the line and column of what failed.

      iex> template = Braces.Handlebars.compile!("{{#each items}}<li>{{name}}</li>{{else}}None{{/each}}")
      iex> {:ok, iodata} = Braces.Handlebars.render(template, %{"items" => [%{"name" => "Tea & cake"}]})
      iex> IO.iodata_to_binary(iodata)
      "<li>Tea &amp; cake</li>"

      iex> {:error, error} = Braces.Handlebars.render(Braces.Handlebars.compile!("Hi {{name}}"), %{}, strict: true)
      iex> error.message
      ~s("name" not defined in data - 1:5\\n\\n    Hi {{name}}\\n         ^)
  """
  def render(template, data, opts \\ [])

  def render(%Template{render: render, source: source, ast: ast}, data, opts) do
    if render, do: no_module_options!(opts)

    if compiled?(render),
      do: __render__(render, source, data, opts),
      else: __render__(ast, source, data, opts ++ compiling_module_options(render))
  end

  def render(%AST.Program{} = ast, data, opts), do: __render__(ast, nil, data, opts)

  defp compiling_module_options(nil), do: []

  defp compiling_module_options(render) do
    with {:type, :external} <- Function.info(render, :type),
         {:module, module} <- Function.info(render, :module),
         true <- Module.open?(module),
         true <- Module.has_attribute?(module, :braces_render_options) do
      Module.get_attribute(module, :braces_render_options)
    else
      _not_compiling -> []
    end
  end

  @doc false
  # Whether a template renders with code compiled from it, which takes no helpers or partials.
  def __compiled__?(%Template{render: render}), do: compiled?(render)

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
    opts =
      Keyword.validate!(opts,
        strict: false,
        no_escape: false,
        data: nil,
        helpers: nil,
        partials: nil
      )

    if is_function(template), do: no_module_options!(opts)

    case Renderer.render(template, data, [source: source] ++ opts) do
      {:ok, iodata} ->
        {:ok, iodata}

      {:error, description, loc, {partial, source}} ->
        {:error,
         RenderError.exception(
           description: description,
           loc: loc,
           source: source,
           partial: partial
         )}
    end
  end

  defp no_module_options!(opts) do
    if opts[:helpers] || opts[:partials] do
      raise ArgumentError,
            "a compiled template takes its helpers and partials from `use Braces.Handlebars`, " <>
              "not from render options"
    end
  end

  @doc group: "Rendering"
  @doc """
  Like `render/3`, raising `Braces.Handlebars.RenderError` when the template can't be rendered.
  """
  def render!(template, data, opts \\ []) do
    case render(template, data, opts) do
      {:ok, iodata} -> iodata
      {:error, error} -> raise error
    end
  end

  @doc group: "Rendering"
  @doc """
  Like `render/3`, giving a string.
  """
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

  @doc group: "Rendering"
  @doc """
  Decodes JSON for `render/3`, keeping each object's keys in the order they're written, which
  Elixir maps don't keep. An object is a list of `{key, value}` tuples, which `render/3` reads
  as an object, so `#each` walks it as Handlebars.js does. A key written twice keeps its first
  place and its last value, as `JSON.parse` does. An empty object is `%{}`, since `[]` is an
  empty array. Errors are those of `JSON.decode/1`.

      iex> Braces.Handlebars.decode_json(~s({"b": 1, "a": {"c": [true, null]}, "e": {}, "b": 2}))
      {:ok, [{"b", 2}, {"a", [{"c", [true, nil]}]}, {"e", %{}}]}

      iex> Braces.Handlebars.decode_json(~s({"a": 1}x))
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

  @doc group: "Compiled templates"
  @doc """
  The `~HBS` sigil, described in `Braces.Handlebars.Sigil`. Import it with
  `import Braces.Handlebars, only: :sigils`; `use Braces.Handlebars` imports it too.
  """
  defmacro sigil_HBS(source, modifiers) do
    quote do
      require Braces.Handlebars.Sigil
      Braces.Handlebars.Sigil.sigil_HBS(unquote(source), unquote(modifiers))
    end
  end

  @doc group: "Compiled templates"
  @doc """
  Imports `embed_templates/2` and the `~HBS` sigil (`Braces.Handlebars.Sigil`), and gives the
  module's templates their helpers and partials.

      defmodule MyApp.Emails do
        use Braces.Handlebars, helpers: MyApp.EmailHelpers, partials: "emails/partials/*.hbs"

        embed_templates "emails/*.hbs"
      end

    * `helpers:` a module that uses `Braces.Handlebars.Helpers`, or a list of them; later ones win.
    * `partials:` a wildcard (`Path.wildcard/1`) of partial files, relative to the directory of
      the module's file. Each is a partial named after its file up to the first dot:
      `emails/partials/footer.hbs` is `{{> footer}}`. Each is compiled into the module, as
      `embed_templates` compiles templates, and is an `@external_resource`.

  The module's `embed_templates` and `~HBS` templates render with these helpers and
  partials, and only these: `render/3` raises `ArgumentError` when given `helpers:` or
  `partials:` for them. So a template that calls a helper that isn't one of them, or one of
  them with a number of arguments it can't take, or a partial by a name that isn't one of them
  nor one of its `{{#*inline}}` partials, is a `CompileError`. A partial file may call a partial
  by the name of an `{{#*inline}}` partial that a template of the module defines, as a layout
  does with the partials that templates define in its partial block. `{{> (name)}}`, whose
  name is only known as it renders, is a `RenderError` when there's no such partial, and so is
  `helperMissing` or `blockHelperMissing` in place of a missing helper, as in Handlebars.js.
  """
  defmacro __using__(opts) do
    opts = Keyword.validate!(opts, [:helpers, :partials])
    module = __CALLER__.module
    helper_modules = opts[:helpers] |> List.wrap() |> Enum.map(&Macro.expand(&1, __CALLER__))
    Enum.each(helper_modules, &Code.ensure_compiled!/1)
    helpers = Renderer.helpers(helper_modules)
    {partials, partial_embeds} = partial_files(opts[:partials], __CALLER__)
    names = Enum.map(partials, &elem(&1, 0))

    module_env =
      if helper_modules != [] or partials != [],
        do: {Macro.escape(helpers), quote(do: unquote(module).__handlebars_partials__())}

    Module.put_attribute(module, :braces_env, Compiler.env(helpers, names, module_env))

    Module.put_attribute(module, :braces_render_options,
      helpers: helper_modules,
      partials: Map.new(partials, fn {name, _path, source} -> {name, source} end)
    )

    Module.register_attribute(module, :braces_inline_names, accumulate: true)
    Module.register_attribute(module, :braces_partial_refs, accumulate: true)
    partial_env = Compiler.env(helpers, :any)
    functions = Enum.map(partials, &partial_function(&1, names, partial_env, module))
    requires = for helper <- helper_modules, do: quote(do: require(unquote(helper)))

    quote do
      import Braces.Handlebars, only: [embed_templates: 1, embed_templates: 2]
      import Braces.Handlebars.Sigil
      unquote_splicing(requires)
      Module.register_attribute(__MODULE__, :braces_embeds, accumulate: true)
      @before_compile Braces.Handlebars
      unquote_splicing(
        for embed <- partial_embeds,
            do: quote(do: @braces_embeds(unquote(Macro.escape(embed))))
      )

      unquote_splicing(functions)

      @doc false
      def __handlebars_partials__ do
        unquote({:%{}, [], Enum.map(partials, &partial_entry(&1, module))})
      end
    end
  end

  defp partial_files(nil, _caller), do: {[], []}

  defp partial_files(pattern, caller) when is_binary(pattern) do
    root = Path.dirname(caller.file)
    paths = embedded_paths(root, pattern)

    partials =
      for path <- paths,
          do: {path |> Path.basename() |> String.split(".") |> hd(), path, File.read!(path)}

    unique_names!(partials, "partials")
    {partials, [{root, pattern, :erlang.md5(paths)}]}
  end

  defp partial_files(_pattern, _caller),
    do: raise(ArgumentError, "use Braces.Handlebars takes partials: as a string pattern")

  defp partial_function({name, path, source}, names, env, module) do
    {ast, {args, body}} = Compiler.compile!(source, path, & &1, env)

    for {partial, loc} <- Compiler.unknown_partials(ast, names),
        do: Module.put_attribute(module, :braces_partial_refs, {partial, loc, path, source})

    register_inline_names(module, ast)

    quote do
      @external_resource unquote(path)
      @doc false
      def unquote(partial_function_name(name))(unquote_splicing(args)), do: unquote(body)
    end
  end

  defp partial_entry({name, _path, source}, module) do
    function = partial_function_name(name)
    render = quote(do: &(unquote(module).unquote(function) / 2))
    {name, quote(do: {:template, unquote(render), {unquote(name), unquote(source)}})}
  end

  defp partial_function_name(name), do: :"__handlebars_partial_#{name}__"

  @doc false
  def __env__(module) do
    if module && Module.open?(module) && Module.has_attribute?(module, :braces_env),
      do: Module.get_attribute(module, :braces_env),
      else: Compiler.env()
  end

  @doc false
  def register_inline_names(module, ast) do
    if module && Module.open?(module) && Module.has_attribute?(module, :braces_inline_names) do
      for name <- Compiler.inline_names(ast),
          do: Module.put_attribute(module, :braces_inline_names, name)
    end
  end

  @doc group: "Compiled templates"
  @doc """
  Compiles each Handlebars file that matches `pattern` into a function of your module, named
  after the file up to its first dot: `emails/welcome.hbs` becomes `welcome(data, opts \\\\ [])`,
  which renders it to iodata as `render!/3` does, running code compiled from the template as
  `~HBS` does, so what can't be rendered raises a `Braces.Handlebars.RenderError`. It renders in
  strict mode unless you pass `strict: false`: a missing value is an error. It takes the other
  options of `render/3` too. This is the signature of the functions Phoenix's `embed_templates`
  defines. Call it after `use Braces.Handlebars`.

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
    paths = embedded_paths(root, pattern)
    templates = Enum.map(paths, &{template_name(&1), &1})
    unique_names!(templates, "embed_templates")
    env = __env__(__CALLER__.module)

    functions =
      Enum.map(templates, fn {name, path} -> embed_template(name, path, env, __CALLER__) end)

    quote do
      @braces_embeds {unquote(root), unquote(pattern), unquote(:erlang.md5(paths))}
      unquote_splicing(functions)
    end
  end

  defp embedded_paths(root, pattern),
    do: root |> Path.join(pattern) |> Path.expand() |> Path.wildcard() |> Enum.sort()

  defp unique_names!(files, what) do
    files
    |> Enum.frequencies_by(&elem(&1, 0))
    |> Enum.each(fn
      {_name, 1} -> :ok
      {name, _count} -> raise ArgumentError, "#{what}: more than one file is named #{name}"
    end)
  end

  defp template_name(path) do
    name = path |> Path.basename() |> String.split(".") |> hd()

    if name =~ ~r/\A[a-z_][a-zA-Z0-9_]*\z/,
      do: String.to_atom(name),
      else: raise(ArgumentError, "embed_templates: #{path} doesn't name a function")
  end

  defp embed_template(name, path, env, caller) do
    source = File.read!(path)
    {ast, {args, body}} = Compiler.compile!(source, path, & &1, env)
    register_inline_names(caller.module, ast)
    render = :"__handlebars_#{name}__"

    quote do
      @external_resource unquote(path)
      @doc """
      Renders `#{unquote(Path.basename(path))}` with `data` to iodata, in strict mode unless
      `opts` has `strict: false`. Raises `Braces.Handlebars.RenderError`. See `Braces.Handlebars.embed_templates/2`.
      """
      def unquote(name)(data, opts \\ []) do
        template = &(unquote(Macro.var(render, nil)) / 2)
        opts = Keyword.put_new(opts, :strict, true)

        case Braces.Handlebars.__render__(template, unquote(source), data, opts) do
          {:ok, iodata} -> iodata
          {:error, error} -> raise error
        end
      end

      defp unquote(render)(unquote_splicing(args)), do: unquote(body)
    end
  end

  @doc false
  defmacro __before_compile__(env) do
    check_partial_refs!(env.module)
    embeds = Module.get_attribute(env.module, :braces_embeds)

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

  defp check_partial_refs!(module) do
    inline_names = Module.get_attribute(module, :braces_inline_names)

    for {name, loc, path, source} <- Module.get_attribute(module, :braces_partial_refs),
        name not in inline_names do
      Compiler.compile_error!(source, "The partial #{name} could not be found", loc, path, & &1)
    end
  end

  @doc group: "Escaping"
  @doc """
  Marks text as safe, so `render/3` writes it without escaping, even in `{{value}}`.

      iex> template = Braces.Handlebars.compile!("{{link}}")
      iex> Braces.Handlebars.render_to_string(template, %{link: Braces.Handlebars.safe(~s(<a href="/">Home</a>))})
      {:ok, ~s(<a href="/">Home</a>)}
  """
  def safe(iodata), do: %SafeString{value: iodata}

  @doc group: "Parsing"
  @doc """
  Lists the data a template reads, as paths from the data's root, sorted: what a form or a
  sample needs to fill in, or a check that data has before it's sent.

      iex> template = Braces.Handlebars.compile!(\"""
      ...> Hi {{user.first_name}}!
      ...> {{#each items as |item|}}{{item.name}}: {{money item.price}} {{@index}}{{/each}}
      ...> {{#with company}}{{name}}, {{../user.email}}{{/with}}
      ...> \""")
      iex> Braces.Handlebars.variables(template, helpers: %{"money" => fn cents, _ -> cents end})
      ["company.name", "items[].name", "items[].price", "user.email", "user.first_name"]

  A path's segments are joined with dots, and `[]` stands for each element of a list:
  `items[].name` is the `name` of each of `items`. Segments with dots or spaces are written in
  brackets, `[first name]`. Only the deepest paths are listed, since `user.name` implies `user`.

  Paths are followed as Handlebars resolves them: in `#each` and `#with`, through block params,
  `../` and `@root`. `@index` and the other `@` variables, literals, and the names of helpers
  aren't data, and aren't listed: pass your helpers as `helpers:`, as `render/3` takes them,
  so `{{shout}}` isn't read as a value. A helper's arguments are listed.

    * `partials:` the partials to follow, as `render/3` takes them, so the paths they read are
      listed, in the context they're called with. `{{#*inline}}` partials are followed too.

  Some paths can't be known before rendering: what a custom block helper renders its block
  with, a `{{> (dynamic)}}` partial, and `lookup` with a key from the data. Their blocks are
  read in the context they're in. In a section, `{{#items}}{{name}}{{/items}}`, names are listed
  under the section's value, `items.name`, though for a list Handlebars reads each element.
  """
  def variables(template, opts \\ []), do: Braces.Handlebars.Variables.find(template, opts)

  @doc group: "Escaping"
  @doc """
  Finds where a template can write a value without HTML escaping, for templates that people
  you don't fully trust write, such as email templates your users edit. Returns a list, in
  the template's order, with each place's `kind`, `name`, `description`, `line` (from 1) and
  `column` (from 0). An empty list means every value the template writes is escaped, unless a
  helper returns `safe/1` text.

    * `kind: :unescaped`: `{{{value}}}` and `{{&value}}`, for a value or a helper's result.
      Text written in the template, such as `{{{"<br>"}}}`, isn't listed.
    * `kind: :block_helper`: a block helper's result is written without escaping, as in
      Handlebars.js, so `{{#lookup . "bio"}}{{/lookup}}` writes `bio` as it is, and so do
      `{{{{lookup . "bio"}}}}{{{{/lookup}}}}` and your own block helpers. `#if`, `#unless`,
      `#each`, `#with` and `#log` only render their blocks, and aren't listed.

  Pass the helpers you render with as `helpers:`, as `render/3` takes them, so their block
  calls, `{{{helper}}}`, and a custom `helperMissing` or `blockHelperMissing` are listed. Partials
  aren't followed: check the ones people write on their own.

  The template's own text is HTML too, so a template that writes no unescaped value can still
  have a `<script>`. Render templates you don't trust where their HTML can't do harm, such as an
  `<iframe sandbox>`, or sanitize the result.

      iex> template = Braces.Handlebars.compile!(~s(Hi {{name}}\\n{{{bio}}} {{#lookup . "bio"}}{{/lookup}}))
      iex> for found <- Braces.Handlebars.unescaped_outputs(template),
      ...>     do: {found.kind, found.name, found.line, found.column}
      [{:unescaped, "bio", 2, 0}, {:block_helper, "lookup", 2, 10}]

      iex> Braces.Handlebars.unescaped_outputs(Braces.Handlebars.compile!("{{#if a}}{{b}}{{/if}}"))
      []
  """
  def unescaped_outputs(template, opts \\ []),
    do: Braces.Handlebars.Unescaped.find(template, opts)

  @doc group: "Escaping"
  @doc """
  HTML-escapes a value as `{{value}}` does, giving a string: for helpers that build HTML. Text
  made with `safe/1` isn't escaped.

      iex> Braces.Handlebars.escape(~s(<a href="?q=1&r=2">))
      "&lt;a href&#x3D;&quot;?q&#x3D;1&amp;r&#x3D;2&quot;&gt;"
  """
  def escape(value), do: value |> Renderer.escape() |> IO.iodata_to_binary()

  @doc group: "Parsing"
  @doc """
  Prints an AST as Handlebars source.

  The text is printed as it is in the AST, so print what `parse_without_processing/1` gives, or
  an AST you built: printing what `parse/2` gives and parsing the result would apply whitespace
  control twice. Raises `ArgumentError` for an AST that no source parses to, such as text
  ending in `{` right before a tag.

      iex> Braces.Handlebars.to_string(Braces.Handlebars.parse!("{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"))
      "{{#if a}}{{b}}{{else}}\\{{c}}{{/if}}"
  """
  def to_string(%Braces.Handlebars.AST.Program{} = program), do: Source.print(program)

  @doc group: "Converting"
  @doc """
  Reads Handlebars, its source or its AST, into a `Braces.IR`, for `Braces.convert/2`.
  `{{name}}` is a value; give `helpers:`, the names of the helpers your template calls without
  arguments, for `{{helper}}` to be a call.
  """
  def to_ir(source_or_ast, opts \\ [])

  def to_ir(source, opts) when is_binary(source) do
    with {:ok, ast} <- parse(source), do: to_ir(ast, opts)
  end

  def to_ir(%Braces.Handlebars.AST.Program{} = ast, opts),
    do: Braces.Handlebars.ToIR.convert(ast, opts)

  @doc group: "Converting"
  @doc """
  Writes a `Braces.IR` as Handlebars source, with the `Braces.Filters` helpers for what
  Handlebars has no syntax for, or gives a `Braces.ConversionError` for what Handlebars can't
  say, such as variables.
  """
  def from_ir(%Braces.IR{} = ir, _opts \\ []), do: Braces.Handlebars.FromIR.print(ir)

  @doc group: "Liquid"
  @doc """
  Converts a Handlebars AST, as `parse/2` gives it, to a Liquid template that Solid renders as
  Handlebars.js renders the Handlebars, by way of `Braces.IR`: variables, paths, `#if`,
  `#unless`, `#each` and `#with` with `{{else}}`, `@index`, `@first`, `@last` and `@key` in
  `#each`, and the `Braces.Filters` helpers that Liquid has filters for, such as `upper`, `add`
  and `eq`. Anything else, such as other helpers, partials or `{{^…}}`, is a
  `Braces.ConversionError` with its line and column. `Braces.convert/2` converts to Liquid
  from the other languages.

  Values are written as JavaScript writes them, and HTML-escaped as Handlebars escapes them.
  The data has to be what JSON gives, with lists for `#each`. See the
  [Handlebars to Liquid](handlebars-to-liquid.md) guide for the few values that render
  differently.

  When Solid is installed, the Liquid is checked with `Solid.parse/2` before it's returned.

      iex> {:ok, liquid} = Braces.Handlebars.to_liquid(Braces.Handlebars.parse!("{{#each items}}{{@index}}: {{{name}}} {{/each}}"))
      iex> liquid
      ~s({% for item in items %}{{ forloop.index0 | join: "," | escape | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;" }}: {{ item.name | join: "," }} {% endfor %})

      iex> {:error, error} = Braces.Handlebars.to_liquid(Braces.Handlebars.parse!("Hi\\n{{> footer}}"))
      iex> error.message
      "Partials aren't supported on line 2, column 0"
  """
  def to_liquid(%Braces.Handlebars.AST.Program{} = program) do
    with {:ok, ir} <- Braces.Handlebars.ToIR.convert(program),
         {:ok, liquid} <- Braces.Liquid.FromIR.print(ir),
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
          {:error, Braces.ConversionError.exception(description: description, loc: nil)}
      end
    end
  else
    defp check_liquid(_liquid), do: :ok
  end

  @doc group: "Liquid"
  @doc """
  Like `to_liquid/1`, raising `Braces.ConversionError` when the template can't be converted.
  """
  def to_liquid!(program) do
    case to_liquid(program) do
      {:ok, liquid} -> liquid
      {:error, error} -> raise error
    end
  end

  if Code.ensure_loaded?(Solid) do
    @doc group: "Liquid"
    @doc """
    Converts a Liquid template to Handlebars: a `Braces.Liquid.Conversion` with the
    Handlebars AST, its source, and the values template that computes its variables. Solid
    parses the Liquid, so this is only defined when Solid is installed. See `Braces.Liquid`
    for how it converts.

    Returns a `Braces.Liquid.Error` with the line and column of the first thing that can't be
    converted: a syntax error or unknown tag, as Solid reports it, a filter Solid doesn't have,
    or `render`.

    ## Options

      * `:filters` - names of custom filters your Solid renderer knows, on top of Solid's
        standard filters.
      * `:escape` - `false` writes every output unescaped, `{{{x}}}`, as Liquid writes it, so
        the Handlebars renders exactly what Solid renders. Defaults to `true`: outputs are
        HTML-escaped, `{{x}}`, except those the Liquid already escapes (see
        `Braces.Liquid`).

    ## Examples

        iex> {:ok, conversion} = Braces.Handlebars.from_liquid("{% if vip %}Welcome back{% else %}Hello{% endif %}")
        iex> conversion.handlebars
        "{{#if if_vip}}Welcome back{{else}}Hello{{/if}}"
        iex> [%Braces.Handlebars.AST.BlockStatement{path: %{original: "if"}}] = conversion.ast.body

        iex> {:error, error} = Braces.Handlebars.from_liquid("Hi\\n{{ name | shout }}")
        iex> {error.description, error.line, error.column}
        {"Unknown filter 'shout'", 2, 11}
        iex> error.message
        "Unknown filter 'shout' on line 2, column 11\\n\\n    {{ name | shout }}\\n              ^"
    """
    def from_liquid(liquid, opts \\ []) when is_binary(liquid),
      do: Braces.Liquid.convert(liquid, opts)

    @doc group: "Liquid"
    @doc """
    Like `from_liquid/2`, raising `Braces.Liquid.Error` when the template can't be converted.
    """
    def from_liquid!(liquid, opts \\ []) do
      case from_liquid(liquid, opts) do
        {:ok, conversion} -> conversion
        {:error, error} -> raise error
      end
    end
  end
end
