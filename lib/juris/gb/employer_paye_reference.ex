defmodule Juris.GB.EmployerPayeReference do
  @moduledoc """
  Normalises and validates the structure of an Employer PAYE reference.

  An Employer PAYE reference has a three-digit HMRC office number, `/`, and
  an employer reference of up to seven ASCII letters or digits. HMRC can
  allocate both system-generated and legacy manual references, so this module
  accepts the complete documented alphanumeric range instead of only the
  newer system-generated form.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters. It preserves the required slash and
  does not remove tabs, hyphens, or other punctuation.

  HMRC publishes no offline checksum for this identifier. Validation therefore
  proves structure only. It does not check issuance, status, the office number,
  or assignment to an employer.

  The structure comes from HMRC's
  [Employer PAYE reference pattern](https://design.tax.service.gov.uk/hmrc-design-patterns/employer-paye-reference/)
  and
  [PAYE Manual](https://www.gov.uk/hmrc-internal-manuals/paye-manual/paye055).

  ## Examples

      iex> Juris.GB.EmployerPayeReference.validate("123 / ab456")
      {:ok, "123/AB456"}

      iex> Juris.GB.EmployerPayeReference.format("123/a246")
      {:ok, "123/A246"}

      iex> {:error, error} = Juris.GB.EmployerPayeReference.validate("12/AB456")
      iex> error.reason
      :invalid_structure
  """

  @behaviour Juris.Identifier

  alias Juris.Error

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
  Validates an Employer PAYE reference and returns its compact form.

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
  Validates an Employer PAYE reference and returns its compact form.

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
  Validates an Employer PAYE reference and returns its display form.

  The display form preserves the slash between the office number and employer
  reference.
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

  defp validate_structure(<<office::binary-size(3), ?/, reference::binary>>)
       when byte_size(reference) in 1..7 do
    if ascii_digits?(office) and ascii_alphanumeric?(reference) do
      :ok
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp ascii_alphanumeric?(<<>>), do: true

  defp ascii_alphanumeric?(<<character, rest::binary>>)
       when character in ?0..?9 or character in ?A..?Z,
       do: ascii_alphanumeric?(rest)

  defp ascii_alphanumeric?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected a three-digit office number, a slash, and up to seven letters or digits; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
