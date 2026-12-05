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

  alias Braces.Handlebars
  alias Braces.Handlebars.{Compiler, Renderer}

  @doc false
  # The functions of a language Braces renders by converting it: `compile/2`, `render/3` and
  # its sigil, built on the module's `convert/2`.
  defmacro __using__(opts) do
    opts = Keyword.validate!(opts, [:language, :name, :sigil, helpers: []])

    quote bind_quoted: [
            language: opts[:language],
            name: opts[:name],
            sigil: opts[:sigil],
            helpers: opts[:helpers]
          ] do
      @doc group: "Rendering"
      @doc """
      Compiles #{name} into a `Braces.Template` for `render/3`, or gives the error that
      `convert/2` gives. Takes `escape: false` to write values without HTML escaping.
      """
      @spec compile(String.t(), keyword) :: {:ok, Braces.Template.t()} | {:error, Exception.t()}
      def compile(source, opts \\ []) when is_binary(source),
        do:
          Braces.Template.__compile__(
            source,
            unquote(language),
            &convert(&1, opts),
            unquote(helpers)
          )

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
      `Braces.Handlebars.Helpers`, and, with source, `escape: false`, as `compile/2` does.
      """
      @spec render(String.t() | Braces.Template.t(), term, keyword) ::
              {:ok, iodata} | {:error, Exception.t()}
      def render(template, data, opts \\ [])

      def render(%Braces.Template{language: unquote(language)} = template, data, opts),
        do: Braces.Template.__render__(template, data, opts)

      def render(source, data, opts) when is_binary(source) do
        {compile_opts, opts} = Keyword.split(opts, [:escape])
        with {:ok, template} <- compile(source, compile_opts), do: render(template, data, opts)
      end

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
          unquote(language),
          unquote(name),
          &convert(&1, []),
          unquote(helpers)
        )
      end
    end
  end

  @doc false
  # A template converted by `convert` and rendered with `helpers`, read as it renders.
  def __compile__(source, language, convert, helpers) do
    with {:ok, converted} <- convert.(source),
         {:ok, template} <- Handlebars.compile(converted) do
      {:ok, %__MODULE__{language: language, source: source, template: template, helpers: helpers}}
    end
  end

  @doc false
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
  def __sigil__(source, meta, caller, language, name, convert, helpers) do
    line = Handlebars.Sigil.__line__(meta, caller)

    converted =
      case convert.(source) do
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
