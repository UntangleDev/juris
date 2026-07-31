defmodule Juris.Identifier do
  @moduledoc """
  Defines the common public contract for identifier modules.

  Every identifier module implements this behaviour. The behaviour lets callers
  accept an identifier module as a runtime choice without depending on a
  jurisdiction or identifier type.

  The callbacks define function availability and return shapes. They do not make
  different identifier types interchangeable. Each implementation owns its
  normalisation, structure, semantic rules, checksum, and display format.

  This behaviour does not prove that an authority issued an identifier or that
  the identifier belongs to a person or organisation.
  """

  alias Juris.Error

  @doc """
  Returns the canonical compact representation without validating the value.

  An implementation must accept a valid UTF-8 string. It must raise
  `ArgumentError` for another input type or invalid UTF-8. Use `validate/1` for
  external input that can be invalid.
  """
  @callback compact(value :: String.t()) :: String.t()

  @doc """
  Validates a value and returns its canonical compact representation.

  An implementation must accept any term. It must return a matchable
  `Juris.Error` when the value is invalid.
  """
  @callback validate(value :: term()) :: {:ok, String.t()} | {:error, Error.t()}

  @doc """
  Validates a value and returns its canonical compact representation.

  An implementation must raise the same `Juris.Error` that `validate/1` returns
  when the value is invalid.
  """
  @callback validate!(value :: term()) :: String.t()

  @doc """
  Returns `true` exactly when `validate/1` succeeds.
  """
  @callback valid?(value :: term()) :: boolean()

  @doc """
  Validates a value and returns its canonical display representation.

  An implementation must return the same validation error as `validate/1` when
  the value is invalid. The display representation can equal the compact
  representation when the identifier has no separate display form.
  """
  @callback format(value :: term()) :: {:ok, String.t()} | {:error, Error.t()}
end
