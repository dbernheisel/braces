defmodule Braces.Template do
  @moduledoc """
  A compiled template in Liquid, Jinja, Django, Nunjucks, Twig, Tera, HubL, Mailchimp
  or Mustachio: from the language module's `compile/2`, or its sigil, such as `~JINJA`, which
  compiles the template with your code.

      iex> import Braces.Jinja, only: :sigils
      iex> template = ~JINJA"Hi {{ name|title }}!"
      iex> template.language
      :jinja
      iex> to_string(template)
      "Hi {{ name|title }}!"
      iex> Braces.render_to_string(template, %{"name" => "ada"})
      {:ok, "Hi Ada!"}

  Render it with `Braces.render/3`, or its language's `render/3`. `language` and `source` say
  what it is, and `to_string/1` gives the source; the other fields are how Braces renders it.
  Handlebars and Mustache templates are a `Braces.Handlebars.Template` and a
  `Braces.Mustache.Template`.
  """

  @enforce_keys [:language, :source, :template]
  defstruct [:language, :source, :template, helpers: [], values: nil]

  @type t :: %__MODULE__{language: Braces.language(), source: String.t()}

  defimpl String.Chars do
    def to_string(template), do: template.source
  end

  alias Braces.{Handlebars, IR}
  alias Braces.Handlebars.{Compiler, Renderer}

  @doc false
  # The functions of a language Braces renders by converting it: `compile/2`, `render/3` and
  # its sigil, built on the module's `convert/2`.
  defmacro __using__(opts) do
    opts = Keyword.validate!(opts, [:language, :name, :sigil, helpers: [], runtime: nil])

    quote bind_quoted: [
            runtime: opts[:runtime],
            language: opts[:language],
            name: opts[:name],
            sigil: opts[:sigil],
            helpers: opts[:helpers]
          ] do
      @doc false
      def __language__, do: unquote(language)

      @doc false
      # How the language's values behave, for a language rendered from its Braces.IR, or nil
      # for one rendered by converting it to Handlebars.
      def __runtime__, do: unquote(runtime)

      @doc group: "Rendering"
      @doc """
      Compiles #{name} into a `Braces.Template` for `render/3`, or gives the error that
      `convert/2` gives.

        * `escape: false` writes values without HTML escaping.
        * `templates:` the templates it extends or includes, by name: a map of names to
          #{name} source or `Braces.Template`s, or a function of a name giving `{:ok, template}`
          or `:error`. They're compiled into it.
      """
      @spec compile(String.t(), keyword) :: {:ok, Braces.Template.t()} | {:error, Exception.t()}
      def compile(source, opts \\ []) when is_binary(source),
        do: Braces.Template.__compile__(source, __MODULE__, opts, unquote(helpers))

      @doc group: "Rendering"
      @doc """
      Like `compile/2`, raising the error.
      """
      @spec compile!(String.t(), keyword) :: Braces.Template.t()
      def compile!(source, opts \\ []) do
        case compile(source, opts) do
          {:ok, template} -> template
          {:error, error} -> raise error
        end
      end

      @doc group: "Rendering"
      @doc """
      Renders #{name}, or a `Braces.Template` of it, with `data`, to iodata.

      Takes `helpers:`, functions for filters Braces doesn't have, as modules that use
      `Braces.Handlebars.Helpers`, and, with source, `escape:` and `templates:`, as
      `compile/2` does.
      """
      @spec render(String.t() | Braces.Template.t(), term, keyword) ::
              {:ok, iodata} | {:error, Exception.t()}
      def render(template, data, opts \\ [])

      def render(%Braces.Template{language: unquote(language)} = template, data, opts),
        do: Braces.Template.__render__(template, data, opts)

      def render(source, data, opts) when is_binary(source) do
        {compile_opts, opts} = Keyword.split(opts, [:escape, :templates])
        with {:ok, template} <- compile(source, compile_opts), do: render(template, data, opts)
      end

      @doc group: "Rendering"
      @doc """
      Like `render/3`, returning iodata on success. The output can be passed directly
      to functions that accept iodata, such as `IO.binwrite/2`.
      """
      @spec to_iodata(String.t() | Braces.Template.t(), term, keyword) ::
              {:ok, iodata} | {:error, Exception.t()}
      def to_iodata(template, data, opts \\ []), do: render(template, data, opts)

      @doc group: "Rendering"
      @doc """
      Like `render/3`, giving a string.
      """
      @spec render_to_string(String.t() | Braces.Template.t(), term, keyword) ::
              {:ok, String.t()} | {:error, Exception.t()}
      def render_to_string(template, data, opts \\ []) do
        with {:ok, iodata} <- render(template, data, opts),
             do: {:ok, IO.iodata_to_binary(iodata)}
      end

      @doc group: "Rendering"
      @doc """
      The `~#{sigil}` sigil: #{name} compiled with your code into a `Braces.Template`, so a
      template that doesn't convert is a `CompileError` at its line. Import it with
      `import #{inspect(__MODULE__)}, only: :sigils`.
      """
      defmacro unquote(:"sigil_#{sigil}")({:<<>>, meta, [source]}, _modifiers)
               when is_binary(source) do
        Braces.Template.__sigil__(
          source,
          meta,
          __CALLER__,
          __MODULE__,
          unquote(name),
          unquote(helpers)
        )
      end
    end
  end

  @doc false
  # A template of `module`'s language, rendered with `helpers`, read as it renders.
  def __compile__(source, module, opts, helpers) do
    with {:ok, template} <- compiled(source, module, opts) do
      {:ok,
       %__MODULE__{
         language: module.__language__(),
         source: source,
         template: template,
         helpers: helpers
       }}
    end
  end

  # What a template renders from: its Braces.IR, for a language with a runtime, or the
  # Handlebars it converts to, compiled.
  defp compiled(source, module, opts) do
    if module.__runtime__() do
      __ir__(source, module, opts)
    else
      with {:ok, converted} <- __convert__(source, module, opts),
           do: Handlebars.compile(converted)
    end
  end

  @doc false
  # A template's Braces.IR, with the layout it extends and the templates it includes, from
  # `templates:`, put into it.
  def __ir__(source, module, opts) do
    {templates, opts} = Keyword.pop(opts, :templates, %{})

    with {:ok, ir} <- module.to_ir(source, opts) do
      if IR.Templates.templates?(ir),
        do: IR.Templates.resolve(ir, &load(&1, templates, module, opts)),
        else: {:ok, ir}
    end
  end

  @doc false
  # The Handlebars a template renders as, its layout and includes put into it.
  def __convert__(source, module, opts) do
    {templates, read_opts} = Keyword.pop(opts, :templates, %{})

    with {:ok, ir} <- module.to_ir(source, read_opts) do
      cond do
        IR.Templates.templates?(ir) ->
          with {:ok, ir} <- IR.Templates.resolve(ir, &load(&1, templates, module, read_opts)),
               do: Handlebars.FromIR.print(ir)

        module.__runtime__() ->
          Handlebars.FromIR.print(ir)

        true ->
          module.convert(source, read_opts)
      end
    end
  end

  defp load(name, templates, module, opts) do
    found =
      case templates do
        templates when is_map(templates) -> Map.fetch(templates, name)
        load when is_function(load, 1) -> load.(name)
      end

    read =
      case found do
        {:ok, source} when is_binary(source) ->
          module.to_ir(source, opts)

        {:ok, %__MODULE__{language: language, source: source}} ->
          Braces.__module__(language).to_ir(source, opts)

        :error ->
          {:error, "\"#{name}\" isn't one of the templates given"}
      end

    case read do
      {:error, %Braces.ConversionError{line: line, column: column} = error} when line != nil ->
        {:error, "\"#{name}\", line #{line}, column #{column}: #{error.description}"}

      {:error, %{__exception__: true} = error} ->
        {:error, "\"#{name}\": " <> Exception.message(error)}

      read ->
        read
    end
  end

  @doc false
  def __render__(%__MODULE__{template: %IR{} = ir} = template, data, opts) do
    runtime = apply(Braces.__module__(template.language), :__runtime__, [])
    helpers = template.helpers ++ List.wrap(opts[:helpers])
    IR.Renderer.render(ir, data, runtime, helpers: helpers)
  end

  def __render__(%__MODULE__{template: template, helpers: helpers}, data, opts) do
    {given, opts} = Keyword.pop(opts, :helpers)

    cond do
      # Read as it renders: from compile/2, or a sigil's while its module compiles.
      not Handlebars.__compiled__?(template) ->
        template = %{template | render: nil}
        helpers = helpers ++ List.wrap(given)

        Handlebars.render(
          template,
          data,
          if(helpers == [], do: [], else: [helpers: helpers]) ++ opts
        )

      given ->
        raise ArgumentError,
              "a template compiled with your code renders with the helpers it was compiled with"

      true ->
        Handlebars.render(template, data, opts)
    end
  end

  @doc false
  # The code of a sigil: the template converted by `convert` and compiled with the caller.
  def __sigil__(source, meta, caller, module, name, helpers) do
    line = Handlebars.Sigil.__line__(meta, caller)
    language = module.__language__()

    if module.__runtime__() do
      ir =
        case __ir__(source, module, []) do
          {:ok, ir} -> ir
          {:error, error} -> __compile_error__(caller.file, line, name, error)
        end

      Macro.escape(%__MODULE__{
        language: language,
        source: source,
        template: ir,
        helpers: helpers
      })
    else
      handlebars_sigil(source, line, caller, module, language, name, helpers)
    end
  end

  defp handlebars_sigil(source, line, caller, module, language, name, helpers) do
    converted =
      case __convert__(source, module, []) do
        {:ok, converted} -> converted
        {:error, error} -> __compile_error__(caller.file, line, name, error)
      end

    env =
      Compiler.env(
        Renderer.helpers(helpers),
        [],
        if(helpers != [],
          do: quote(do: {Braces.Handlebars.Renderer.helpers(unquote(helpers)), %{}})
        )
      )

    {ast, function} = Compiler.compile!(converted, caller.file, line, env)
    template = Handlebars.Sigil.__template__(converted, ast, function, caller)

    quote do
      %Braces.Template{
        language: unquote(language),
        source: unquote(source),
        template: unquote(template),
        helpers: unquote(helpers)
      }
    end
  end

  @doc false
  def __compile_error__(file, line, name, error) do
    raise CompileError,
      file: file,
      line: line.(Map.get(error, :line) || 1),
      description: "#{name} template error: " <> Exception.message(error)
  end
end
