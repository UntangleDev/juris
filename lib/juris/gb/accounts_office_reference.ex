defmodule Juris.GB.AccountsOfficeReference do
  @moduledoc """
  Normalises and validates an HMRC Accounts Office reference.

  An Accounts Office reference has thirteen characters: three digits, `P`, a
  check letter, and eight alphanumeric positions. Current HMRC service guidance
  describes those positions as eight digits or seven digits followed by `X`.
  HMRC's reference checker also contains valid legacy fixtures with another
  final letter. This module preserves that tested form. HMRC applies a
  modulus-23 checksum and additional rules to references that start with `961`.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, slashes, or
  other punctuation.

  This module does not check whether HMRC issued the reference, whether it is
  active, or whether it belongs to an employer.

  The structure comes from HMRC's
  [Accounts Office reference pattern](https://design.tax.service.gov.uk/hmrc-design-patterns/accounts-office-reference/).
  The checksum and `961` rules come from HMRC's
  [`domain` reference checker](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala).

  ## Examples

      iex> Juris.GB.AccountsOfficeReference.validate("123 pw 12345678")
      {:ok, "123PW12345678"}

      iex> Juris.GB.AccountsOfficeReference.format("853pw0076584x")
      {:ok, "853PW0076584X"}

      iex> {:error, error} = Juris.GB.AccountsOfficeReference.validate("000PL00000000")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error
  alias Juris.GB.Modulus23

  @weights [9, 10, 11, 12, 0, 8, 7, 6, 5, 4, 3, 2, 1]
  @letter_values %{
    ?A => 33,
    ?B => 34,
    ?C => 35,
    ?D => 36,
    ?E => 37,
    ?F => 38,
    ?G => 39,
    ?H => 40,
    ?J => 42,
    ?K => 43,
    ?L => 44,
    ?M => 45,
    ?N => 46,
    ?P => 48,
    ?Q => 49,
    ?R => 50,
    ?S => 51,
    ?T => 52,
    ?U => 56,
    ?V => 54,
    ?W => 55,
    ?X => 41,
    ?Y => 47,
    ?Z => 53
  }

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
  Validates an Accounts Office reference and returns its compact form.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         :ok <- validate_structure(canonical),
         :ok <- validate_961_rules(canonical),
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
  Validates an Accounts Office reference and returns its compact form.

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
  Validates an Accounts Office reference and returns its display form.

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

  defp validate_structure(<<office::binary-size(3), ?P, check_letter, serial::binary-size(8)>>)
       when check_letter in ?A..?Z do
    if ascii_digits?(office) and valid_serial?(serial) do
      :ok
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp valid_serial?(serial), do: ascii_alphanumeric?(serial)

  defp validate_961_rules(<<"961P", _check_letter, ?0, _::binary-size(6), ?X>>), do: :ok

  defp validate_961_rules(<<"961P", _check_letter, first_serial_digit, _::binary-size(6), ?X>>)
       when first_serial_digit != ?0 do
    error(
      :invalid_structure,
      "a 961 reference that ends in X must have 0 after its check letter; correct the value and try again"
    )
  end

  defp validate_961_rules(<<"961P", _check_letter, serial::binary-size(8)>>) do
    if ascii_digits?(serial) do
      :ok
    else
      error(
        :invalid_structure,
        "a 961 reference without a final X must end in eight digits; correct the value and try again"
      )
    end
  end

  defp validate_961_rules(_canonical), do: :ok

  defp validate_checksum(canonical) do
    expected = Modulus23.check_character(canonical, @weights, &character_value/1)

    if :binary.at(canonical, 4) == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the Accounts Office reference checksum does not match; correct the identifier and try again"
      )
    end
  end

  defp character_value(character) when character in ?0..?9, do: character - ?0

  defp character_value(character) when character in ?A..?Z,
    do: Map.get(@letter_values, character, character - ?A + 10)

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
      "expected three digits, P, a check letter, and eight alphanumeric positions; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
