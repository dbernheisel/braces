if Code.ensure_loaded?(Phoenix.Component) do
  defmodule Braces.HTML do
    @moduledoc """
    Wrap trusted HTML with `safe/1`, or render a template as safe HTML with
    `render!/3`. The `render/1` HEEx component is available when
    `phoenix_live_view` is installed.

    Each language applies its own escaping rules. The rendered iodata is passed to
    Phoenix as trusted HTML:

        {Braces.HTML.render!(@template, @data)}

        <Braces.HTML.render template={@email.body} language={:liquid} data={@recipient} />
    """

    @opaque safe_html :: %Braces.SafeString{}

    @doc """
    Marks trusted HTML iodata for insertion into any Braces template. It also
    accepts a Phoenix `{:safe, iodata}` tuple or a value already marked with
    this function. Phoenix accepts the returned value when Phoenix HTML is installed.

        iex> data = %{"link" => Braces.HTML.safe(~s(<a href="/">Home</a>))}
        iex> Braces.render_to_string("{{ link }}", data, language: :jinja)
        {:ok, ~s(<a href="/">Home</a>)}
    """
    @spec safe(iodata() | {:safe, iodata()} | safe_html()) :: safe_html()
    defdelegate safe(iodata), to: Braces.SafeString, as: :new

    @doc """
    Renders a template and returns `{:safe, iodata}` for HTML insertion. Accepts
    compiled templates, source with a `:language` option, and parsed Handlebars IR.
    Liquid and HubL source use HTML autoescaping by default here. Compiled templates use
    the escaping options chosen at compilation.

    Use with trusted template source and trusted raw fragments. The result includes
    any markup the template emits directly and any output for which escaping was
    disabled.
    """
    def render!(template, data, opts \\ [])

    def render!(%Braces.IR{language: :handlebars} = ir, data, opts),
      do: {:safe, Braces.Handlebars.render!(ir, data, opts)}

    def render!(source, data, opts) when is_binary(source) do
      opts =
        if opts[:language] in [:liquid, :hubl],
          do: Keyword.put_new(opts, :escape, true),
          else: opts

      {:safe, Braces.render!(source, data, opts)}
    end

    def render!(template, data, opts), do: {:safe, Braces.render!(template, data, opts)}

    use Phoenix.Component

    attr :template, :any,
      required: true,
      doc: """
      A compiled template, a parsed Handlebars IR from `Braces.Handlebars.parse/2`, or source
      in the given `language`, compiled on each render.
      """

    attr :language, :atom,
      default: nil,
      doc: "The language of `template` when it's source, such as `:liquid`, or `:mustache`."

    attr :data, :any, default: %{}, doc: "The data, as `Braces.render/3` takes it."

    attr :opts, :list,
      default: [],
      doc: "Options for the language's `render/3`, such as `templates:` or `helpers:`."

    slot :error,
      doc: """
      Rendered with the error when the template doesn't compile or can't be rendered. Without
      it, the error is raised.
      """

    @doc """
    A function component that inserts the rendered template as HTML in HEEx.
    It has the same trust requirements as `render!/3`.
    """
    def render(assigns) do
      case render_template(assigns.template, assigns.language, assigns.data, assigns.opts) do
        {:ok, iodata} ->
          __html__(%{html: {:safe, iodata}})

        {:error, error} when assigns.error != [] ->
          assigns = assign(assigns, :reason, error)
          ~H"{render_slot(@error, @reason)}"

        {:error, error} ->
          raise error
      end
    end

    @doc false
    def __html__(assigns), do: ~H"{@html}"

    defp render_template(source, nil, _data, _opts) when is_binary(source),
      do: raise(ArgumentError, "Braces.HTML.render/1 needs a language for template source")

    defp render_template(source, language, data, opts) when is_binary(source) do
      opts = if language in [:liquid, :hubl], do: Keyword.put_new(opts, :escape, true), else: opts
      Braces.render(source, data, Keyword.put(opts, :language, language))
    end

    defp render_template(%Braces.IR{language: :handlebars} = ir, _language, data, opts),
      do: Braces.Handlebars.render(ir, data, opts)

    defp render_template(template, _language, data, opts),
      do: Braces.render(template, data, opts)
  end
else
  defmodule Braces.HTML do
    @moduledoc "Trusted HTML values and rendered output for Braces templates."

    @opaque safe_html :: %Braces.SafeString{}

    @doc """
    Marks trusted HTML iodata for insertion into any Braces template. It also
    accepts a Phoenix `{:safe, iodata}` tuple or a value already marked with
    this function. Phoenix accepts the returned value when Phoenix HTML is installed.

        iex> data = %{"link" => Braces.HTML.safe(~s(<a href="/">Home</a>))}
        iex> Braces.render_to_string("{{ link }}", data, language: :jinja)
        {:ok, ~s(<a href="/">Home</a>)}
    """
    @spec safe(iodata() | {:safe, iodata()} | safe_html()) :: safe_html()
    defdelegate safe(iodata), to: Braces.SafeString, as: :new

    @doc """
    Renders a template and returns `{:safe, iodata}` for HTML insertion. Accepts
    compiled templates, source with a `:language` option, and parsed Handlebars IR.
    Liquid and HubL source use HTML autoescaping by default here. Compiled templates use
    the escaping options chosen at compilation.

    Use with trusted template source and trusted raw fragments. The result includes
    any markup the template emits directly and any output for which escaping was
    disabled.
    """
    def render!(template, data, opts \\ [])

    def render!(%Braces.IR{language: :handlebars} = ir, data, opts),
      do: {:safe, Braces.Handlebars.render!(ir, data, opts)}

    def render!(source, data, opts) when is_binary(source) do
      opts =
        if opts[:language] in [:liquid, :hubl],
          do: Keyword.put_new(opts, :escape, true),
          else: opts

      {:safe, Braces.render!(source, data, opts)}
    end

    def render!(template, data, opts), do: {:safe, Braces.render!(template, data, opts)}
  end
end
