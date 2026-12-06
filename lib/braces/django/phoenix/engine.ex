if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Django.Phoenix.Engine do
    @moduledoc """
    A `Phoenix.Template` engine for Django files. Only defined when `phoenix_template` is
    installed.

        # config/config.exs
        config :phoenix_template, :template_engines,
          django: Braces.Django.Phoenix.Engine,
          djhtml: Braces.Django.Phoenix.Engine

    With Phoenix's `embed_templates`, either `emails/welcome.djhtml` or
    `emails/welcome.html.django` becomes a `welcome/1` function. The `.djhtml`
    extension implies HTML. With `.django`, use a separate format extension, such
    as `.html.django` or `.text.django`. Values are escaped in HTML templates and
    written as they are in text templates.
    """

    @behaviour Phoenix.Template.Engine

    @impl true
    def compile(path, name) do
      opts = if Path.extname(path) == ".djhtml", do: [output: :html], else: []
      Braces.Phoenix.compile(path, name, Braces.Django, "Django", opts)
    end
  end
end
