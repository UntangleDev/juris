defmodule Juris.GB.NinoTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Nino

  doctest Nino

  describe "compact/1" do
    test "normalises case and removes ASCII spaces" do
      assert Nino.compact(" ab 12 34 56 c ") == "AB123456C"
    end

    test "does not silently remove other separators" do
      assert Nino.compact("AB-12-34-56-C") == "AB-12-34-56-C"
      assert Nino.compact("AB\t123456C") == "AB\t123456C"
    end

    test "raises for a non-string or an invalid UTF-8 binary" do
      assert_raise ArgumentError, fn -> Nino.compact(nil) end
      assert_raise ArgumentError, fn -> Nino.compact(<<255>>) end
    end
  end

  describe "validate/1" do
    test "accepts compact and standard display forms" do
      assert Nino.validate("AB123456C") == {:ok, "AB123456C"}
      assert Nino.validate("CS 10 07 00 A") == {:ok, "CS100700A"}
      assert Nino.validate("ZY987654C") == {:ok, "ZY987654C"}
    end

    test "accepts each permitted suffix" do
      for suffix <- ~w(A B C D) do
        assert Nino.validate("AB123456" <> suffix) == {:ok, "AB123456" <> suffix}
      end
    end

    test "does not infer a checksum from the numeric part" do
      assert Nino.validate("AB000000A") == {:ok, "AB000000A"}
      assert Nino.validate("AB999999D") == {:ok, "AB999999D"}
    end

    test "returns the canonical form after normalisation" do
      assert Nino.validate(" ab 12 34 56 c ") == {:ok, "AB123456C"}
    end

    test "rejects malformed strings" do
      malformed = [
        "",
        "    ",
        "XXX",
        "werionownadefwe",
        "@£%!)(*&^",
        "123456",
        "A123456C",
        "ABC123456C",
        "AB12345C",
        "AB1234567C",
        "AB-12-34-56-C",
        "AB\t123456C"
      ]

      for value <- malformed do
        assert {:error, %Error{reason: :invalid_structure}} = Nino.validate(value)
      end
    end

    test "rejects non-string input without copying it into the error" do
      assert {:error, %Error{reason: :invalid_type, message: message}} = Nino.validate(nil)
      refute message =~ "nil"
    end

    test "rejects invalid UTF-8" do
      assert {:error, %Error{reason: :invalid_encoding}} = Nino.validate(<<255>>)
    end

    test "rejects every forbidden first prefix letter" do
      for letter <- ~c"DFIQUV" do
        value = <<letter, ?A>> <> "123456C"
        assert {:error, %Error{reason: :forbidden_prefix}} = Nino.validate(value)
      end
    end

    test "rejects every forbidden second prefix letter" do
      for letter <- ~c"DFIOQUV" do
        value = <<?A, letter>> <> "123456C"
        assert {:error, %Error{reason: :forbidden_prefix}} = Nino.validate(value)
      end
    end

    test "rejects the forbidden prefix pairs" do
      for prefix <- ~w(BG GB KN NK NT TN ZZ) do
        assert {:error, %Error{reason: :forbidden_prefix}} =
                 Nino.validate(prefix <> "123456C")
      end
    end

    test "rejects suffixes outside A to D" do
      for suffix <- ~w(E P Z) do
        assert {:error, %Error{reason: :invalid_suffix}} =
                 Nino.validate("AB123456" <> suffix)
      end
    end
  end

  describe "validate!/1" do
    test "returns the canonical value" do
      assert Nino.validate!("ab 12 34 56 c") == "AB123456C"
    end

    test "raises a Juris.Error with a stable reason" do
      error = assert_raise Error, fn -> Nino.validate!("BG123456A") end

      assert error.reason == :forbidden_prefix
      assert Exception.message(error) =~ "correct the first two letters"
      refute Exception.message(error) =~ "BG123456A"
    end
  end

  describe "valid?/1" do
    test "returns a boolean for valid and invalid terms" do
      assert Nino.valid?("AB123456C")
      refute Nino.valid?("BG123456A")
      refute Nino.valid?(nil)
    end
  end

  describe "format/1" do
    test "returns the canonical display form" do
      assert Nino.format("cs100700a") == {:ok, "CS 10 07 00 A"}
      assert Nino.format("AB 12 34 56 C") == {:ok, "AB 12 34 56 C"}
    end

    test "returns the validation error" do
      assert {:error, %Error{reason: :invalid_suffix}} = Nino.format("AB123456E")
    end
  end
end
