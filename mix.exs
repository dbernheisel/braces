defmodule Handlebars.MixProject do
  use Mix.Project

  @generated_parsers ["lib/handlebars/combinators.ex"]

  def project do
    [
      app: :handlebars,
      version: "0.1.0",
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases()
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
      {:solid, "~> 1.4", optional: true},
      {:stream_data, "~> 1.1", only: :test}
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
