defmodule Juris.MixProject do
  use Mix.Project

  @source_url "https://github.com/UntangleDev/juris"
  @version "0.2.0"

  def project do
    [
      app: :juris,
      version: @version,
      elixir: "~> 1.15",
      deps: deps(),
      description: description(),
      package: package(),
      name: "Juris",
      source_url: @source_url,
      homepage_url: @source_url,
      docs: docs()
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: :dev, runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
    ]
  end

  defp description do
    "Parse, normalise, format, and validate administrative identifiers"
  end

  defp package do
    [
      maintainers: ["Billy Grant"],
      licenses: ["MIT"],
      links: %{
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md",
        "GitHub" => @source_url,
        "HexDocs" => "https://hexdocs.pm/juris"
      },
      files: ~w(lib mix.exs README.md CHANGELOG.md LICENSE .formatter.exs)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: ["README.md", "CHANGELOG.md"]
    ]
  end
end
