defmodule Juris.GB.SdltReference do
  @moduledoc """
  Normalises and validates a Stamp Duty Land Tax transaction reference.

  An SDLT transaction reference has eleven characters: nine digits, `M`, and
  a check letter. HMRC calculates the check letter with a modulus-23 check.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation.

  This module does not check whether HMRC issued the reference, whether a
  transaction exists, whether tax is due, or whether the reference belongs to
  a person or organisation.

  [HMRC payment guidance](https://www.gov.uk/guidance/pay-stamp-duty-land-tax)
  establishes the public structure. The checksum and fixtures come from HMRC's
  [`domain` reference checker](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala)
  and
  [reference checker tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/referencechecker/ModulusCheckerSpec.scala).

  ## Examples

      iex> Juris.GB.SdltReference.validate("123 456 789 ma")
      {:ok, "123456789MA"}

      iex> Juris.GB.SdltReference.format("918273645mv")
      {:ok, "918273645MV"}

      iex> {:error, error} = Juris.GB.SdltReference.validate("123456789MB")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error
  alias Juris.GB.Modulus23

  @weights [6, 7, 8, 9, 10, 5, 4, 3, 2]

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces and changes ASCII letters to uppercase. It
  leaves all other characters unchanged. It raises `ArgumentError` when the
  input is not a valid UTF-8 string. Pass external input to `validate/1` when
  the caller needs a matchable error.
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
  Validates an SDLT transaction reference and returns its compact form.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, digits, supplied_check_letter} <- validate_structure(canonical),
         :ok <- validate_checksum(digits, supplied_check_letter) do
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
  Validates an SDLT transaction reference and returns its compact form.

  Raises `Juris.Error` when validation fails. Use `validate/1` for external
  input that can be invalid.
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
  Validates an SDLT transaction reference and returns its display form.

  HMRC displays the reference without separators, so the display form is the
  validated compact value.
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

  defp validate_structure(<<digits::binary-size(9), ?M, check_letter>>)
       when check_letter in ?A..?Z do
    if ascii_digits?(digits) do
      {:ok, digits, check_letter}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp validate_checksum(digits, supplied_check_letter) do
    expected = Modulus23.check_character(digits, @weights, &digit_value/1)

    if supplied_check_letter == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the SDLT transaction reference checksum does not match; correct the identifier and try again"
      )
    end
  end

  defp digit_value(digit), do: digit - ?0

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected nine digits, M, and a check letter; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
