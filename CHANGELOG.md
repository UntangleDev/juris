# Changelog

This project follows [Semantic Versioning](https://semver.org/).

## Unreleased

## 0.2.0 - 2026-07-31

- Add UTR validation with HMRC's modulus-11 checksum.
- Add VRN validation with HMRC's base and add-55 modulo-97 checksums.
- Add GB and XI EORI validation.

## 0.1.0 - 2026-07-31

- Add the `Juris.GB.Nino` normalisation, validation, and formatting API.
- Add stable, matchable validation errors with `Juris.Error`.
- Add the Hex package metadata and project quality checks.
- Add a pinned Nix development shell and direnv entry point.
