defmodule Juris.GB.Nino do
  @moduledoc """
  Normalises, validates, and formats a UK National Insurance number (NINO).

  A compact NINO has the form `AA999999A`. The prefix has permitted letters
  and excludes specific pairs. The suffix is `A`, `B`, `C`, or `D`.

  Normalisation changes ASCII letters to uppercase and removes ASCII spaces.
  It does not change non-ASCII letters or remove tabs, hyphens, or other
  punctuation. This narrow rule accepts the standard spaced display form
  without changing unrelated input into a plausible identifier.

  NINOs do not have a checksum rule. This module checks form, prefix, and
  suffix only. It does not check issuance, status, or assignment to a person.

  The validation rules come from HMRC's
  [`domain` NINO implementation](https://github.com/hmrc/domain/blob/bc4a37feff08a524529124f757ebcfd9f11290b7/domain-play-30/src/main/scala/uk/gov/hmrc/domain/Nino.scala)
  and the
  [HMRC National Insurance Manual](https://www.gov.uk/hmrc-internal-manuals/national-insurance-manual/nim39110).

  ## Examples

      iex> Juris.GB.Nino.validate("ab 12 34 56 c")
      {:ok, "AB123456C"}

      iex> Juris.GB.Nino.format("ab123456c")
      {:ok, "AB 12 34 56 C"}

      iex> {:error, error} = Juris.GB.Nino.validate("BG123456A")
      iex> error.reason
      :forbidden_prefix
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @forbidden_first_letters ~c"DFIQUV"
  @forbidden_second_letters ~c"DFIOQUV"
  @forbidden_prefixes ["BG", "GB", "KN", "NK", "NT", "TN", "ZZ"]

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces and changes ASCII letters to uppercase. It
  leaves all other characters unchanged. It raises `ArgumentError` when the
  input is not a valid UTF-8 string. Pass external input to `validate/1` when
  the caller needs a matchable error.

  ## Examples

      iex> Juris.GB.Nino.compact("ab 12 34 56 c")
      "AB123456C"

      iex> Juris.GB.Nino.compact("AB-12-34-56-C")
      "AB-12-34-56-C"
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
  Validates a NINO and returns its canonical compact representation.

  The function accepts any term so that external input produces a matchable
  `Juris.Error`. For a string, it applies the same normalisation as
  `compact/1` before it validates the result.

  The error does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, prefix, suffix} <- validate_structure(canonical),
         :ok <- validate_prefix(prefix),
         :ok <- validate_suffix(suffix) do
      # HMRC defines no checksum for a NINO. Ending the validation here is
      # deliberate. A no-op checksum step would imply a check that does not exist.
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
  Validates a NINO and returns its canonical compact representation.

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
  Validates a NINO and returns its standard spaced display form.

  The result has the form `AA 99 99 99 A`. The function returns the same
  validation errors as `validate/1`.

  ## Examples

      iex> Juris.GB.Nino.format("CS100700A")
      {:ok, "CS 10 07 00 A"}
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value) do
    case validate(value) do
      {:ok, canonical} -> {:ok, display(canonical)}
      {:error, error} -> {:error, error}
    end
  end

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
         <<first, second, digit_1, digit_2, digit_3, digit_4, digit_5, digit_6, suffix>>
       )
       when first in ?A..?Z and second in ?A..?Z and digit_1 in ?0..?9 and
              digit_2 in ?0..?9 and digit_3 in ?0..?9 and digit_4 in ?0..?9 and
              digit_5 in ?0..?9 and digit_6 in ?0..?9 and suffix in ?A..?Z do
    {:ok, <<first, second>>, suffix}
  end

  defp validate_structure(_value) do
    error(
      :invalid_structure,
      "expected two letters, six digits, and a final letter; correct the value and try again"
    )
  end

  defp validate_prefix(<<first, second>>)
       when first in @forbidden_first_letters or second in @forbidden_second_letters do
    forbidden_prefix_error()
  end

  defp validate_prefix(prefix) when prefix in @forbidden_prefixes do
    forbidden_prefix_error()
  end

  defp validate_prefix(_prefix), do: :ok

  defp validate_suffix(suffix) when suffix in ?A..?D, do: :ok

  defp validate_suffix(_suffix) do
    error(
      :invalid_suffix,
      "expected the final letter to be A, B, C, or D; correct the suffix and try again"
    )
  end

  defp forbidden_prefix_error do
    error(
      :forbidden_prefix,
      "the prefix is not permitted for a NINO; correct the first two letters and try again"
    )
  end

  defp display(
         <<prefix::binary-size(2), pair_1::binary-size(2), pair_2::binary-size(2),
           pair_3::binary-size(2), suffix::binary-size(1)>>
       ) do
    "#{prefix} #{pair_1} #{pair_2} #{pair_3} #{suffix}"
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
