defmodule Braces.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/dbernheisel/braces"
  @generated_parsers ["lib/braces/handlebars/combinators.ex"]

  def project do
    [
      app: :braces,
      version: @version,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      name: "Braces",
      description: description(),
      package: package(),
      source_url: @source_url,
      homepage_url: @source_url,
      docs: docs()
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  def cli do
    [preferred_envs: [precommit: :test]]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp deps do
    [
      {:nimble_parsec, "~> 1.4", only: [:dev, :test], runtime: false},
      {:phoenix_html, "~> 4.0", optional: true},
      {:phoenix_live_view, "~> 1.0", optional: true},
      {:phoenix_template, "~> 1.0", optional: true},
      {:stream_data, "~> 1.1", only: :test},
      {:ex_doc, "~> 0.40", runtime: false, warn_if_outdated: true, only: :dev}
    ]
  end

  defp description do
    "Render, compile and convert Handlebars, Mustache, Liquid, Jinja, Django, Nunjucks, " <>
      "Twig, Tera, HubL, Mailchimp and Mustachio templates, with Phoenix engines and sigils."
  end

  defp package do
    [
      licenses: ["MIT"],
      maintainers: ["David Bernheisel"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/v#{@version}/CHANGELOG.md"
      },
      files: ~w(lib guides .formatter.exs mix.exs README.md LICENSE CHANGELOG.md),
      exclude_patterns: ["lib/braces/handlebars/combinators.ex.exs"]
    ]
  end

  defp docs do
    [
      main: "readme",
      logo: "assets/docs/logo.png",
      assets: %{"assets/docs" => "assets/docs"},
      source_ref: "v#{@version}",
      extras: [
        "README.md",
        "CHANGELOG.md",
        "guides/conversions.md",
        "guides/email-providers.md",
        "guides/liquid-to-handlebars.md",
        "guides/handlebars-to-liquid.md",
        "guides/phoenix.md",
        "guides/swoosh.md",
        "guides/rendering.md",
        "guides/layouts.md",
        "guides/helpers-and-partials.md",
        "guides/compiled-templates.md",
        "guides/parser.md",
        "guides/compatibility.md",
        "guides/security.md"
      ],
      groups_for_extras: [
        Converting: [
          "guides/conversions.md",
          "guides/email-providers.md",
          "guides/liquid-to-handlebars.md",
          "guides/handlebars-to-liquid.md"
        ],
        Integrations: ["guides/phoenix.md", "guides/swoosh.md"],
        Handlebars: [
          "guides/rendering.md",
          "guides/layouts.md",
          "guides/helpers-and-partials.md",
          "guides/compiled-templates.md",
          "guides/parser.md",
          "guides/compatibility.md"
        ],
        Security: ["guides/security.md"]
      ],
      groups_for_modules: [
        Braces: [Braces, Braces.IR],
        Handlebars: [
          Braces.Handlebars,
          Braces.Handlebars.Template,
          Braces.Handlebars.Sigil,
          Braces.Handlebars.SafeString
        ],
        Helpers: [Braces.Handlebars.Helpers, Braces.Handlebars.Helpers.Options],
        Phoenix: [Braces.HTML, Braces.Handlebars.Phoenix.Engine, Braces.Handlebars.HTML],
        Mustache: [Braces.Mustache, Braces.Mustache.Template, Braces.Mustache.Phoenix.Engine],
        "Jinja family": [
          Braces.Jinja,
          Braces.Jinja.Phoenix.Engine,
          Braces.Django,
          Braces.Django.Phoenix.Engine,
          Braces.Nunjucks,
          Braces.Nunjucks.Phoenix.Engine,
          Braces.Twig,
          Braces.Twig.Phoenix.Engine,
          Braces.Tera,
          Braces.Tera.Phoenix.Engine
        ],
        Liquid: [Braces.Liquid, Braces.Liquid.Conversion, Braces.Liquid.Phoenix.Engine],
        Errors: [
          Braces.Handlebars.ParseError,
          Braces.Handlebars.RenderError,
          Braces.Mustache.ParseError,
          Braces.ConversionError,
          Braces.Liquid.Error
        ],
        "Email providers": [
          Braces.Mailchimp,
          Braces.Mustachio,
          Braces.SendGrid,
          Braces.HubL,
          Braces.Filters
        ],
        Tooling: [Braces.Handlebars.Formatter],
        AST: [Braces.Handlebars.Printer, ~r/^Braces\.Handlebars\.AST\./]
      ],
      groups_for_docs:
        for group <- ["Rendering", "Compiled templates", "Escaping", "Parsing", "Liquid"] do
          {group, &(&1[:group] == group)}
        end,
      nest_modules_by_prefix: [Braces.Handlebars.AST, Braces.Handlebars, Braces]
    ]
  end

  defp aliases do
    [
      "compile.nimble": [&generate_parsers/1, "compile"],
      precommit: [
        "compile --warnings-as-errors",
        "deps.unlock --check-unused",
        "format --check-formatted",
        "test"
      ]
    ]
  end

  defp generate_parsers(_args) do
    Enum.each(@generated_parsers, &File.rm/1)
    Enum.each(@generated_parsers, &Mix.Task.rerun("nimble_parsec.compile", [&1 <> ".exs"]))

    Mix.Task.run(
      "run",
      ["--no-compile", "--no-start", "scripts/underscore_unused_variables.exs"] ++
        @generated_parsers
    )

    Mix.Task.run("format", @generated_parsers)
  end
end
