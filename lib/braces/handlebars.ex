defmodule Braces.Handlebars do
  @moduledoc """
  Handlebars templates in Elixir, rendered as Handlebars.js 4.7.10 renders them.

  ## Quick start

  Compile the source and pass a map of values to render a greeting.

      iex> source = "Hi {{name}}!"
      iex> data = %{"name" => "Ada"}
      iex> template = Braces.Handlebars.compile!(source)
      iex> Braces.Handlebars.render_to_string(template, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Handlebars.to_iodata(template, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Keep the `Braces.Template` from `compile!/1` to render it again with new data.
  Use `Braces.Handlebars` to compile `~HBS` templates with your module.

  ## Paths and conditional blocks

  Use a dotted path to reach a nested value. `#if` opens a conditional block,
  `else` supplies the fallback, and `/if` closes it.

      iex> source = "{{#if user.active}}Hi {{user.name}}{{else}}Welcome, guest{{/if}}"
      iex> Braces.Handlebars.render_to_string(source, %{"user" => %{"name" => "Ada", "active" => true}})
      {:ok, "Hi Ada"}

  ## Loops and empty states

  Use `#each` to repeat a block and `{{else}}` when the list is empty.

      iex> template = Braces.Handlebars.compile!("<ul>{{#each items}}<li>{{name}}</li>{{else}}<li>Empty</li>{{/each}}</ul>")
      iex> Braces.Handlebars.render_to_string(template, %{"items" => [%{"name" => "Tea & cake"}]})
      {:ok, "<ul><li>Tea &amp; cake</li></ul>"}

  ## Partials

  Put repeated markup in a named partial and pass the current item as its context.

      iex> template = Braces.Handlebars.compile!("{{#each items}}{{> row this}}{{/each}}")
      iex> Braces.Handlebars.render_to_string(template, %{"items" => [%{"name" => "Tea"}]},
      ...>   partials: %{"row" => Braces.Handlebars.compile!("<li>{{name}}</li>")}
      ...> )
      {:ok, "<li>Tea</li>"}

  ## Combining layouts and inline partials

  A partial block passes template content to a layout. Define an inline
  partial inside it to fill a named slot in that layout.

      iex> source = "{{#> layout}}{{#*inline \\"body\\"}}Hi {{name}}{{/inline}}{{/layout}}"
      iex> Braces.Handlebars.render_to_string(source, %{"name" => "Ada"}, partials: %{"layout" => "<main>{{> body}}</main>"})
      {:ok, "<main>Hi Ada</main>"}

  ## Built-in helpers

  See `Braces.Handlebars.Helpers` for runnable examples of the built-ins and
  fallback hooks. `Braces.Handlebars.ConversionHelpers` lists the additional
  operations available for converted templates. `Braces.SendGrid` documents
  the helper pack for SendGrid dynamic templates.

  ## Passing helpers

  For a standalone sigil, pass a helper module to `use Braces.Handlebars`:

      defmodule MyApp.EmailHelpers do
        use Braces.Handlebars.Helpers
        def shout(text, _options), do: String.upcase(text)
      end

      defmodule MyApp.Emails do
        use Braces.Handlebars, helpers: MyApp.EmailHelpers

        def welcome(data) do
          Braces.Handlebars.to_iodata(~HBS"Hi {{shout name}}!", data)
        end
      end

  With `%{name: "Ada"}`, `welcome/1` returns the iodata for `Hi ADA!`.
  For a template loaded at runtime, pass `helpers:` to `render/3` or `to_iodata/3`.

  ## Further reading

    * **Rendering**: `compile/2` parses a template once, and `render/3` renders it with your
      data, helpers and partials. See [Rendering templates](rendering.md) and
      [Helpers and partials](helpers-and-partials.md).
    * **Compiled templates**: `use Braces.Handlebars` with `embed_templates/2` or `~HBS`
      compiles templates into your module, as HEEx compiles `~H`. See
      [Compiled templates](compiled-templates.md).
    * **Parsing**: `parse/2` gives `Braces.IR`. See the [Parsing guide](parser.md).
    * **Liquid**: `to_liquid/1` converts to Liquid, as `Braces.convert/2` does.

  ## Compatibility notes

  Braces tests against Handlebars.js 4.7.10 for rendering and
  @handlebars/parser 2.2.4 for parsing.

  - Decorators other than `{{#*inline}}` are errors. A value called with arguments, like
    `{{name "x"}}`, is `name is not a function`, where Handlebars.js reports a JavaScript
    `TypeError` from its generated code. Functions in data aren't called as helpers.
  - In strict mode, a missing value's error names the object it was looked up in `data`, where
    Handlebars.js writes it as `[object Object]`: `"first_name" not defined in data`. Other
    values are written as Handlebars.js writes them, as in `"first" not defined in undefined`.
  - A missing value is `nil` to a helper, where Handlebars.js tells `undefined` from `null`.
  - `#each` over a map can't follow the order keys were added in, since Elixir maps don't keep
    it. It walks keys that are array indexes in numeric order, then the others sorted. Decode
    JSON with `Braces.decode_json/1` to keep its order.
  - `#with` and blocks only step into a new context, for `../`, when the value isn't equal to
    the current one. Handlebars.js compares objects by identity, and we compare them by value,
    so a block over an equal copy of the context doesn't add a level: in
    `{{#with a}}{{#with ../b}}{{../k}}{{/with}}{{/with}}` with equal `a` and `b`, `../k` is
    `a.k` in Handlebars.js and the root's `k` here.
  - Output is joined as text. Handlebars.js joins a block's outputs with JavaScript's `+`, which
    adds numbers: `{{{a}}}{{{b}}}` with 1 and 2 gives `3` there, and `12` here.
  - Braces uses a port of @handlebars/parser 2.2.4. The parser bundled with
    Handlebars.js 4.7.10 rejects a few templates 2.2.4 accepts (`{{a.0}}`, `{{(helper)}}`),
    and strips the whitespace around a few `{{else if}}` chains differently.

  ### Compatibility tests

  The JavaScript corpus covers parsing, source locations, syntax errors, source
  round trips, and rendering with helpers and partials. The compiled renderer
  is checked against the same recorded output and against the interpreted
  renderer with generated templates and data. The fixture is
  `test/fixtures/handlebars_js_corpus.json`, regenerated by
  `test/js/extract_handlebars_corpus.js`. The parser and AST fixture tests
  also cover the upstream parser's own cases.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Handlebars engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, hbs: Braces.Handlebars.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.hbs` becomes
  `welcome/1`. Pass the template data as assigns. Helper calls in the file can use
  functions defined in the Phoenix module with `def` or `defp`, or functions imported there.
  See the [Phoenix guide](phoenix.md) for an example.
  See the [Swoosh guide](swoosh.md) for email integration.
  """

  alias Braces.Handlebars.{
    Compiler,
    Parser,
    Renderer
  }

  alias Braces.{RenderError, Template}

  @doc group: "Parsing"
  @doc """
  Parses a Handlebars template into `Braces.IR`, after whitespace control.

  Pass `ignore_standalone: true` to keep the lines around block, comment and partial tags
  alone on their line, as Handlebars.js's `ignoreStandalone` does.

      iex> {:ok, %Braces.IR{language: :handlebars}} = Braces.Handlebars.parse("Hi {{name}}")
      iex> :ok
      :ok

      iex> {:error, error} = Braces.Handlebars.parse("{{#if a}}{{/each}}")
      iex> error.description
      "if doesn't match each - 1:3"
      iex> error.message
      "if doesn't match each - 1:3\\n\\n    {{#if a}}{{/each}}\\n       ^"
  """
  def parse(source, opts \\ []) when is_binary(source) do
    Parser.parse(source, opts)
  end

  @doc group: "Parsing"
  @doc """
  Like `parse/2`, raising `Braces.ParseError` when the template doesn't parse.
  """
  def parse!(source, opts \\ []) do
    case parse(source, opts) do
      {:ok, program} -> program
      {:error, error} -> raise error
    end
  end

  @doc group: "Rendering"
  @doc """
  Parses a template for `render/3`: a `Braces.Template` with its source and rendering IR. Takes the
  options of `parse/2`. A template from `sigil_HBS/2` is the same struct,
  parsed and compiled into Elixir code when your module compiles.

      iex> {:ok, template} = Braces.Handlebars.compile("Hi {{name}}")
      iex> Braces.Handlebars.render_to_string(template, %{"name" => "Ana"})
      {:ok, "Hi Ana"}
  """
  def compile(source, opts \\ []) when is_binary(source) do
    with {:ok, ir} <- parse(source, opts) do
      {:ok, %Template{language: :handlebars, source: source, template: ir}}
    end
  end

  @doc group: "Rendering"
  @doc """
  Like `compile/2`, raising `Braces.ParseError` when the template doesn't parse.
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

  Takes source, a `Braces.Template` from `compile/2` or `~HBS`, or IR from `parse/2`.
  A template from `compile/2`, or parsed IR, is read as it renders: nothing is compiled to code and
  no atoms are created. A `~HBS` template runs the code compiled from it, which renders
  the same.

  Values are looked up and written as Handlebars.js does:

    * a path looks up each key in maps, then in struct fields; a key is tried as a string
      first, then as an atom that already exists, so decoded JSON and atom-keyed maps both
      work. Lists have `length` and indexes (`items.[0]`), and strings have `length`;
    * a list of `{key, value}` tuples with string keys, as `Braces.decode_json/1` gives, is an object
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
    * `partials: %{name => partial}` adds partials, each a `Braces.Template` from
      `~HBS` or `compile/2`, so it's checked before it renders. Parsed IR or source text is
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

  Returns `{:error, %Braces.RenderError{}}` with the line and column of what failed.

      iex> template = Braces.Handlebars.compile!("{{#each items}}<li>{{name}}</li>{{else}}None{{/each}}")
      iex> {:ok, iodata} = Braces.Handlebars.render(template, %{"items" => [%{"name" => "Tea & cake"}]})
      iex> IO.iodata_to_binary(iodata)
      "<li>Tea &amp; cake</li>"

      iex> {:error, error} = Braces.Handlebars.render(Braces.Handlebars.compile!("Hi {{name}}"), %{}, strict: true)
      iex> error.message
      ~s("name" not defined in data - 1:5\\n\\n    Hi {{name}}\\n         ^)
  """
  def render(template, data, opts \\ [])

  def render(source, data, opts) when is_binary(source) do
    {compile_opts, opts} = Keyword.split(opts, [:ignore_standalone])
    with {:ok, template} <- compile(source, compile_opts), do: render(template, data, opts)
  end

  def render(
        %Template{
          language: :handlebars,
          source: source,
          render_options: defaults,
          template: %Braces.IR{render: render} = ir
        },
        data,
        opts
      ) do
    if render, do: no_module_options!(opts)
    opts = template_options(defaults, opts)

    if compiled?(render),
      do: __render__(render, source, data, opts),
      else: __render__(ir, source, data, opts ++ compiling_module_options(render))
  end

  def render(%Braces.IR{language: :handlebars} = ir, data, opts),
    do: __render__(ir, ir.source, data, opts)

  defp template_options([], opts), do: opts

  defp template_options(defaults, opts) do
    Keyword.merge(defaults, opts, fn
      :helpers, defaults, overrides -> List.wrap(defaults) ++ List.wrap(overrides)
      :partials, defaults, overrides when is_map(overrides) -> Map.merge(defaults, overrides)
      _key, _default, override -> override
    end)
  end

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
  Like `render/3`, raising `Braces.RenderError` when the template can't be rendered.
  """
  def render!(template, data, opts \\ []) do
    case render(template, data, opts) do
      {:ok, iodata} -> iodata
      {:error, error} -> raise error
    end
  end

  @doc group: "Rendering"
  @doc """
  Like `render/3`, returning iodata on success. The output can be passed directly
  to functions that accept iodata, such as `IO.binwrite/2`.
  """
  @spec to_iodata(Template.t() | Braces.IR.t() | String.t(), term, keyword) ::
          {:ok, iodata} | {:error, Exception.t()}
  def to_iodata(template, data, opts \\ []), do: render(template, data, opts)

  @doc group: "Rendering"
  @doc """
  Like `render/3`, giving a string.
  """
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

  @doc false
  defdelegate decode_json(json), to: Braces

  @doc group: "Compiled templates"
  @doc """
  The `~HBS` sigil: a Handlebars template compiled with your code, as HEEx compiles
  `~H`. It gives a `Braces.Template` with a generated render function, so
  `Braces.Handlebars.render/3` runs that code directly. A path such
  as `{{user.name}}` looks up `:user` and `:name` in atom-keyed data without converting strings
  to atoms. It renders exactly as a template from `Braces.Handlebars.compile/2` does.

      iex> import Braces.Handlebars, only: :sigils
      iex> template = ~HBS"Hi {{first_name}}!"
      iex> to_string(template)
      "Hi {{first_name}}!"
      iex> Braces.Handlebars.render_to_string(template, %{first_name: "Ana"})
      {:ok, "Hi Ana!"}

  In a module that uses `Braces.Handlebars`, the template calls the helpers and partials that
  `use Braces.Handlebars` gives (see `Braces.Handlebars.__using__/1`); elsewhere it has none. A template that
  doesn't parse, or that can't render whatever its data, such as `{{#if}}` without its
  argument, a decorator, or a helper or partial that isn't defined, raises a `CompileError` at
  its line in your file. The
  message gives the line and column in the template, then the template's line with a caret
  under the error:

      # lib/my_app/email.ex, line 3
      ~HBS\"\"\"
      {{#if member}}
        Welcome back
      {{/unless}}
      \"\"\"
      # ** (CompileError) lib/my_app/email.ex:4: Handlebars template error: if doesn't match unless - 1:3
      #
      #     {{#if member}}
      #        ^

  In a module, each template's code is a hidden function of the module, named after a hash of
  that code, so the template can be kept in a module attribute. While the module compiles,
  before that function exists, such as in `@preview Braces.Handlebars.render!(@template, data)`,
  `Braces.Handlebars.render/3` interprets the template's IR. An earlier version of the module that
  is still loaded, as after IEx's `r/1`, only has that function for the same template. Outside
  a module, such as in IEx, the code is an anonymous function.
  """

  defmacro sigil_HBS({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    line = __line__(meta, __CALLER__)
    module = __CALLER__.module

    {ir, function} =
      Compiler.compile!(source, __CALLER__.file, line, __env__(module))

    register_inline_names(module, ir)
    __template__(source, ir, function, __CALLER__)
  end

  @doc false
  # The line in the caller's file of each line of a sigil's template.
  def __line__(meta, caller) do
    first_line = if Keyword.has_key?(meta, :indentation), do: 1, else: 0
    &(caller.line + first_line + &1 - 1)
  end

  # A `Braces.Template` whose render function is compiled into the caller.
  defp __template__(source, ir, {args, body}, caller) do
    module = caller.module

    render =
      if module && Module.open?(module) do
        name = define(module, args, body)
        quote do: &(unquote(module).unquote(name) / 2)
      else
        quote do: fn unquote_splicing(args) -> unquote(body) end
      end

    quote do
      %Template{
        language: :handlebars,
        source: unquote(source),
        template: %{unquote(Macro.escape(ir)) | render: unquote(render)}
      }
    end
  end

  defp define(module, args, body) do
    unless Module.has_attribute?(module, :braces_templates) do
      Module.register_attribute(module, :braces_templates, accumulate: true)
      ensure_before_compile(module)
    end

    hash =
      {args, body} |> :erlang.term_to_binary() |> :erlang.md5() |> Base.encode16(case: :lower)

    name = :"__handlebars_template_#{hash}__"

    unless List.keymember?(Module.get_attribute(module, :braces_templates), name, 0),
      do: Module.put_attribute(module, :braces_templates, {name, args, body})

    name
  end

  @doc """
  Imports `embed_templates/2` and the `~HBS` sigil (`sigil_HBS/2`), and gives the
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
    ensure_before_compile(module)
    partial_env = Compiler.env(helpers, :any)
    functions = Enum.map(partials, &partial_function(&1, names, partial_env, module))
    requires = for helper <- helper_modules, do: quote(do: require(unquote(helper)))

    quote do
      import Braces.Handlebars, only: [embed_templates: 1, embed_templates: 2, sigil_HBS: 2]
      unquote_splicing(requires)
      Module.register_attribute(__MODULE__, :braces_embeds, accumulate: true)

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
    {ir, {args, body}} = Compiler.compile!(source, path, & &1, env)

    for {partial, loc} <- Compiler.unknown_partials(ir, names),
        do: Module.put_attribute(module, :braces_partial_refs, {partial, loc, path, source})

    register_inline_names(module, ir)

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
  def register_inline_names(module, ir) do
    if module && Module.open?(module) && Module.has_attribute?(module, :braces_inline_names) do
      for name <- Compiler.inline_names(ir),
          do: Module.put_attribute(module, :braces_inline_names, name)
    end
  end

  @doc group: "Compiled templates"
  @doc """
  Compiles each Handlebars file that matches `pattern` into a function of your module, named
  after the file up to its first dot: `emails/welcome.hbs` becomes `welcome(data, opts \\\\ [])`,
  which renders it to iodata as `render!/3` does, running code compiled from the template as
  `~HBS` does, so what can't be rendered raises a `Braces.RenderError`. It renders in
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
    {ir, {args, body}} = Compiler.compile!(source, path, & &1, env)
    register_inline_names(caller.module, ir)
    render = :"__handlebars_#{name}__"

    quote do
      @external_resource unquote(path)
      @doc """
      Renders `#{unquote(Path.basename(path))}` with `data` to iodata, in strict mode unless
      `opts` has `strict: false`. Raises `Braces.RenderError`. See `Braces.Handlebars.embed_templates/2`.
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

  defp ensure_before_compile(module) do
    unless Module.get_attribute(module, :braces_before_compile) do
      Module.put_attribute(module, :braces_before_compile, true)
      Module.put_attribute(module, :before_compile, __MODULE__)
    end
  end

  @doc false
  defmacro __before_compile__(env) do
    module = env.module

    if Module.has_attribute?(module, :braces_partial_refs), do: check_partial_refs!(module)

    templates =
      for {name, args, body} <- Module.get_attribute(module, :braces_templates, []) do
        quote do
          @doc false
          def unquote(name)(unquote_splicing(args)), do: unquote(body)
        end
      end

    embeds = Module.get_attribute(module, :braces_embeds, [])

    quote do
      unquote_splicing(templates)

      if unquote(embeds != []) do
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

  @doc false
  defdelegate safe(iodata), to: Braces.HTML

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
  def variables(template, opts \\ [])

  def variables(%Template{render_options: defaults} = template, opts),
    do: Braces.Handlebars.Variables.find(template, template_options(defaults, opts))

  def variables(template, opts), do: Braces.Handlebars.Variables.find(template, opts)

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
  Pass `no_escape: true` if you render with escaping disabled.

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
  def unescaped_outputs(template, opts \\ [])

  def unescaped_outputs(%Template{render_options: defaults} = template, opts),
    do:
      Braces.Handlebars.Unescaped.find(
        template,
        template_options(Keyword.take(defaults, [:helpers, :no_escape]), opts)
      )

  def unescaped_outputs(template, opts),
    do: Braces.Handlebars.Unescaped.find(template, opts)

  @doc group: "Escaping"
  @doc """
  HTML-escapes a value as `{{value}}` does, giving a string: for helpers that build HTML. Text
  made with `safe/1` isn't escaped.

      iex> Braces.Handlebars.escape(~s(<a href="?q=1&r=2">))
      "&lt;a href&#x3D;&quot;?q&#x3D;1&amp;r&#x3D;2&quot;&gt;"
  """
  def escape(value), do: value |> Renderer.escape() |> IO.iodata_to_binary()

  @doc group: "Converting"
  @doc """
  Projects Handlebars source, parsed IR, or a compiled template into portable
  `Braces.IR` for `Braces.convert/2`.
  `{{name}}` is a value; give `helpers:`, the names of the helpers your template calls without
  arguments, for `{{helper}}` to be a call.
  """
  def to_ir(template, opts \\ [])

  def to_ir(source, opts) when is_binary(source) do
    with {:ok, ir} <- parse(source), do: to_ir(ir, opts)
  end

  def to_ir(%Braces.IR{language: :handlebars} = ir, opts), do: to_conversion_ir(ir, opts)

  def to_ir(%Template{language: :handlebars, template: %Braces.IR{} = ir}, opts),
    do: to_conversion_ir(ir, opts)

  defp to_conversion_ir(ir, opts) do
    with {:ok, portable} <- Braces.Handlebars.ToIR.convert(ir, opts) do
      {:ok, Braces.IR.output_escaping(portable, Keyword.get(opts, :escape, true))}
    end
  end

  @doc group: "Converting"
  @doc """
  Writes a `Braces.IR` as Handlebars source, with the `Braces.Handlebars.ConversionHelpers` helpers for what
  Handlebars has no syntax for, or gives a `Braces.ConversionError` for what Handlebars can't
  say, such as variables.
  """
  def from_ir(%Braces.IR{} = ir, _opts \\ []), do: Braces.Handlebars.FromIR.print(ir)

  @doc group: "Liquid"
  @doc """
  Converts Handlebars source or parsed IR to a Liquid template that renders as
  Handlebars.js renders the Handlebars, by way of `Braces.IR`: variables, paths, `#if`,
  `#unless`, `#each` and `#with` with `{{else}}`, `@index`, `@first`, `@last` and `@key` in
  `#each`, partials and layouts, and the `Braces.Handlebars.ConversionHelpers` helpers that Liquid has filters
  for, such as `upper`, `add` and `eq`. Anything else, such as other helpers or `{{^…}}`, is
  a `Braces.ConversionError` with its line and column. `Braces.convert/2` converts to Liquid
  from the other languages.

  Values are written as JavaScript writes them, and HTML-escaped as Handlebars escapes them.
  The data has to be what JSON gives, with lists for `#each`. See the
  [Handlebars to Liquid](handlebars-to-liquid.md) guide for the few values that render
  differently.

      iex> {:ok, liquid} = Braces.Handlebars.to_liquid(Braces.Handlebars.parse!("{{#each items}}{{@index}}: {{{name}}} {{/each}}"))
      iex> liquid
      ~s({% for item in items %}{{ forloop.index0 | join: "," | escape | replace: "&#34;", "&quot;" | replace: "&#39;", "&#x27;" | replace: "`", "&#x60;" | replace: "=", "&#x3D;" }}: {{ item.name | join: "," }} {% endfor %})

      iex> Braces.Handlebars.to_liquid(Braces.Handlebars.parse!("Hi {{> footer}}"))
      {:ok, ~s(Hi {% include "footer" %})}

      iex> {:error, error} = Braces.Handlebars.to_liquid(Braces.Handlebars.parse!("Hi\\n{{> footer this}}"))
      iex> error.message
      "A partial with a context or arguments, or a dynamic name, isn't supported on line 2, column 0"
  """
  def to_liquid(template) do
    with {:ok, ir} <- to_ir(template),
         do: Braces.Liquid.FromIR.print(ir)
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
end
