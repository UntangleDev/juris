defmodule Juris.GB.NhsNumber do
  @moduledoc """
  Normalises, validates, and formats an NHS number.

  An NHS number has ten digits. The final digit is a modulus-11 check digit.
  The identifier applies to NHS records in England, Wales, and the Isle of Man.
  It is not a Scottish CHI number or a Northern Ireland Health and Care number.

  Normalisation removes ASCII spaces and hyphens. It does not remove tabs or
  other punctuation. Formatting uses the NHS `3 3 4` display form.

  The mathematically valid values `0000000000` and `9999999999` are reserved
  [sentinel values](https://digital.nhs.uk/services/personal-demographics-service/master-person-service/the-person_id-handbook/appendix)
  in NHS systems, so this module refuses them. It does not check the Personal
  Demographics Service, issuance, verification status, or assignment to a
  patient.

  NHS England documents the
  [format and display forms](https://digital.nhs.uk/services/personal-demographics-service/nhs-number).
  The NHS data standard defines the
  [modulus-11 calculation](https://v2.datadictionary.nhs.uk/data_dictionary/data_field_notes/n/nhs_number_de.asp%40shownav%3D0.html).

  ## Examples

      iex> Juris.GB.NhsNumber.validate("450-557-7104")
      {:ok, "4505577104"}

      iex> Juris.GB.NhsNumber.format("1234567881")
      {:ok, "123 456 7881"}

      iex> {:error, error} = Juris.GB.NhsNumber.validate("1234567890")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @weights [10, 9, 8, 7, 6, 5, 4, 3, 2]
  @reserved_values ["0000000000", "9999999999"]

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces and hyphens. It leaves all other
  characters unchanged. It raises `ArgumentError` when the input is not a
  valid UTF-8 string. Pass external input to `validate/1` when the caller needs
  a matchable error.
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
  Validates an NHS number and returns its ten-digit compact form.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, body, supplied_check_digit} <- validate_structure(canonical),
         :ok <- validate_reserved_value(canonical),
         :ok <- validate_checksum(body, supplied_check_digit) do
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
  Validates an NHS number and returns its ten-digit compact form.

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
  Validates an NHS number and returns its `3 3 4` display form.
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value) do
    case validate(value) do
      {:ok, <<first::binary-size(3), second::binary-size(3), final::binary-size(4)>>} ->
        {:ok, Enum.join([first, second, final], " ")}

      {:error, error} ->
        {:error, error}
    end
  end

  defp normalise(value) do
    value
    |> String.replace(" ", "")
    |> String.replace("-", "")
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

  defp validate_structure(<<body::binary-size(9), supplied_check_digit>>)
       when supplied_check_digit in ?0..?9 do
    if ascii_digits?(body) do
      {:ok, body, supplied_check_digit - ?0}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp validate_reserved_value(value) when value in @reserved_values do
    error(
      :reserved_value,
      "the value is reserved by NHS systems and is not an NHS number; enter the patient's NHS number and try again"
    )
  end

  defp validate_reserved_value(_value), do: :ok

  defp validate_checksum(body, supplied_check_digit) do
    weighted_sum =
      body
      |> :binary.bin_to_list()
      |> Enum.zip(@weights)
      |> Enum.reduce(0, fn {digit, weight}, sum -> sum + (digit - ?0) * weight end)

    case 11 - rem(weighted_sum, 11) do
      11 -> compare_check_digit(0, supplied_check_digit)
      10 -> invalid_checksum_error()
      expected -> compare_check_digit(expected, supplied_check_digit)
    end
  end

  defp compare_check_digit(expected, expected), do: :ok
  defp compare_check_digit(_expected, _supplied), do: invalid_checksum_error()

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected ten digits in an NHS number; correct the value and try again"
    )
  end

  defp invalid_checksum_error do
    error(
      :invalid_checksum,
      "the NHS number checksum does not match; correct the identifier and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
