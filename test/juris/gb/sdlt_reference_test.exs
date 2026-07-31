defmodule Juris.GB.SdltReferenceTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.SdltReference

  doctest SdltReference

  @valid_references ~w(
    123456789MA
    918273645MV
    576682142MP
    586110842MR
    143245939MZ
    345726781MA
    335626481MS
    680686481MW
    430622221MH
    222222222MQ
  )

  @invalid_checksums ~w(
    233795664MB
    946725624MQ
    848785828MB
    151617181MC
    222222222MX
  )

  test "validates HMRC checksum fixtures" do
    for reference <- @valid_references do
      assert {:ok, ^reference} = SdltReference.validate(reference)
      assert SdltReference.valid?(reference)
    end
  end

  test "normalises case and ASCII spaces" do
    assert SdltReference.compact(" 123 456 789 ma ") == "123456789MA"
    assert {:ok, "918273645MV"} = SdltReference.validate("918 273 645 mv")
  end

  test "rejects malformed values" do
    for value <- ["", "12345", "A23456789MA", "123456789DA", "123456789M2"] do
      assert {:error, %Error{reason: :invalid_structure}} = SdltReference.validate(value)
    end
  end

  test "rejects invalid checksums" do
    for reference <- @invalid_checksums do
      assert {:error, %Error{reason: :invalid_checksum}} = SdltReference.validate(reference)
      refute SdltReference.valid?(reference)
    end
  end

  test "formats the validated compact value" do
    assert {:ok, "123456789MA"} = SdltReference.format("123 456 789 ma")

    assert {:error, %Error{reason: :invalid_checksum}} =
             SdltReference.format("233795664MB")
  end

  test "validate! returns or raises" do
    assert SdltReference.validate!("123456789ma") == "123456789MA"
    assert_raise Error, fn -> SdltReference.validate!("233795664MB") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = SdltReference.validate(nil)
    assert {:error, %Error{reason: :invalid_encoding}} = SdltReference.validate(<<255>>)
    assert_raise ArgumentError, fn -> SdltReference.compact(nil) end
    assert_raise ArgumentError, fn -> SdltReference.compact(<<255>>) end
  end
end
