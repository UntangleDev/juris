defmodule Juris.GB.PspIdTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.PspId

  doctest PspId

  test "accepts HMRC structural fixtures" do
    for id <- ["12345678", "01234567", "20000001"] do
      assert {:ok, ^id} = PspId.validate(id)
      assert PspId.valid?(id)
    end
  end

  test "normalises ASCII spaces" do
    assert PspId.compact(" 0123 4567 ") == "01234567"
    assert {:ok, "01234567"} = PspId.validate("0123 4567")
  end

  test "rejects malformed values" do
    for value <- ["", "1234567", "123456789", "A1234567", "1234-678"] do
      assert {:error, %Error{reason: :invalid_structure}} = PspId.validate(value)
      refute PspId.valid?(value)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "01234567"} = PspId.format("0123 4567")
    assert {:error, %Error{reason: :invalid_structure}} = PspId.format("A1234567")
  end

  test "validate! returns or raises" do
    assert PspId.validate!("1234 5678") == "12345678"
    assert_raise Error, fn -> PspId.validate!("A1234567") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = PspId.validate([])
    assert {:error, %Error{reason: :invalid_encoding}} = PspId.validate(<<255>>)
    assert_raise ArgumentError, fn -> PspId.compact([]) end
    assert_raise ArgumentError, fn -> PspId.compact(<<255>>) end
  end
end
