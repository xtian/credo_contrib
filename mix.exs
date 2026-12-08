defmodule CredoContrib.MixProject do
  use Mix.Project

  @github_url "https://github.com/xtian/credo_contrib"
  @version "0.3.0"

  def project do
    [
      app: :credo_contrib,
      version: @version,
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),

      # Hex
      description: description(),
      package: package(),

      # Docs
      name: "CredoContrib",
      docs: [
        main: "readme",
        extras: ["README.md", "CHANGELOG.md", "LICENSE.md"],
        source_ref: "v#{@version}",
        source_url: @github_url
      ]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  def cli do
    [preferred_envs: ["coveralls.html": :test, ci: :test, coveralls: :test]]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:credo, "~> 1.7"},

      #
      # Development tools
      #

      {:dialyxir, "~> 1.0", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:ex_dna, "~> 1.0", only: [:dev, :test], runtime: false},
      {:ex_slop, "~> 0.4", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18", only: [:dev, :test]},
      {:jump_credo_checks, "~> 0.4", only: [:dev, :test], runtime: false},
      {:llamex, github: "dmitriid/llamex", only: [:dev, :test], depth: 1, runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false},
      {:oeditus_credo, "~> 0.11", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      ci: [
        "hex.audit",
        "deps.audit",
        "format --check-formatted",
        "compile --all-warnings --warnings-as-errors",
        # Runs before `credo`, which leaves Credo's processes up and breaks starting the :credo app
        "test",
        "credo",
        "dialyzer",
        "ex_dna --min-mass 40 --normalize-pipes"
      ],
      # Credo doesn't compile the project, so its own checks would otherwise be stale or missing
      credo: ["compile", "credo"]
    ]
  end

  def description do
    """
    A set of community-maintained checks for the Credo static analysis tool.
    Many of the checks are implementations of rules from
    https://github.com/christopheradams/elixir_style_guide.
    """
  end

  def package do
    [
      maintainers: ["Christian Wesselhoeft"],
      licenses: ["ISC"],
      links: %{
        "Changelog" => "#{@github_url}/blob/master/CHANGELOG.md",
        "GitHub" => @github_url
      }
    ]
  end
end
