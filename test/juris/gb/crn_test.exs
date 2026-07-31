defmodule Juris.GB.CrnTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Crn

  doctest Crn

  test "accepts and pads numeric CRNs" do
    assert {:ok, "12345678"} = Crn.validate("12345678")
    assert {:ok, "00012345"} = Crn.validate("12345")
    assert {:ok, "00000001"} = Crn.validate("1")
  end

  test "accepts documented two-letter prefixes" do
    for crn <- ["SC123456", "NI123456", "OC123456", "SO123456", "FC123456", "RS123456"] do
      assert {:ok, ^crn} = Crn.validate(crn)
      assert Crn.valid?(crn)
    end
  end

  test "accepts the pre-partition R prefix" do
    assert {:ok, "R0000001"} = Crn.validate("R1")
    assert {:ok, "R0000001"} = Crn.validate("R0000001")
  end

  test "normalises case, ASCII spaces, and prefixed leading zeroes" do
    assert Crn.compact(" sc 1234 ") == "SC001234"
    assert {:ok, "SC001234"} = Crn.validate("sc 1234")
  end

  test "rejects unknown authority prefixes" do
    assert {:error, %Error{reason: :forbidden_prefix}} = Crn.validate("ZZ123456")
    refute Crn.valid?("ZZ123456")
  end

  test "rejects malformed values" do
    for value <- ["", "123456789", "SC1234567", "S1234567", "SC12-456", "£C123456"] do
      assert {:error, %Error{reason: :invalid_structure}} = Crn.validate(value)
    end
  end

  test "formats the canonical eight-character value" do
    assert {:ok, "00012345"} = Crn.format("12345")
    assert {:ok, "SC001234"} = Crn.format("sc 1234")
    assert {:error, %Error{reason: :forbidden_prefix}} = Crn.format("ZZ123456")
  end

  test "validate! returns or raises" do
    assert Crn.validate!("sc1234") == "SC001234"
    assert_raise Error, fn -> Crn.validate!("ZZ123456") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = Crn.validate(nil)
    assert {:error, %Error{reason: :invalid_encoding}} = Crn.validate(<<255>>)
    assert_raise ArgumentError, fn -> Crn.compact(nil) end
    assert_raise ArgumentError, fn -> Crn.compact(<<255>>) end
  end
end
