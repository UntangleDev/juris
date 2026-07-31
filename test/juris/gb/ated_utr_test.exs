defmodule Juris.GB.AtedUtrTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.AtedUtr

  doctest AtedUtr

  @valid_utrs ~w(
    XN1200000100001
    XTAT00000100001
    XLAT00000654321
    XWAT00000123456
    XFAT00000273810
    XPAT00000765098
  )

  test "validates both HMRC structures and checksum fixtures" do
    for utr <- @valid_utrs do
      assert {:ok, ^utr} = AtedUtr.validate(utr)
      assert AtedUtr.valid?(utr)
    end
  end

  test "normalises case and ASCII spaces" do
    assert AtedUtr.compact(" xn12 00000 100001 ") == "XN1200000100001"
    assert {:ok, "XLAT00000654321"} = AtedUtr.validate("xlat 00000 654321")
  end

  test "rejects malformed prefixes, zero blocks, bodies, and lengths" do
    for value <- [
          "",
          "AN1200000100001",
          "X11200000100001",
          "XN1210000100001",
          "XN1200000A00001",
          "XTAT0000A100001",
          "XTAT00000A00001",
          "XN120000010000",
          "XN12000001000011"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} = AtedUtr.validate(value)
    end
  end

  test "rejects invalid check letters" do
    for value <- ["XB1200000100001", "XBAT00000100001"] do
      assert {:error, %Error{reason: :invalid_checksum}} = AtedUtr.validate(value)
      refute AtedUtr.valid?(value)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "XTAT00000100001"} = AtedUtr.format("xTAT 00000 100001")
    assert {:error, %Error{reason: :invalid_checksum}} = AtedUtr.format("XBAT00000100001")
  end

  test "validate! returns or raises" do
    assert AtedUtr.validate!("xn1200000100001") == "XN1200000100001"
    assert_raise Error, fn -> AtedUtr.validate!("XB1200000100001") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = AtedUtr.validate(%{})
    assert {:error, %Error{reason: :invalid_encoding}} = AtedUtr.validate(<<255>>)
    assert_raise ArgumentError, fn -> AtedUtr.compact(%{}) end
    assert_raise ArgumentError, fn -> AtedUtr.compact(<<255>>) end
  end
end
