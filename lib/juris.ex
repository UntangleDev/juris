defmodule Juris do
  @moduledoc """
  Validates and formats jurisdiction-specific administrative identifiers.

  Identifier modules are grouped under an ISO 3166-1 alpha-2 namespace. Use
  the identifier module directly because each identifier has different rules.
  Every identifier module implements the `Juris.Identifier` behaviour.
  The first supported namespace is `Juris.GB`. It contains tax, company,
  health, and education identifiers used in the United Kingdom.

  Juris performs offline checks. A successful result means that the value has
  the required form. It does not prove that an authority issued the value or
  that the value belongs to a person or organisation.
  """
end
