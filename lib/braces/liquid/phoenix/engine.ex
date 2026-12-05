if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Liquid.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for `.liquid` files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, liquid: Braces.Liquid.Phoenix.Engine

    `emails/welcome.html.liquid` becomes a `welcome/1` function whose assigns are the
    template's data: `{{ first_name }}` reads `@first_name`. It's compiled with your module,
    so a template that can't be rendered fails the build at its line. It renders as
    `Braces.Liquid.render/3` does, with the `Braces.Filters` helpers. Values are HTML-escaped
    in HTML formats, and written as they are in others.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name),
      do: Braces.Phoenix.compile(path, name, Braces.Liquid, "Liquid", [])
  end
end
