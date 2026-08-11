defmodule Juris.GB.OtherTaxReferenceTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.OtherTaxReference

  doctest OtherTaxReference

  @valid_fourteen ~w(
    XA012345678901
    XDS98712398712
    XAP74589243785
    XE123456789012
    XM123995577846
    XM003425669813
  )

  @valid_fifteen ~w(
    XP00CATINTHEHAT
    XH1234567890123
    XQ0938588127545
    XK0046537877231
    XRGREENEGGS4HAM
    XM0YERTLETURTLE
  )

  @unicode_case_mappings [
    {"XDß00000000000", "XDSS00000000000"},
    {"XBı000000000000", "XBI000000000000"},
    {"XWſ000000000000", "XWS000000000000"},
    {"XJﬀ00000000000", "XJFF00000000000"},
    {"XQﬁ00000000000", "XQFI00000000000"},
    {"XAﬂ00000000000", "XAFL00000000000"},
    {"XAﬃ0000000000", "XAFFI0000000000"},
    {"XKﬄ0000000000", "XKFFL0000000000"},
    {"XNﬅ00000000000", "XNST00000000000"},
    {"XNﬆ00000000000", "XNST00000000000"}
  ]

  test "validates HMRC fixtures for both lengths" do
    for reference <- @valid_fourteen ++ @valid_fifteen do
      assert {:ok, ^reference} = OtherTaxReference.validate(reference)
      assert OtherTaxReference.valid?(reference)
    end
  end

  test "normalises case and ASCII spaces" do
    assert OtherTaxReference.compact(" xr green eggs 4 ham ") == "XRGREENEGGS4HAM"
    assert {:ok, "XM0YERTLETURTLE"} = OtherTaxReference.validate("xm0yertle turtle")
  end

  test "does not apply Unicode mappings that produce valid ASCII references" do
    for {unicode_reference, ascii_reference} <- @unicode_case_mappings do
      assert {:ok, ^ascii_reference} = OtherTaxReference.validate(ascii_reference)
      assert OtherTaxReference.compact(unicode_reference) == unicode_reference

      assert {:error, %Error{reason: :invalid_structure}} =
               OtherTaxReference.validate(unicode_reference)
    end
  end

  test "rejects malformed values" do
    for value <- [
          "",
          "123456",
          "123456789A123",
          "12345678901234",
          "X1234567890123",
          "XA12345678901_",
          "XA123456789012_"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} =
               OtherTaxReference.validate(value)
    end
  end

  test "the fourteen-character form limits its final eleven positions to digits" do
    assert {:error, %Error{reason: :invalid_structure}} =
             OtherTaxReference.validate("XA1234567890AA")
  end

  test "rejects invalid checksums" do
    for reference <- ["XF093624679222", "XW135792468123", "XJ9876543210123"] do
      assert {:error, %Error{reason: :invalid_checksum}} =
               OtherTaxReference.validate(reference)

      refute OtherTaxReference.valid?(reference)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "XP00CATINTHEHAT"} = OtherTaxReference.format("xp00 cat in the hat")

    assert {:error, %Error{reason: :invalid_checksum}} =
             OtherTaxReference.format("XF093624679222")
  end

  test "validate! returns or raises" do
    assert OtherTaxReference.validate!("xa012345678901") == "XA012345678901"
    assert_raise Error, fn -> OtherTaxReference.validate!("XF093624679222") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = OtherTaxReference.validate([])
    assert {:error, %Error{reason: :invalid_encoding}} = OtherTaxReference.validate(<<255>>)
    assert_raise ArgumentError, fn -> OtherTaxReference.compact([]) end
    assert_raise ArgumentError, fn -> OtherTaxReference.compact(<<255>>) end
  end
end
