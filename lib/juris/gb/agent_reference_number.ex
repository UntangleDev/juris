defmodule Juris.GB.AgentReferenceNumber do
  @moduledoc """
  Normalises and validates an HMRC Agent Reference Number (ARN).

  An ARN has four letters followed by seven digits. The last three letters of
  the prefix are `ARN`; the first letter is a modulus-23 check character.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation.

  This module does not check whether HMRC issued the ARN, whether the related
  agent services account is active, or whether the ARN belongs to an agent.

  HMRC's
  [Agent Update](https://www.gov.uk/government/publications/agent-update-issue-115/issue-115-of-agent-update)
  establishes the current public length and composition. The prefix semantics,
  checksum, and fixtures come from HMRC's pinned
  [`AgentBusinessUtr`](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/AgentBusinessUtr.scala)
  implementation and
  [tests](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/test/scala/uk/gov/hmrc/domain/AgentBusinessUtrSpec.scala).

  ## Examples

      iex> Juris.GB.AgentReferenceNumber.validate("jarn 1234567")
      {:ok, "JARN1234567"}

      iex> Juris.GB.AgentReferenceNumber.format("barn7654321")
      {:ok, "BARN7654321"}

      iex> {:error, error} = Juris.GB.AgentReferenceNumber.validate("BARN1234567")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error
  alias Juris.GB.Modulus23

  @weights [9, 10, 11, 12, 13, 8, 7, 6, 5, 4]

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
  Validates an ARN and returns its canonical compact representation.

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
  Validates an ARN and returns its canonical compact representation.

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
  Validates an ARN and returns its display form.

  HMRC displays the ARN without separators, so the display form is the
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

  defp validate_structure(<<check_letter, "ARN", digits::binary-size(7)>>)
       when check_letter in ?A..?Z do
    if ascii_digits?(digits) do
      {:ok, "ARN" <> digits, check_letter}
    else
      invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp validate_checksum(body, supplied_check_letter) do
    expected = Modulus23.check_character(body, @weights, &character_value/1)

    if supplied_check_letter == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the ARN checksum does not match; correct the identifier and try again"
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
      "expected a check letter, ARN, and seven digits; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
