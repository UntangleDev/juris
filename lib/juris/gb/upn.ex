defmodule Juris.GB.Upn do
  @moduledoc """
  Normalises and validates an English Unique Pupil Number (UPN).

  A UPN has thirteen characters. Its first character is a modulus-23 check
  letter. The next three digits identify a local authority. The following
  positions identify the pupil. A temporary UPN can contain a final letter.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation.

  This module validates the current Department for Education check-letter,
  character, and local-authority rules. It does not check whether a school or
  authority issued the UPN, whether it is temporary or current, or whether it
  belongs to a pupil.

  The rules come from the Department for Education's current
  [technical specification](https://www.gov.uk/government/publications/key-stage-2-teacher-assessment-data-collection-technical-specification/2026-key-stage-2-teacher-assessment-technical-specification)
  and
  [UPN guidance](https://www.gov.uk/government/publications/unique-pupil-numbers).

  ## Examples

      iex> Juris.GB.Upn.validate("x001 80001701a")
      {:ok, "X00180001701A"}

      iex> Juris.GB.Upn.format("l001800017011")
      {:ok, "L001800017011"}

      iex> {:error, error} = Juris.GB.Upn.validate("A001800017011")
      iex> error.reason
      :invalid_checksum
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @check_letters "ABCDEFGHJKLMNPQRTUVWXYZ"
  @weights Enum.to_list(2..13)
  @authority_ranges [
    1..5,
    201..213,
    301..320,
    330..336,
    340..344,
    350..359,
    370..373,
    380..384,
    390..394,
    420..420,
    660..681,
    701..708,
    800..803,
    805..808,
    810..813,
    815..816,
    820..823,
    825..826,
    830..831,
    835..841,
    845..846,
    850..852,
    855..857,
    860..861,
    865..896,
    908..909,
    916..916,
    919..919,
    921..921,
    925..926,
    928..929,
    931..931,
    933..933,
    935..938,
    940..943
  ]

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
  Validates a UPN and returns its canonical compact representation.

  The function accepts permanent and temporary UPNs. The error does not
  contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, body, supplied_check_letter, authority_code} <- validate_structure(canonical),
         :ok <- validate_authority_code(authority_code),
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
  Validates a UPN and returns its canonical compact representation.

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
  Validates a UPN and returns its display form.

  DfE systems exchange UPNs without separators, so the display form is the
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

  defp validate_structure(
         <<check_letter, authority::binary-size(3), middle::binary-size(8), final_character>>
       ) do
    with true <- allowed_check_letter?(check_letter),
         true <- ascii_digits?(authority),
         true <- ascii_digits?(middle),
         true <- allowed_final_character?(final_character) do
      body = authority <> middle <> <<final_character>>
      {:ok, body, check_letter, String.to_integer(authority)}
    else
      false -> invalid_structure_error()
    end
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp allowed_check_letter?(letter), do: :binary.match(@check_letters, <<letter>>) != :nomatch

  defp allowed_final_character?(character) when character in ?0..?9, do: true
  defp allowed_final_character?(letter), do: allowed_check_letter?(letter)

  defp validate_authority_code(code) do
    if Enum.any?(@authority_ranges, &(code in &1)) do
      :ok
    else
      error(
        :invalid_authority_code,
        "the UPN local-authority code is not in the current DfE set; correct the code and try again"
      )
    end
  end

  defp validate_checksum(body, supplied_check_letter) do
    weighted_sum =
      body
      |> :binary.bin_to_list()
      |> Enum.zip(@weights)
      |> Enum.reduce(0, fn {character, weight}, sum ->
        sum + character_value(character) * weight
      end)

    expected = :binary.at(@check_letters, rem(weighted_sum, 23))

    if supplied_check_letter == expected do
      :ok
    else
      error(
        :invalid_checksum,
        "the UPN check letter does not match; correct the identifier and try again"
      )
    end
  end

  defp character_value(character) when character in ?0..?9, do: character - ?0

  defp character_value(letter) do
    {index, 1} = :binary.match(@check_letters, <<letter>>)
    index
  end

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected a thirteen-character UPN with permitted check and final characters; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
