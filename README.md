# Juris

[![Hex.pm](https://img.shields.io/hexpm/v/juris.svg)](https://hex.pm/packages/juris)
[![HexDocs](https://img.shields.io/badge/hex-docs-blue.svg)](https://hexdocs.pm/juris)
[![CI](https://github.com/UntangleDev/juris/actions/workflows/ci.yml/badge.svg)](https://github.com/UntangleDev/juris/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/UntangleDev/juris/blob/main/LICENSE)

Juris is a pure Elixir library that parses, normalises, formats, and validates
jurisdiction-specific administrative identifiers. Modules use ISO 3166-1
alpha-2 namespaces so that each jurisdiction owns its rules.

The first release implements UK National Insurance numbers in
`Juris.GB.Nino`. The planned UK scope also includes UTR, VRN, and EORI
identifiers. Those modules are not implemented yet.

Juris performs offline validation only. A successful result means that the
input has the required form. It does not prove that an authority issued the
identifier or that the identifier belongs to a person or organisation.

## Installation

Add `juris` to `mix.exs` after the package is released:

```elixir
def deps do
  [
    {:juris, "~> 0.1.0"}
  ]
end
```

Juris supports Elixir 1.15 or later. The supported baseline uses Erlang/OTP 26.
The package has no runtime dependencies and does not depend on Ecto.

## NINO use

Validate a string when it enters the application:

```elixir
Juris.GB.Nino.validate("ab 12 34 56 c")
# => {:ok, "AB123456C"}

Juris.GB.Nino.format("ab123456c")
# => {:ok, "AB 12 34 56 C"}
```

Use `validate!/1` only when invalid input is exceptional:

```elixir
Juris.GB.Nino.validate!("AB123456C")
# => "AB123456C"
```

All validation failures return `Juris.Error`. Match its `reason` field. The
error message tells a person how to correct the input and does not copy the
rejected identifier.

```elixir
{:error, %Juris.Error{reason: :forbidden_prefix}} =
  Juris.GB.Nino.validate("BG123456A")
```

`compact/1` only normalises. It changes letters to uppercase and removes ASCII
spaces. It does not remove tabs, hyphens, or punctuation. Use `validate/1` when
the input can be invalid.

See the [`Juris.GB.Nino` documentation](https://hexdocs.pm/juris/Juris.GB.Nino.html)
for the complete contract and limits.

## Rule sources

The primary source for NINO validation is HMRC's open-source
[`domain` implementation](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/Nino.scala)
and its
[NINO tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/domain/NinoSpec.scala).
The
[HMRC National Insurance Manual](https://www.gov.uk/hmrc-internal-manuals/national-insurance-manual/nim39110)
provides the administrative context.

`Juris.GB.Nino` normalises case and ASCII spaces before it applies the HMRC
rules. HMRC's `domain` validator validates its input without that separate
normalisation step.

## Boundaries

Juris does not make network requests. It does not keep a registry of issued
identifiers. It does not start processes or keep global state. Ecto integration
is outside the core package and can be added later as an optional layer.

Do not log administrative identifiers. `Juris.Error` omits rejected values, but
the application remains responsible for its input and audit logs.

## Development

Run the local checks:

```console
mix deps.get
mix format --check-formatted
mix compile --warnings-as-errors
mix credo --strict
mix test
mix dialyzer
mix docs --warnings-as-errors
mix hex.build
```

Run `nix develop` to use the pinned development toolchain. The CI workflow runs
the same checks against the supported baseline and the current project
toolchain.

## Licence

Juris is released under the
[MIT License](https://github.com/UntangleDev/juris/blob/main/LICENSE).
