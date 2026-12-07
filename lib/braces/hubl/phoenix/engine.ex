if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.HubL.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for HubL files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, hubl: Braces.HubL.Phoenix.Engine

    `emails/welcome.html.hubl` becomes a `welcome/1` function whose assigns are the
    template's data: `{{ contact.firstname }}` reads `@contact`. It's compiled with your module, so a template that can't be
    rendered fails the build at its line. It renders as `Braces.HubL.render/3` does, with its built-in filters.
    Values are HTML-escaped in HTML formats, and written as they are in others.
    A module's relative path can point to a file or a directory containing `module.html`.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name),
      do: Braces.Phoenix.compile(path, name, Braces.HubL, "HubL")
  end
end
