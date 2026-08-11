defmodule Juris.GB.OtherTaxReference do
  @moduledoc """
  Normalises and validates an HMRC Other Tax reference.

  An Other Tax reference has fourteen or fifteen characters and starts with
  `X`. Its second character is a modulus-23 check letter. The fourteen-character
  form has one alphanumeric character followed by eleven digits after the
  check letter. The fifteen-character form has thirteen alphanumeric
  characters after the check letter.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation.

  This module does not identify the tax, penalty, or settlement behind the
  reference. It does not check issuance, payment status, or ownership.

  Current
  [HMRC payment guidance](https://www.gov.uk/guidance/pay-taxes-penalties-or-enquiry-settlements)
  establishes the public lengths and `X` prefix. The complete structure,
  checksum, and fixtures come from HMRC's
  [`domain` reference checker](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/referencechecker/ReferenceChecker.scala)
  and
  [reference checker tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/referencechecker/ModulusCheckerSpec.scala).

  ## Examples

      iex> Juris.GB.OtherTaxReference.validate("xa 012345678901")
      {:ok, "XA012345678901"}

      iex> Juris.GB.OtherTaxReference.format("xp00catinthehat")
      {:ok, "XP00CATINTHEHAT"}

      iex> {:error, error} = Juris.GB.OtherTaxReference.validate("XF093624679222")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error
  alias Juris.GB.Modulus23

  @weights [0, 0, 9, 10, 11, 12, 13, 8, 7, 6, 5, 4, 3, 2, 1]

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
  Validates an Other Tax reference and returns its compact form.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, supplied_check_letter} <- validate_structure(canonical),
         :ok <- validate_checksum(canonical, supplied_check_letter) do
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
  Validates an Other Tax reference and returns its compact form.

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
  Validates an Other Tax reference and returns its display form.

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

  defp validate_structure(<<?X, check_letter, first_body_character, digits::binary-size(11)>>)
       when check_letter in ?A..?Z do
    if ascii_alphanumeric?(<<first_body_character>>) and ascii_digits?(digits) do
      {:ok, check_letter}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(<<"X", check_letter, body::binary-size(13)>>)
       when check_letter in ?A..?Z do
    if ascii_alphanumeric?(body) do
      {:ok, check_letter}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp validate_checksum(canonical, supplied_check_letter) do
    expected = Modulus23.check_character(canonical, @weights, &character_value/1)

    if supplied_check_letter == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the Other Tax reference checksum does not match; correct the identifier and try again"
      )
    end
  end

  defp character_value(character) when character in ?0..?9, do: character - ?0
  defp character_value(character) when character in ?A..?Z, do: character - ?A + 33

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
      "expected a fourteen- or fifteen-character alphanumeric reference with its required X prefix; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
