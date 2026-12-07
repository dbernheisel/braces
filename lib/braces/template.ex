defmodule Braces.Template do
  @moduledoc """
  A compiled template in any supported language. Get one from the language module's
  compile function or its sigil, such as `~JINJA`.

      iex> import Braces.Jinja, only: :sigils
      iex> template = ~JINJA"Hi {{ name|title }}!"
      iex> template.language
      :jinja
      iex> to_string(template)
      "Hi {{ name|title }}!"
      iex> Braces.render_to_string(template, %{"name" => "ada"})
      {:ok, "Hi Ada!"}

  Render it with `Braces.to_iodata/3` or its language's `render/3`. The `language`
  identifies the renderer and `to_string/1` gives the original source. The `template` field
  holds the compiled `Braces.IR`. A template compiled by `Braces.convert/2` can also
  carry default render options, such as conversion helpers.
  """

  @enforce_keys [:language, :source, :template]
  defstruct [:language, :source, :template, values: nil, render_options: []]

  @type t :: %__MODULE__{language: Braces.language(), source: String.t(), template: Braces.IR.t()}

  defimpl String.Chars do
    def to_string(template), do: template.source
  end

  alias Braces.{Handlebars, IR}

  @doc false
  # The functions of a language Braces renders by converting it: `compile/2`, `render/3` and
  # its sigil, built on the module's `convert/2`.
  defmacro __using__(opts) do
    opts = Keyword.validate!(opts, [:language, :name, :sigil, :runtime])

    quote bind_quoted: [
            runtime: opts[:runtime],
            language: opts[:language],
            name: opts[:name],
            sigil: opts[:sigil]
          ] do
      @doc false
      def __language__, do: unquote(language)

      @doc false
      # The language's value semantics for the IR renderer.
      def __runtime__, do: unquote(runtime)

      @doc group: "Rendering"
      @doc """
      Compiles #{name} into a `Braces.Template` for `render/3`, or returns a
      `Braces.ParseError`.

        * `escape: false` writes values without HTML escaping.
        * `templates:` the templates it extends or includes, by name: a map of names to
          #{name} source or `Braces.Template`s, or a function of a name giving `{:ok, template}`
          or `:error`. They're compiled into it.
      """
      @spec compile(String.t(), keyword) :: {:ok, Braces.Template.t()} | {:error, Exception.t()}
      def compile(source, opts \\ []) when is_binary(source),
        do: Braces.Template.__compile__(source, __MODULE__, opts)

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
        keys =
          if unquote(language) == :liquid,
            do: [:escape, :templates, :operators],
            else: [:escape, :templates]

        {compile_opts, opts} = Keyword.split(opts, keys)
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
          unquote(name)
        )
      end
    end
  end

  @doc false
  # A template of `module`'s language, lowered to IR.
  def __compile__(source, module, opts) do
    with {:ok, template} <- __ir__(source, module, opts) do
      {:ok,
       %__MODULE__{
         language: module.__language__(),
         source: source,
         template: template,
         render_options: Keyword.take(opts, [:operators])
       }}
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
      {:error, %Braces.ParseError{line: line, column: column} = error} when line != nil ->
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
    render_opts = Keyword.merge(template.render_options, Keyword.take(opts, [:helpers]))

    render_opts =
      if template.language in [:mailchimp, :mustachio] do
        [
          escape: not Keyword.get(opts, :no_escape, false),
          data: opts[:data],
          strict: opts[:strict],
          source: template.source
        ] ++ render_opts
      else
        render_opts
      end

    IR.Renderer.render(ir, data, runtime, render_opts)
  end

  @doc false
  def __sigil__(source, meta, caller, module, name) do
    line = Handlebars.__line__(meta, caller)

    case __compile__(source, module, []) do
      {:ok, template} -> Macro.escape(template)
      {:error, error} -> __compile_error__(caller.file, line, name, error)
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
