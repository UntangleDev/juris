defmodule Juris.GB.PassportNumber do
  @moduledoc """
  Normalises and validates the structure of a UK passport number.

  A UK passport number has nine digits. Normalisation removes ASCII spaces. It
  does not remove tabs, hyphens, or other punctuation.

  This module validates structure only. It does not check whether HM Passport
  Office issued the number. It also does not check whether the passport is
  current, cancelled, lost, stolen, or assigned to a person. The passport
  number does not contain the separate machine-readable zone check digit, so
  this module cannot validate that check digit.

  The structure comes from HM Passport Office's
  [basic passport checks](https://www.gov.uk/government/publications/basic-passport-checks/basic-passport-checks-accessible)
  and current
  [DVLA identity guidance](https://www.gov.uk/id-for-driving-licence).

  ## Examples

      iex> Juris.GB.PassportNumber.validate("123 456 789")
      {:ok, "123456789"}

      iex> Juris.GB.PassportNumber.format("123456789")
      {:ok, "123456789"}
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces. It raises `ArgumentError` when the input
  is not a valid UTF-8 string.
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
  Validates a UK passport number and returns its compact form.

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
  Validates a UK passport number and returns its compact form.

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
  Validates a UK passport number and returns its display form.

  HM Passport Office displays the number without separators, so the display
  form is the compact value.
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value), do: validate(value)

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

  defp validate_structure(<<digits::binary-size(9)>>) do
    if ascii_digits?(digits), do: :ok, else: invalid_structure_error()
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected nine digits; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
