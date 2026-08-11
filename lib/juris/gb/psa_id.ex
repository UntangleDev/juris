defmodule Juris.GB.PsaId do
  @moduledoc """
  Normalises and validates the structure of an HMRC Pension Scheme
  Administrator ID.

  A PSA ID has one ASCII letter followed by seven digits. Normalisation changes
  the ASCII letter to uppercase and removes ASCII spaces. It does not change
  non-ASCII letters or remove tabs, hyphens, or other punctuation.

  HMRC publishes no checksum for a PSA ID. Validation therefore proves
  structure only. It does not check issuance, enrolment, account status, or
  assignment to an administrator.

  The structure comes from HMRC's pinned
  [`PsaId`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/PsaId.scala)
  implementation and
  [tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/domain/PsaIdSpec.scala).

  ## Examples

      iex> Juris.GB.PsaId.validate("a0 123456")
      {:ok, "A0123456"}

      iex> Juris.GB.PsaId.format("b1234567")
      {:ok, "B1234567"}
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces and changes ASCII letters to uppercase. It
  leaves all other characters unchanged. It raises `ArgumentError` when the
  input is not a valid UTF-8 string.
  """
  @spec compact(String.t()) :: String.t()
  def compact(value) when is_binary(value) do
    if String.valid?(value) do
      normalise(value)
    else
      raise ArgumentError,
            "compact/1 expected a valid UTF-8 string; pass external input to validate/1"
    end
  end

  def compact(_value) do
    raise ArgumentError,
          "compact/1 expected a string; pass external input to validate/1"
  end

  @doc """
  Validates a PSA ID and returns its compact form.

  This function validates structure only. The error does not contain the
  rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         :ok <- validate_structure(canonical) do
      {:ok, canonical}
    end
  end

  def validate(_value) do
    error(
      :invalid_type,
      "expected a string; pass the identifier as a UTF-8 string and try again"
    )
  end

  @doc """
  Validates a PSA ID and returns its compact form.

  Raises `Juris.Error` when validation fails.
  """
  @spec validate!(term()) :: String.t()
  def validate!(value) do
    case validate(value) do
      {:ok, canonical} -> canonical
      {:error, error} -> raise error
    end
  end

  @doc """
  Returns `true` when `validate/1` succeeds and `false` otherwise.
  """
  @spec valid?(term()) :: boolean()
  def valid?(value), do: match?({:ok, _canonical}, validate(value))

  @doc """
  Validates a PSA ID and returns its display form.

  HMRC displays the ID without separators, so the display form is the compact
  value.
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value), do: validate(value)

  defp normalise(value) do
    value
    |> String.replace(" ", "")
    |> String.upcase(:ascii)
  end

  defp validate_encoding(value) do
    if String.valid?(value) do
      :ok
    else
      error(
        :invalid_encoding,
        "expected valid UTF-8 text; correct the string encoding and try again"
      )
    end
  end

  defp validate_structure(<<letter, digits::binary-size(7)>>) when letter in ?A..?Z do
    if ascii_digits?(digits), do: :ok, else: invalid_structure_error()
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected one letter followed by seven digits; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
