defmodule Juris.GB.EoriTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Eori
  alias Juris.GB.Vrn

  doctest Eori

  describe "compact/1" do
    test "normalises the prefix and removes ASCII spaces" do
      assert Eori.compact(" gb 123 456 789 001 ") == "GB123456789001"
    end

    test "does not silently remove other separators" do
      assert Eori.compact("GB-123456789001") == "GB-123456789001"
      assert Eori.compact("GB\t123456789001") == "GB\t123456789001"
    end

    test "raises for a non-string or an invalid UTF-8 binary" do
      assert_raise ArgumentError, fn -> Eori.compact(nil) end
      assert_raise ArgumentError, fn -> Eori.compact(<<255>>) end
    end
  end

  describe "validate/1" do
    test "accepts GB and XI EORIs" do
      assert Eori.validate("GB123456789001") == {:ok, "GB123456789001"}
      assert Eori.validate("XI123456789001") == {:ok, "XI123456789001"}
    end

    test "returns the canonical form after normalisation" do
      assert Eori.validate(" xi 123 456 789 000 ") == {:ok, "XI123456789000"}
    end

    test "does not require a VRN checksum or a 000 branch suffix" do
      refute Vrn.valid?("123456789")
      assert Eori.valid?("GB123456789001")
      assert Eori.valid?("GB987654321999")
    end

    test "rejects other country prefixes" do
      for prefix <- ~w(FR IE XU) do
        assert {:error, %Error{reason: :forbidden_prefix}} =
                 Eori.validate(prefix <> "123456789001")
      end
    end

    test "rejects malformed strings" do
      malformed = [
        "",
        "1234",
        "GB12345678901",
        "GB1234567890010",
        "G1234567890012",
        "G1123456789001",
        "GB12345678900A",
        "GB-123456789001",
        "GB\t123456789001"
      ]

      for value <- malformed do
        assert {:error, %Error{reason: :invalid_structure}} = Eori.validate(value)
      end
    end

    test "rejects non-string and invalid UTF-8 input" do
      assert {:error, %Error{reason: :invalid_type, message: message}} = Eori.validate(nil)
      refute message =~ "nil"

      assert {:error, %Error{reason: :invalid_encoding}} = Eori.validate(<<255>>)
    end
  end

  describe "validate!/1 and valid?/1" do
    test "return canonical and boolean results" do
      assert Eori.validate!("gb 123 456 789 001") == "GB123456789001"
      assert Eori.valid?("XI123456789001")
      refute Eori.valid?("FR123456789001")
      refute Eori.valid?(nil)
    end

    test "validate!/1 raises a redacted Juris.Error" do
      error = assert_raise Error, fn -> Eori.validate!("FR123456789001") end

      assert error.reason == :forbidden_prefix
      assert Exception.message(error) =~ "correct the first two letters"
      refute Exception.message(error) =~ "FR123456789001"
    end
  end

  describe "format/1" do
    test "uses HMRC's compact display form" do
      assert Eori.format("gb 123 456 789 001") == {:ok, "GB123456789001"}
      assert Eori.format("xi123456789001") == {:ok, "XI123456789001"}
    end

    test "returns the validation error" do
      assert {:error, %Error{reason: :forbidden_prefix}} =
               Eori.format("FR123456789001")
    end
  end
end
