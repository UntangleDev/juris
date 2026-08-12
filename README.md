# Juris

[![Hex.pm](https://img.shields.io/hexpm/v/juris.svg)](https://hex.pm/packages/juris)
[![HexDocs](https://img.shields.io/badge/hex-docs-blue.svg)](https://hexdocs.pm/juris)
[![CI](https://github.com/UntangleDev/juris/actions/workflows/ci.yml/badge.svg)](https://github.com/UntangleDev/juris/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/UntangleDev/juris/blob/main/LICENSE)

Juris is a pure Elixir library that parses, normalises, formats, and validates
jurisdiction-specific administrative identifiers. Modules use ISO 3166-1
alpha-2 namespaces so that each jurisdiction owns its rules.

The GB namespace contains tax, company, identity, health, and education
identifiers used in the United Kingdom. Some identifiers apply to one nation or
administrative system. Each module states its exact boundary.

Juris performs offline validation only. A successful result means that the
input has the required form. It does not prove that an authority issued the
identifier or that the identifier belongs to a person or organisation.

## Installation

Add `juris` to `mix.exs` after the package is released:

```elixir
def deps do
  [
    {:juris, "~> 0.4.0"}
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

Juris.GB.AccountsOfficeReference.validate("123 pw 12345678")
# => {:ok, "123PW12345678"}

Juris.GB.Crn.validate("sc 1234")
# => {:ok, "SC001234"}

Juris.GB.PassportNumber.validate("123 456 789")
# => {:ok, "123456789"}

Juris.GB.NhsNumber.format("450-557-7104")
# => {:ok, "450 557 7104"}

Juris.GB.Upn.validate("x001 80001701a")
# => {:ok, "X00180001701A"}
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

Every identifier module implements the `Juris.Identifier` behaviour. Code that
selects an identifier type at runtime can use that behaviour as its module
contract. The behaviour checks the callback surface at compile time. Each
identifier module still owns its rules and display form.

`compact/1` only normalises. Most modules remove ASCII spaces and change ASCII
letters to uppercase. They leave non-ASCII letters unchanged.
`Juris.GB.NhsNumber` also removes documented hyphen separators.
`Juris.GB.Crn` adds required leading zeroes. No module removes tabs or
arbitrary punctuation. Use `validate/1` when the input can be invalid.

There is no public `normalise/1` alias. `compact/1` is the single public
normalisation operation. Identifier-specific normalisation remains an internal
concern.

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

`Juris.GB.AccountsOfficeReference`, `Juris.GB.SdltReference`,
`Juris.GB.AtedUtr`, `Juris.GB.OtherTaxReference`, and
`Juris.GB.AgentReferenceNumber` apply the identifier-specific HMRC modulus-23
rules. The Accounts Office validator preserves tested legacy alphanumeric forms
that are broader than the current service design example.

`Juris.GB.EmployerPayeReference`, `Juris.GB.PsaId`, and `Juris.GB.PspId`
validate documented structure only because HMRC publishes no offline checksum
for those identifiers.

`Juris.GB.Crn` returns an eight-character Company Registration Number. It adds
leading zeroes and validates documented authority prefixes. A CRN has no
published checksum.

`Juris.GB.PassportNumber` requires nine digits. It validates structure only.
It does not verify issuance, passport status, ownership, or the separate
machine-readable zone check digit.

`Juris.GB.NhsNumber` validates the NHS modulus-11 check digit, refuses reserved
sentinel values, and formats the result in the `3 3 4` display form. It applies
to England, Wales, and the Isle of Man. It does not validate Scottish CHI or
Northern Ireland Health and Care numbers.

`Juris.GB.Upn` validates the Department for Education check letter, permitted
characters, and current local-authority codes for English Unique Pupil Numbers.
It accepts permanent and temporary UPN structures.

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

The additional HMRC checks use the same pinned `domain` revision, including
its [`AtedUtr`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/AtedUtr.scala),
[`AgentBusinessUtr`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/AgentBusinessUtr.scala),
[`PsaId`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/PsaId.scala), and
[`PspId`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/PspId.scala)
types. Current HMRC service patterns define the public names and display forms.

CRN rules use the HMRC
[Company Registration Number glossary](https://www.gov.uk/hmrc-internal-manuals/cotax-manual/com100)
and the Companies House
[URI customer guide](https://assets.publishing.service.gov.uk/government/uploads/system/uploads/attachment_data/file/809682/uniformResourceIdentifiersCustomerGuide.pdf).

UK passport number structure uses HM Passport Office's
[basic passport checks](https://www.gov.uk/government/publications/basic-passport-checks/basic-passport-checks-accessible)
and current
[DVLA identity guidance](https://www.gov.uk/id-for-driving-licence).

NHS number rules use the NHS England
[NHS number guidance](https://digital.nhs.uk/services/personal-demographics-service/nhs-number)
and data standard. UPN rules use the Department for Education
[technical specification](https://www.gov.uk/government/publications/key-stage-2-teacher-assessment-data-collection-technical-specification/2026-key-stage-2-teacher-assessment-technical-specification).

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
