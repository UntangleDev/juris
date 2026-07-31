defmodule Juris.GB.AccountsOfficeReferenceTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.AccountsOfficeReference

  doctest AccountsOfficeReference

  @valid_references ~w(
    123PW12345678
    450PE00923437
    120PY19064375
    450PA0096437K
    853PW0076584X
    846PS00928342
    961PA0045782X
    961PF10305739
    123PH45678900
  )

  @invalid_checksums ~w(
    000PL00000000
    120PA12697495
    846PT00568772
    820PB0091254X
  )

  test "validates HMRC checksum fixtures" do
    for reference <- @valid_references do
      assert {:ok, ^reference} = AccountsOfficeReference.validate(reference)
      assert AccountsOfficeReference.valid?(reference)
    end
  end

  test "normalises case and ASCII spaces" do
    assert AccountsOfficeReference.compact(" 123 pw 12345678 ") == "123PW12345678"

    assert {:ok, "853PW0076584X"} =
             AccountsOfficeReference.validate("853 pw 0076584 x")
  end

  test "rejects malformed values" do
    for value <- ["", "1234", "123XH4!@£900", "123PW12345678Z", "123PW1234567_"] do
      assert {:error, %Error{reason: :invalid_structure}} =
               AccountsOfficeReference.validate(value)
    end
  end

  test "rejects a 961 X form without the required zero" do
    assert {:error, %Error{reason: :invalid_structure}} =
             AccountsOfficeReference.validate("961PA1145782X")
  end

  test "rejects letters in a 961 form that does not end in X" do
    assert {:error, %Error{reason: :invalid_structure}} =
             AccountsOfficeReference.validate("961PF1030573Q")
  end

  test "rejects invalid checksums" do
    for reference <- @invalid_checksums do
      assert {:error, %Error{reason: :invalid_checksum}} =
               AccountsOfficeReference.validate(reference)

      refute AccountsOfficeReference.valid?(reference)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "853PW0076584X"} = AccountsOfficeReference.format("853 pw 0076584x")

    assert {:error, %Error{reason: :invalid_checksum}} =
             AccountsOfficeReference.format("000PL00000000")
  end

  test "validate! returns or raises" do
    assert AccountsOfficeReference.validate!("123pw12345678") == "123PW12345678"

    assert_raise Error, fn -> AccountsOfficeReference.validate!("000PL00000000") end
  end

  test "handles invalid types and encodings without copying the value" do
    assert {:error, %Error{reason: :invalid_type, message: type_message}} =
             AccountsOfficeReference.validate(123)

    refute String.contains?(type_message, "123")

    invalid_utf8 = <<255>>

    assert {:error, %Error{reason: :invalid_encoding, message: encoding_message}} =
             AccountsOfficeReference.validate(invalid_utf8)

    refute String.contains?(encoding_message, inspect(invalid_utf8))

    assert_raise ArgumentError, fn -> AccountsOfficeReference.compact(123) end
    assert_raise ArgumentError, fn -> AccountsOfficeReference.compact(invalid_utf8) end
  end
end
