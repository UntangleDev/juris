defmodule Juris.GB do
  @moduledoc """
  Contains validators for United Kingdom administrative identifiers.

  The namespace contains these identifier modules:

    * `Juris.GB.Nino`
    * `Juris.GB.Utr`
    * `Juris.GB.Vrn`
    * `Juris.GB.Eori`
    * `Juris.GB.AccountsOfficeReference`
    * `Juris.GB.EmployerPayeReference`
    * `Juris.GB.SdltReference`
    * `Juris.GB.AtedUtr`
    * `Juris.GB.OtherTaxReference`
    * `Juris.GB.AgentReferenceNumber`
    * `Juris.GB.PsaId`
    * `Juris.GB.PspId`
    * `Juris.GB.Crn`
    * `Juris.GB.PassportNumber`
    * `Juris.GB.NhsNumber`
    * `Juris.GB.Upn`

  Use the identifier module directly. Each module owns its normalisation,
  structural rules, identifier-specific semantics, checksum rules, and display
  format. Every module implements `Juris.Identifier`. Some identifiers apply to
  only one nation or administrative system within the namespace. Each module
  states that boundary.
  """
end
