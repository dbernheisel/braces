if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Django.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for Django files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines, django: Braces.Django.Phoenix.Engine

    It works as `Braces.Jinja.Phoenix.Engine` does, converting with `Braces.Django.convert/2`:
    `emails/welcome.html.django` becomes a `welcome/1` function, compiled with your module, so
    a template that can't be converted fails the build at its line. Values are HTML-escaped in
    HTML formats, and written as they are in others.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name),
      do: Braces.Phoenix.compile(path, name, Braces.Django, "Django", [Braces.Filters])
  end
end
