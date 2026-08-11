defmodule Juris.GB.Utr do
  @moduledoc """
  Normalises, validates, and formats a UK Unique Taxpayer Reference (UTR).

  This module validates the ten-digit UTR supported by HMRC's reference
  checker. The first digit is a check digit. A Self Assessment UTR can also
  have `K` at the start or end. The `K` is not part of the checksum.

  Normalisation changes ASCII `k` to `K` and removes ASCII spaces. It does not
  change non-ASCII letters or remove tabs, hyphens, punctuation, or extra
  digits.

  [HMRC service design guidance](https://design.tax.service.gov.uk/hmrc-design-patterns/unique-taxpayer-reference/)
  also describes thirteen-digit references. The reviewed HMRC checksum source
  does not establish how to validate that shape, so this module refuses it. It
  does not check issuance, status, tax type, or assignment to a taxpayer.

  The checksum rules and fixtures come from HMRC's
  [`domain` reference checker](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala)
  and
  [reference checker tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/referencechecker/ModulusCheckerSpec.scala).

  ## Examples

      iex> Juris.GB.Utr.validate("22345 67890 k")
      {:ok, "2234567890K"}

      iex> Juris.GB.Utr.format("k 22345 67890")
      {:ok, "K2234567890"}

      iex> {:error, error} = Juris.GB.Utr.validate("1234567890")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @weights [6, 7, 8, 9, 10, 5, 4, 3, 2]
  @check_digits "21987654321"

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
  Validates a UTR and returns its canonical compact representation.

  The function accepts any term so that external input produces a matchable
  `Juris.Error`. For a string, it applies the same normalisation as
  `compact/1` before it validates the result.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, checksum_input} <- validate_structure(canonical),
         :ok <- validate_checksum(checksum_input) do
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
  Validates a UTR and returns its canonical compact representation.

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
  Validates a UTR and returns its display form.

  HMRC examples show a UTR without separators. The display form is therefore
  the validated compact value, with an optional uppercase `K` preserved.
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

  defp validate_structure(<<?K, digits::binary-size(10)>>), do: validate_digits(digits)
  defp validate_structure(<<digits::binary-size(10), ?K>>), do: validate_digits(digits)
  defp validate_structure(<<digits::binary-size(10)>>), do: validate_digits(digits)

  defp validate_structure(_value) do
    invalid_structure_error()
  end

  defp validate_digits(digits) do
    if ascii_digits?(digits) do
      {:ok, digits}
    else
      invalid_structure_error()
    end
  end

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp validate_checksum(<<supplied_check_digit, body::binary-size(9)>>) do
    weighted_sum =
      body
      |> :binary.bin_to_list()
      |> Enum.zip(@weights)
      |> Enum.reduce(0, fn {digit, weight}, sum ->
        sum + (digit - ?0) * weight
      end)

    expected_check_digit = :binary.at(@check_digits, rem(weighted_sum, 11))

    if supplied_check_digit == expected_check_digit do
      :ok
    else
      error(
        :invalid_checksum,
        "the UTR checksum does not match; correct the identifier and try again"
      )
    end
  end

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected ten digits with an optional K at either end; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
