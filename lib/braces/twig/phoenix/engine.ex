if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Twig.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for Twig files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, twig: Braces.Twig.Phoenix.Engine

    It works as `Braces.Jinja.Phoenix.Engine` does, converting with `Braces.Twig.convert/2`:
    `emails/welcome.html.twig` becomes a `welcome/1` function, compiled with your module, so
    a template that can't be converted fails the build at its line. Values are HTML-escaped in
    HTML formats, and written as they are in others.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name),
      do: Braces.Phoenix.compile(path, name, Braces.Twig, "Twig", [Braces.Filters])
  end
end
