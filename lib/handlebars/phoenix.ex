if Code.ensure_loaded?(Phoenix.Component) do
  defmodule Handlebars.Phoenix do
    @moduledoc """
    A function component that renders a Handlebars template in HEEx, such as a stored email
    template previewed in a LiveView. Only defined when `phoenix_live_view` is installed.

        <Handlebars.Phoenix.render template={@email.body} data={@recipient} />

    Values are escaped as Handlebars.js escapes them, and the result is written as HTML,
    escaped once.
    """

    use Phoenix.Component

    attr :template, :any,
      required: true,
      doc: """
      A `Handlebars.Template` from `Handlebars.compile/2` or `~HANDLEBARS`, an AST from
      `Handlebars.parse/2`, or Handlebars source, parsed on each render.
      """

    attr :data, :any, default: %{}, doc: "The data, as `Handlebars.render/3` takes it."
    attr :strict, :boolean, default: false, doc: "Makes a missing value an error."

    slot :error,
      doc: """
      Rendered with the `Handlebars.ParseError` or `Handlebars.RenderError` when the template
      doesn't parse or can't be rendered. Without it, the error is raised.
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
      with {:ok, template} <- Handlebars.compile(source),
           do: Handlebars.render(template, data, opts)
    end

    defp render_template(template, data, opts), do: Handlebars.render(template, data, opts)
  end
end
