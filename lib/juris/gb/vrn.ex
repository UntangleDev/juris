defmodule Juris.GB.Vrn do
  @moduledoc """
  Normalises, validates, and formats a UK VAT registration number (VRN).

  A VRN has nine digits. The final two digits are check digits. HMRC accepts
  both the base modulo-97 calculation and the variant that adds 55 before the
  modulo operation.

  HMRC's `Vrn` persistence type also reads an obsolete five-digit Mongo value.
  That value is not a UK VRN, so this module refuses it and uses HMRC's VAT
  reference checker for validation.

  Normalisation removes ASCII spaces. It does not remove a `GB` or `XI` prefix,
  tabs, hyphens, or other punctuation. Use `Juris.GB.Eori` for a UK EORI. This
  module does not check issuance, VAT registration status, or assignment to a
  business.

  The checksum rules and fixtures come from HMRC's
  [`domain` reference checker](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala)
  and
  [reference checker tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/referencechecker/ModulusCheckerSpec.scala).

  ## Examples

      iex> Juris.GB.Vrn.validate("101 7476 96")
      {:ok, "101747696"}

      iex> Juris.GB.Vrn.format("101747641")
      {:ok, "101 7476 41"}

      iex> {:error, error} = Juris.GB.Vrn.validate("123456789")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @weights [8, 7, 6, 5, 4, 3, 2]

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces. It leaves all other characters unchanged.
  It raises `ArgumentError` when the input is not a valid UTF-8 string. Pass
  external input to `validate/1` when the caller needs a matchable error.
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
  Validates a VRN and returns its canonical compact representation.

  The function accepts any term so that external input produces a matchable
  `Juris.Error`. For a string, it applies the same normalisation as
  `compact/1` before it validates the result.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         :ok <- validate_structure(canonical),
         :ok <- validate_checksum(canonical) do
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
  Validates a VRN and returns its canonical compact representation.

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
  Validates a VRN and returns its standard grouped display form.

  The result has the form `999 9999 99`. The function returns the same
  validation errors as `validate/1`.
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value) do
    case validate(value) do
      {:ok, canonical} -> {:ok, display(canonical)}
      {:error, error} -> {:error, error}
    end
  end

  defp normalise(value), do: String.replace(value, " ", "")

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

  defp validate_structure(
         <<digit_1, digit_2, digit_3, digit_4, digit_5, digit_6, digit_7, digit_8, digit_9>>
       )
       when digit_1 in ?0..?9 and digit_2 in ?0..?9 and digit_3 in ?0..?9 and
              digit_4 in ?0..?9 and digit_5 in ?0..?9 and digit_6 in ?0..?9 and
              digit_7 in ?0..?9 and digit_8 in ?0..?9 and digit_9 in ?0..?9 do
    :ok
  end

  defp validate_structure(_value) do
    error(
      :invalid_structure,
      "expected nine digits; correct the value and try again"
    )
  end

  defp validate_checksum(
         <<digit_1, digit_2, digit_3, digit_4, digit_5, digit_6, digit_7, check_digit_1,
           check_digit_2>>
       ) do
    weighted_sum =
      [digit_1, digit_2, digit_3, digit_4, digit_5, digit_6, digit_7]
      |> Enum.zip(@weights)
      |> Enum.reduce(0, fn {digit, weight}, sum ->
        sum + (digit - ?0) * weight
      end)

    supplied_check_digits = (check_digit_1 - ?0) * 10 + check_digit_2 - ?0

    if checksum_matches?(weighted_sum, supplied_check_digits) or
         checksum_matches?(weighted_sum + 55, supplied_check_digits) do
      :ok
    else
      error(
        :invalid_checksum,
        "the VRN checksum does not match; correct the identifier and try again"
      )
    end
  end

  # HMRC subtracts 97 only while the sum is greater than 97. A sum of exactly
  # 97 therefore produces check digits 00 and must not be reduced to zero.
  defp checksum_matches?(weighted_sum, supplied_check_digits) do
    97 - reduce_weighted_sum(weighted_sum) == supplied_check_digits
  end

  defp reduce_weighted_sum(weighted_sum) when weighted_sum > 97 do
    reduce_weighted_sum(weighted_sum - 97)
  end

  defp reduce_weighted_sum(weighted_sum), do: weighted_sum

  defp display(<<group_1::binary-size(3), group_2::binary-size(4), group_3::binary-size(2)>>) do
    "#{group_1} #{group_2} #{group_3}"
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
