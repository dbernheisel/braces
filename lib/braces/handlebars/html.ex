if Code.ensure_loaded?(Phoenix.Component) do
  defmodule Braces.Handlebars.HTML do
    @moduledoc """
    Handlebars rendered as safe HTML for Phoenix: `Braces.HTML` for Handlebars, which also
    takes an AST from `Braces.Handlebars.parse/2`. Only defined when `phoenix_live_view` is
    installed.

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
      Rendered with the `Braces.Handlebars.ParseError` or `Braces.Handlebars.RenderError` when
      the template doesn't parse or can't be rendered. Without it, the error is raised.
      """

    @doc """
    A function component that renders a Handlebars template in HEEx, as `Braces.HTML.render/1`.
    """
    def render(assigns) do
      assigns
      |> assign(language: :handlebars, opts: [strict: assigns.strict])
      |> Braces.HTML.render()
    end
  end
end
