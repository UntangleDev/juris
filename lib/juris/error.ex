defmodule Juris.Error do
  @moduledoc """
  Describes an identifier validation failure.

  Match the `reason` field in program code. Show the `message` field to a
  person who can correct the input. The reasons are stable parts of the public
  API.

  Error values do not contain the rejected identifier. This prevents routine
  exception reports and logs from copying an administrative identifier.

  The reasons have these meanings:

    * `:invalid_type` - the input is not a string.
    * `:invalid_encoding` - the input is not valid UTF-8 text.
    * `:invalid_structure` - the normalised value has the wrong shape.
    * `:forbidden_prefix` - the identifier authority excludes the prefix.
    * `:invalid_suffix` - the identifier authority excludes the suffix.
    * `:invalid_authority_code` - the embedded authority code is not permitted.
    * `:reserved_value` - the value is reserved and is not an identifier.
    * `:invalid_checksum` - the identifier has a checksum and it does not match.

  An identifier module returns only the reasons that apply to that identifier.
  For example, `Juris.GB.Nino` cannot return `:invalid_checksum` because a NINO
  has no checksum rule.
  """

  @typedoc "A stable category for a validation failure."
  @type reason ::
          :invalid_type
          | :invalid_encoding
          | :invalid_structure
          | :forbidden_prefix
          | :invalid_suffix
          | :invalid_authority_code
          | :reserved_value
          | :invalid_checksum

  @typedoc "A validation error with a machine-readable reason."
  @type t :: %__MODULE__{
          reason: reason(),
          message: String.t()
        }

  @enforce_keys [:reason, :message]
  defexception [:reason, :message]
end
