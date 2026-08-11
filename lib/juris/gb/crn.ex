defmodule Juris.GB.Crn do
  @moduledoc """
  Normalises and validates the structure of a UK Company Registration Number.

  A CRN is either numeric or has an authority prefix followed by an
  alphanumeric suffix. Its canonical form has eight characters. Numeric values
  shorter than eight characters receive leading zeroes. Prefixed values receive
  leading zeroes after the prefix.

  Normalisation changes ASCII letters to uppercase, removes ASCII spaces, and
  adds required leading zeroes. It does not change non-ASCII letters or remove
  tabs, hyphens, or punctuation.

  Companies House publishes no checksum for a CRN. Validation therefore proves
  only that the value has a documented structure and prefix. It does not check
  the register, issuance, company status, entity type, or ownership.

  The structures and prefix families come from the current HMRC
  [Company Registration Number glossary](https://www.gov.uk/hmrc-internal-manuals/cotax-manual/com100)
  and the Companies House
  [URI customer guide](https://assets.publishing.service.gov.uk/government/uploads/system/uploads/attachment_data/file/809682/uniformResourceIdentifiersCustomerGuide.pdf).

  ## Examples

      iex> Juris.GB.Crn.validate("12345")
      {:ok, "00012345"}

      iex> Juris.GB.Crn.format("sc 1234")
      {:ok, "SC001234"}

      iex> {:error, error} = Juris.GB.Crn.validate("ZZ123456")
      iex> error.reason
      :forbidden_prefix
  """

  @behaviour Juris.Identifier

  alias Juris.Error

  @prefixes MapSet.new(~w(
              AC EN ES FC GE GN GS IC IP LP NA NC NF NI NL NO NP NR NV NZ
              OC RC RS SA SC SE SF SI SL SO SP SR SZ ZC
            ))

  @doc """
  Returns the canonical compact representation without validating it.

  The function removes ASCII spaces, changes ASCII letters to uppercase, and
  pads a recognised structural form to eight characters. It leaves non-ASCII
  letters unchanged. It raises `ArgumentError` when the input is not a valid
  UTF-8 string. Pass external input to `validate/1` when the caller needs a
  matchable error.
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
  Validates a CRN and returns its canonical eight-character representation.

  This function validates structure and documented prefixes only. The error
  does not contain the rejected value.
  """
  @spec validate(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def validate(value) when is_binary(value) do
    with :ok <- validate_encoding(value),
         canonical = normalise(value),
         {:ok, prefix} <- validate_structure(canonical),
         :ok <- validate_prefix(prefix) do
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
  Validates a CRN and returns its canonical eight-character representation.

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
  Validates a CRN and returns its eight-character display form.
  """
  @spec format(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def format(value), do: validate(value)

  defp normalise(value) do
    value
    |> String.replace(" ", "")
    |> String.upcase(:ascii)
    |> pad_to_canonical_length()
  end

  defp pad_to_canonical_length(value) do
    cond do
      byte_size(value) in 1..8 and ascii_digits?(value) ->
        String.pad_leading(value, 8, "0")

      prefixed_short_form?(value) ->
        <<prefix::binary-size(2), suffix::binary>> = value
        prefix <> String.pad_leading(suffix, 6, "0")

      r_short_form?(value) ->
        <<?R, suffix::binary>> = value
        "R" <> String.pad_leading(suffix, 7, "0")

      true ->
        value
    end
  end

  defp prefixed_short_form?(<<prefix::binary-size(2), suffix::binary>>)
       when byte_size(suffix) in 1..6,
       do: ascii_letters?(prefix) and ascii_alphanumeric?(suffix)

  defp prefixed_short_form?(_value), do: false

  defp r_short_form?(<<?R, suffix::binary>>) when byte_size(suffix) in 1..7,
    do: ascii_alphanumeric?(suffix)

  defp r_short_form?(_value), do: false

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

  defp validate_structure(<<digits::binary-size(8)>>) do
    if ascii_digits?(digits), do: {:ok, :numeric}, else: validate_prefixed_structure(digits)
  end

  defp validate_structure(_value), do: invalid_structure_error()

  defp validate_prefixed_structure(<<?R, suffix::binary-size(7)>>) do
    if ascii_alphanumeric?(suffix), do: {:ok, "R"}, else: invalid_structure_error()
  end

  defp validate_prefixed_structure(<<prefix::binary-size(2), suffix::binary-size(6)>>) do
    if ascii_letters?(prefix) and ascii_alphanumeric?(suffix) do
      {:ok, prefix}
    else
      invalid_structure_error()
    end
  end

  defp validate_prefix(:numeric), do: :ok
  defp validate_prefix("R"), do: :ok

  defp validate_prefix(prefix) do
    if MapSet.member?(@prefixes, prefix) do
      :ok
    else
      error(
        :forbidden_prefix,
        "the CRN prefix is not in the documented UK authority set; correct the prefix and try again"
      )
    end
  end

  defp ascii_digits?(<<>>), do: true
  defp ascii_digits?(<<digit, rest::binary>>) when digit in ?0..?9, do: ascii_digits?(rest)
  defp ascii_digits?(_value), do: false

  defp ascii_letters?(<<>>), do: true
  defp ascii_letters?(<<letter, rest::binary>>) when letter in ?A..?Z, do: ascii_letters?(rest)
  defp ascii_letters?(_value), do: false

  defp ascii_alphanumeric?(<<>>), do: true

  defp ascii_alphanumeric?(<<character, rest::binary>>)
       when character in ?0..?9 or character in ?A..?Z,
       do: ascii_alphanumeric?(rest)

  defp ascii_alphanumeric?(_value), do: false

  defp invalid_structure_error do
    error(
      :invalid_structure,
      "expected a numeric CRN or a documented authority prefix and alphanumeric suffix; correct the value and try again"
    )
  end

  defp error(reason, message), do: {:error, %Error{reason: reason, message: message}}
end
