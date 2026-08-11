defmodule Juris.GB.Eori do
  @moduledoc """
  Normalises, validates, and formats a UK EORI number.

  A UK EORI has the prefix `GB` or `XI` followed by twelve digits. `GB` applies
  to customs activities in Great Britain. `XI` applies to customs activities
  in Northern Ireland.

  Normalisation changes ASCII prefix letters to uppercase and removes ASCII
  spaces. It does not change non-ASCII letters or remove tabs, hyphens, or
  other punctuation.

  A UK EORI has no published checksum. For a VAT-registered business, its first
  nine digits usually match its VRN. A non-VAT-registered business receives an
  independently generated number, so this module does not apply the VRN
  checksum or require a `000` branch suffix. It does not check issuance, status,
  customs eligibility, or assignment to a business.

  HMRC's [`domain` EORI type](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/Eori.scala)
  establishes the `GB` structure. Current
  [HMRC EORI guidance](https://www.gov.uk/guidance/economic-operators-registration-and-identification-eori/introduction)
  also establishes the `XI` form.

  ## Examples

      iex> Juris.GB.Eori.validate("gb 123 456 789 001")
      {:ok, "GB123456789001"}

      iex> Juris.GB.Eori.format("xi123456789001")
      {:ok, "XI123456789001"}

      iex> {:error, error} = Juris.GB.Eori.validate("FR123456789001")
      iex> error.reason
      :forbidden_prefix
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @permitted_prefixes ["GB", "XI"]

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
  Validates a UK EORI and returns its canonical compact representation.

  The function accepts any term so that external input produces a matchable
  `Juris.Error`. For a string, it applies the same normalisation as
  `compact/1` before it validates the result.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, prefix} <- validate_structure(canonical),
         :ok <- validate_prefix(prefix) do
      # HMRC defines no checksum for UK EORIs. Applying the VRN checksum would
      # reject EORIs that HMRC generates for businesses without VAT registration.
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
  Validates a UK EORI and returns its canonical compact representation.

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
  Validates a UK EORI and returns its display form.

  HMRC publishes UK EORI examples without separators. The display form is
  therefore the validated compact value.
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

  defp validate_structure(<<prefix::binary-size(2), digits::binary-size(12)>>) do
    if ascii_letters?(prefix) and ascii_digits?(digits) do
      {:ok, prefix}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp ascii_letters?(<<first, second>>),
    do: first in ?A..?Z and second in ?A..?Z

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp validate_prefix(prefix) when prefix in @permitted_prefixes, do: :ok

  defp validate_prefix(_prefix) do
    error(
      :forbidden_prefix,
      "expected a GB or XI prefix; correct the first two letters and try again"
    )
  end

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected two letters followed by twelve digits; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
