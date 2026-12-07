defmodule Braces.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/dbernheisel/braces"
  @generated_parsers [
    "lib/braces/handlebars/combinators.ex",
    "lib/braces/parser/combinators.ex"
  ]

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
      {:tz, "~> 0.28", only: :test},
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
        "guides/playground.livemd",
        "guides/rendering.md",
        "guides/layouts.md",
        "guides/helpers-and-partials.md",
        "guides/compiled-templates.md",
        "guides/parser.md",
        "guides/compatibility.md",
        "guides/security.md"
      ],
      groups_for_extras: [
        Converting: ["guides/conversions.md", "guides/email-providers.md"],
        "Conversion recipes": [
          "guides/liquid-to-handlebars.md",
          "guides/handlebars-to-liquid.md"
        ],
        Integrations: ["guides/phoenix.md", "guides/swoosh.md"],
        Templates: [
          "guides/playground.livemd",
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
        "Template languages": [
          Braces.Handlebars,
          Braces.Mustache,
          Braces.Liquid,
          Braces.Jinja,
          Braces.Django,
          Braces.Nunjucks,
          Braces.Twig,
          Braces.Tera,
          Braces.HubL,
          Braces.Mailchimp,
          Braces.Mustachio
        ],
        Phoenix: [
          Braces.HTML,
          Braces.Django.Phoenix.Engine,
          Braces.Handlebars.Phoenix.Engine,
          Braces.HubL.Phoenix.Engine,
          Braces.Jinja.Phoenix.Engine,
          Braces.Liquid.Phoenix.Engine,
          Braces.Mailchimp.Phoenix.Engine,
          Braces.Mustache.Phoenix.Engine,
          Braces.Mustachio.Phoenix.Engine,
          Braces.Nunjucks.Phoenix.Engine,
          Braces.Tera.Phoenix.Engine,
          Braces.Twig.Phoenix.Engine
        ],
        Helpers: [
          Braces.Helpers,
          Braces.Django.Helpers,
          Braces.Handlebars.ConversionHelpers,
          Braces.Handlebars.Helpers,
          Braces.Handlebars.Helpers.Options,
          Braces.HubL.Helpers,
          Braces.Jinja.Helpers,
          Braces.Liquid.Helpers,
          Braces.Mailchimp.Helpers,
          Braces.Twig.Helpers,
          Braces.SendGrid
        ],
        Errors: [Braces.ParseError, Braces.RenderError, Braces.ConversionError],
        Tooling: [Braces.Formatter],
        "Compiled templates": [Braces.IR, Braces.Template]
      ]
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
