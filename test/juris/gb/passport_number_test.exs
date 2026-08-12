defmodule Juris.GB.PassportNumberTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.PassportNumber

  doctest PassportNumber

  test "accepts nine-digit structures without inventing allocation rules" do
    for number <- ["123456789", "012345678", "000000000"] do
      assert {:ok, ^number} = PassportNumber.validate(number)
      assert PassportNumber.valid?(number)
    end
  end

  test "normalises ASCII spaces" do
    assert PassportNumber.compact(" 123 456 789 ") == "123456789"
    assert {:ok, "123456789"} = PassportNumber.validate("123 456 789")
  end

  test "rejects malformed values" do
    for value <- ["", "12345678", "1234567890", "A12345678", "123-456-789", "123\t456789"] do
      assert {:error, %Error{reason: :invalid_structure}} = PassportNumber.validate(value)
      refute PassportNumber.valid?(value)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "123456789"} = PassportNumber.format("123 456 789")

    assert {:error, %Error{reason: :invalid_structure}} =
             PassportNumber.format("A12345678")
  end

  test "validate! returns or raises" do
    assert PassportNumber.validate!("123 456 789") == "123456789"
    assert_raise Error, fn -> PassportNumber.validate!("A12345678") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = PassportNumber.validate(nil)
    assert {:error, %Error{reason: :invalid_encoding}} = PassportNumber.validate(<<255>>)
    assert_raise ArgumentError, fn -> PassportNumber.compact(nil) end
    assert_raise ArgumentError, fn -> PassportNumber.compact(<<255>>) end
  end
end
