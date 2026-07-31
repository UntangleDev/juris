defmodule Juris.GB.NhsNumberTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.NhsNumber

  doctest NhsNumber

  test "validates published modulus-11 examples" do
    for number <- ["4505577104", "1234567881", "0100000010"] do
      assert {:ok, ^number} = NhsNumber.validate(number)
      assert NhsNumber.valid?(number)
    end
  end

  test "normalises the documented space and hyphen separators" do
    assert NhsNumber.compact("450-557-7104") == "4505577104"
    assert NhsNumber.compact("123 456 7881") == "1234567881"
    assert {:ok, "4505577104"} = NhsNumber.validate("450 557-7104")
  end

  test "rejects malformed values" do
    for value <- [
          "",
          "450557710",
          "45055771040",
          "450557710A",
          "45055A7104",
          "450.557.7104"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} = NhsNumber.validate(value)
      refute NhsNumber.valid?(value)
    end
  end

  test "rejects a mismatched check digit and a body for which no check digit exists" do
    for value <- ["4505577105", "1234567890"] do
      assert {:error, %Error{reason: :invalid_checksum}} = NhsNumber.validate(value)
    end
  end

  test "rejects reserved sentinel values even though they satisfy modulus 11" do
    for value <- ["0000000000", "9999999999"] do
      assert {:error, %Error{reason: :reserved_value}} = NhsNumber.validate(value)
      refute NhsNumber.valid?(value)
    end
  end

  test "formats a valid number in the NHS 3 3 4 form" do
    assert {:ok, "450 557 7104"} = NhsNumber.format("450-557-7104")
    assert {:error, %Error{reason: :invalid_checksum}} = NhsNumber.format("4505577105")
  end

  test "validate! returns or raises" do
    assert NhsNumber.validate!("450 557 7104") == "4505577104"
    assert_raise Error, fn -> NhsNumber.validate!("4505577105") end
  end

  test "handles invalid types and encodings without copying the value" do
    assert {:error, %Error{reason: :invalid_type, message: type_message}} =
             NhsNumber.validate(4_505_577_104)

    refute String.contains?(type_message, "4505577104")

    assert {:error, %Error{reason: :invalid_encoding}} = NhsNumber.validate(<<255>>)
    assert_raise ArgumentError, fn -> NhsNumber.compact(4_505_577_104) end
    assert_raise ArgumentError, fn -> NhsNumber.compact(<<255>>) end
  end
end
