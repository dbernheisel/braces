if Code.ensure_loaded?(Phoenix.Component) do
  defmodule Braces.HTML do
    @moduledoc """
    Templates in any language rendered as safe HTML for Phoenix, such as a stored email
    template previewed in a LiveView. Only defined when `phoenix_live_view` is installed.

    Values are escaped as the template's language escapes them, and the result is written as
    HTML, escaped once:

        {Braces.HTML.render!(@template, @data)}

        <Braces.HTML.render template={@email.body} language={:liquid} data={@recipient} />
    """

    use Phoenix.Component

    @doc """
    Renders a compiled template in any language as `Braces.render!/3` does, as safe HTML:
    `{:safe, iodata}`.
    """
    def render!(template, data, opts \\ []), do: {:safe, Braces.render!(template, data, opts)}

    attr :template, :any,
      required: true,
      doc: """
      A compiled template in any language, from its module's `compile/2` or its sigil, or
      source, compiled on each render, in the `language` given.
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
    A function component that renders a template in any language in HEEx.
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

    defp render_template(source, language, data, opts) when is_binary(source) do
      case language do
        nil ->
          raise ArgumentError, "Braces.HTML.render/1 needs a language for template source"

        :handlebars ->
          with {:ok, template} <- Braces.Handlebars.compile(source),
               do: Braces.Handlebars.render(template, data, opts)

        :mustache ->
          Braces.Mustache.render(source, data, opts)

        language ->
          apply(Braces.__module__(language), :render, [source, data, opts])
      end
    end

    defp render_template(%Braces.Handlebars.AST.Program{} = ast, _language, data, opts),
      do: Braces.Handlebars.render(ast, data, opts)

    defp render_template(template, _language, data, opts), do: Braces.render(template, data, opts)
  end
end
