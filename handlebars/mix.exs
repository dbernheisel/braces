defmodule Handlebars.MixProject do
  use Mix.Project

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
      {:solid, "~> 1.3", only: :test}
    ]
  end

  defp aliases do
    [
      "compile.nimble": [
        "cmd rm -f lib/handlebars/combinators.ex",
        "nimble_parsec.compile lib/handlebars/combinators.ex.exs",
        "run --no-compile --no-start scripts/underscore_unused_variables.exs lib/handlebars/combinators.ex",
        "format lib/handlebars/combinators.ex",
        "compile"
      ],
      precommit: [
        "compile --warnings-as-errors",
        "deps.unlock --check-unused",
        "format --check-formatted",
        "test"
      ]
    ]
  end
end
