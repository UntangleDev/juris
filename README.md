# Juris

[![Hex.pm](https://img.shields.io/hexpm/v/juris.svg)](https://hex.pm/packages/juris)
[![HexDocs](https://img.shields.io/badge/hex-docs-blue.svg)](https://hexdocs.pm/juris)
[![CI](https://github.com/UntangleDev/juris/actions/workflows/ci.yml/badge.svg)](https://github.com/UntangleDev/juris/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/UntangleDev/juris/blob/main/LICENSE)

Juris is a pure Elixir library that parses, normalises, formats, and validates
jurisdiction-specific administrative identifiers. Modules use ISO 3166-1
alpha-2 namespaces so that each jurisdiction owns its rules.

The GB namespace implements National Insurance numbers, Unique Taxpayer
References, VAT registration numbers, and UK EORI numbers.

Juris performs offline validation only. A successful result means that the
input has the required form. It does not prove that an authority issued the
identifier or that the identifier belongs to a person or organisation.

## Installation

Add `juris` to `mix.exs` after the package is released:

```elixir
def deps do
  [
    {:juris, "~> 0.2.0"}
  ]
end
```

Juris supports Elixir 1.15 or later. The supported baseline uses Erlang/OTP 26.
The package has no runtime dependencies and does not depend on Ecto.

## Use

Validate a string when it enters the application:

```elixir
Juris.GB.Nino.validate("ab 12 34 56 c")
# => {:ok, "AB123456C"}

Juris.GB.Utr.validate("22345 67890 k")
# => {:ok, "2234567890K"}

Juris.GB.Vrn.format("101747696")
# => {:ok, "101 7476 96"}

Juris.GB.Eori.validate("xi 123 456 789 001")
# => {:ok, "XI123456789001"}
```

Use `validate!/1` only when invalid input is exceptional:

```elixir
Juris.GB.Vrn.validate!("101747696")
# => "101747696"
```

All validation failures return `Juris.Error`. Match its `reason` field. The
error message tells a person how to correct the input and does not copy the
rejected identifier.

```elixir
{:error, %Juris.Error{reason: :invalid_checksum}} =
  Juris.GB.Vrn.validate("123456789")
```

Each identifier module provides the same public API:

```elixir
compact(value)
validate(value)
validate!(value)
valid?(value)
format(value)
```

`compact/1` only normalises. Normalisation removes ASCII spaces and changes
letters to uppercase when the identifier can contain letters. It does not
remove tabs, hyphens, or punctuation. Use `validate/1` when the input can be
invalid.

See each module's documentation for its complete contract and limits.

## Implemented rules

`Juris.GB.Nino` validates the prefix letters, excluded prefix pairs, numeric
part, and suffix. A NINO has no checksum.

`Juris.GB.Utr` validates the ten-digit UTR checksum used by HMRC's reference
checker. It accepts an optional `K` at the start or end. It refuses
thirteen-digit references because the reviewed checksum source does not
establish how to validate them.

`Juris.GB.Vrn` requires nine digits and validates HMRC's base and add-55
checksum variants. It refuses the obsolete five-digit Mongo shape that HMRC's
`Vrn` persistence type reads for backward compatibility.

`Juris.GB.Eori` accepts the UK `GB` and `XI` prefixes followed by twelve digits.
It does not apply the VRN checksum because HMRC also issues EORIs to businesses
that are not VAT registered. It does not require the final digits to be `000`.

## Rule sources

The primary source for NINO validation is HMRC's open-source
[`domain` implementation](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/Nino.scala)
and its
[NINO tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/domain/NinoSpec.scala).
The
[HMRC National Insurance Manual](https://www.gov.uk/hmrc-internal-manuals/national-insurance-manual/nim39110)
provides the administrative context.

UTR and VRN checks use HMRC's
[`ReferenceChecker`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala)
and its
[checksum fixtures](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/referencechecker/ModulusCheckerSpec.scala).

EORI structure uses HMRC's
[`domain` EORI implementation](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/Eori.scala)
and current
[HMRC EORI guidance](https://www.gov.uk/guidance/economic-operators-registration-and-identification-eori/introduction).

Juris normalises case and ASCII spaces before it applies the HMRC rules. HMRC's
value types and reference checkers do not provide that same public
normalisation contract.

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
