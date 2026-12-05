if Code.ensure_loaded?(Phoenix.Component) do
  defmodule Braces.Handlebars.HTML do
    @moduledoc """
    Handlebars rendered as safe HTML for Phoenix. Only defined when `phoenix_live_view` is
    installed.

    Values are escaped as Handlebars.js escapes them, and the result is written as HTML,
    escaped once:

        {Braces.Handlebars.HTML.render!(@template, @data)}

        <Braces.Handlebars.HTML.render template={@email.body} data={@recipient} />
    """

    use Phoenix.Component

    @doc """
    Renders as `Braces.Handlebars.render!/3` does, as safe HTML: `{:safe, iodata}`.
    """
    def render!(template, data, opts \\ []),
      do: {:safe, Braces.Handlebars.render!(template, data, opts)}

    attr :template, :any,
      required: true,
      doc: """
      A `Braces.Handlebars.Template` from `Braces.Handlebars.compile/2` or `~HBS`, an AST from
      `Braces.Handlebars.parse/2`, or Handlebars source, parsed on each render.
      """

    attr :data, :any, default: %{}, doc: "The data, as `Braces.Handlebars.render/3` takes it."
    attr :strict, :boolean, default: false, doc: "Makes a missing value an error."

    slot :error,
      doc: """
      Rendered with the `Braces.Handlebars.ParseError` or `Braces.Handlebars.RenderError` when the template
      doesn't parse or can't be rendered. Without it, the error is raised.
      """

    @doc """
    A function component that renders a Handlebars template in HEEx, such as a stored email
    template previewed in a LiveView.
    """
    def render(assigns) do
      case render_template(assigns.template, assigns.data, strict: assigns.strict) do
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

    defp render_template(source, data, opts) when is_binary(source) do
      with {:ok, template} <- Braces.Handlebars.compile(source),
           do: Braces.Handlebars.render(template, data, opts)
    end

    defp render_template(template, data, opts), do: Braces.Handlebars.render(template, data, opts)
  end
end
