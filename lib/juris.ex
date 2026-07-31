defmodule Juris do
  @moduledoc """
  Validates and formats jurisdiction-specific administrative identifiers.

  Identifier modules are grouped under an ISO 3166-1 alpha-2 namespace. Use
  the identifier module directly because each identifier has different rules.
  The first supported namespace is `Juris.GB`, with modules for NINO, UTR,
  VRN, and EORI values.

  Juris performs offline checks. A successful result means that the value has
  the required form. It does not prove that an authority issued the value or
  that the value belongs to a person or organisation.
  """
end
