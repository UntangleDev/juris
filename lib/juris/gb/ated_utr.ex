defmodule Juris.GB.AtedUtr do
  @moduledoc """
  Normalises and validates an Annual Tax on Enveloped Dwellings UTR.

  An ATED UTR has fifteen characters, starts with `X`, and contains a
  modulus-23 check letter in its second position. HMRC supports a numeric
  legacy form and a form that contains `AT`.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation.

  This module does not check whether HMRC issued the UTR, whether it is active,
  whether an ATED return exists, or whether it belongs to an organisation.

  Current
  [HMRC ATED return guidance](https://www.gov.uk/government/publications/stld-annual-tax-on-enveloped-dwellings-ated/annual-tax-on-enveloped-dwellings-returns-guidance)
  establishes the public identifier. Its complete structures, checksum, and
  fixtures come from HMRC's pinned
  [`AtedUtr`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/AtedUtr.scala)
  implementation and
  [tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/domain/AtedUtrSpec.scala).

  ## Examples

      iex> Juris.GB.AtedUtr.validate("xn12 00000 100001")
      {:ok, "XN1200000100001"}

      iex> Juris.GB.AtedUtr.format("xlat00000654321")
      {:ok, "XLAT00000654321"}

      iex> {:error, error} = Juris.GB.AtedUtr.validate("XB1200000100001")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error
  alias Juris.GB.Modulus23

  @weights [9, 10, 11, 12, 13, 8, 7, 6, 5, 4, 3, 2, 1]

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
  Validates an ATED UTR and returns its canonical compact representation.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, body, supplied_check_letter} <- validate_structure(canonical),
         :ok <- validate_checksum(body, supplied_check_letter) do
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
  Validates an ATED UTR and returns its canonical compact representation.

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
  Validates an ATED UTR and returns its display form.

  HMRC displays the UTR without separators, so the display form is the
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

  # The AT form must run first because the broader legacy shape also matches
  # its byte layout before the body checks the two variable positions.
  defp validate_structure(<<?X, check_letter, "AT00000", serial::binary-size(6)>> = canonical)
       when check_letter in ?A..?Z do
    if ascii_digits?(serial) do
      body_and_check_letter(canonical)
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(
         <<?X, check_letter, first_two::binary-size(2), "00000", serial::binary-size(6)>> =
           canonical
       )
       when check_letter in ?A..?Z do
    if ascii_digits?(first_two) and ascii_digits?(serial) do
      body_and_check_letter(canonical)
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp body_and_check_letter(<<_prefix, check_letter, body::binary-size(13)>>),
    do: {:ok, body, check_letter}

  defp validate_checksum(body, supplied_check_letter) do
    expected = Modulus23.check_character(body, @weights, &character_value/1)

    if supplied_check_letter == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the ATED UTR checksum does not match; correct the identifier and try again"
      )
    end
  end

  defp character_value(character) when character in ?0..?9, do: character - ?0
  defp character_value(character) when character in ?A..?Z, do: character - ?A + 33

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected a fifteen-character ATED UTR with its required X prefix and zero block; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
