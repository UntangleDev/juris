defmodule Juris.GB.PsaIdTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.PsaId

  doctest PsaId

  test "accepts HMRC structural fixtures" do
    for id <- ["A1234567", "B1234567", "A0123456"] do
      assert {:ok, ^id} = PsaId.validate(id)
      assert PsaId.valid?(id)
    end
  end

  test "normalises case and ASCII spaces" do
    assert PsaId.compact(" a0 123456 ") == "A0123456"
    assert {:ok, "A0123456"} = PsaId.validate("a0 123456")
  end

  test "rejects malformed values" do
    for value <- ["", "12345678", "AA234567", "A123456", "A12345678", "A12345B7"] do
      assert {:error, %Error{reason: :invalid_structure}} = PsaId.validate(value)
      refute PsaId.valid?(value)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "A0123456"} = PsaId.format("a0 123456")
    assert {:error, %Error{reason: :invalid_structure}} = PsaId.format("12345678")
  end

  test "validate! returns or raises" do
    assert PsaId.validate!("a1234567") == "A1234567"
    assert_raise Error, fn -> PsaId.validate!("12345678") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = PsaId.validate(:id)
    assert {:error, %Error{reason: :invalid_encoding}} = PsaId.validate(<<255>>)
    assert_raise ArgumentError, fn -> PsaId.compact(:id) end
    assert_raise ArgumentError, fn -> PsaId.compact(<<255>>) end
  end
end
