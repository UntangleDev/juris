# Changelog

This project follows [Semantic Versioning](https://semver.org/).

## Unreleased

- Restrict identifier case normalisation to ASCII letters so that Unicode case
  mappings cannot produce a plausible ASCII identifier.
- Add structural validation for UK passport numbers.

## 0.4.0 - 2026-08-01

- Add the `Juris.Identifier` behaviour and apply it to every identifier module.

## 0.3.0 - 2026-08-01

- Add Accounts Office, SDLT, ATED, Other Tax, and agent reference checksum validation.
- Add structural validation for Employer PAYE references and pension administrator and practitioner IDs.
- Add Company Registration Number normalisation and prefix validation.
- Add NHS number checksum validation and canonical display formatting.
- Add UPN check-letter and local-authority validation.
- Add stable errors for reserved values and invalid embedded authority codes.

## 0.2.0 - 2026-07-31

- Add UTR validation with HMRC's modulus-11 checksum.
- Add VRN validation with HMRC's base and add-55 modulo-97 checksums.
- Add GB and XI EORI validation.

## 0.1.0 - 2026-07-31

- Add the `Juris.GB.Nino` normalisation, validation, and formatting API.
- Add stable, matchable validation errors with `Juris.Error`.
- Add the Hex package metadata and project quality checks.
- Add a pinned Nix development shell and direnv entry point.
