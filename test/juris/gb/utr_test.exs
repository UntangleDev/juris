defmodule Juris.GB.UtrTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Utr

  doctest Utr

  describe "compact/1" do
    test "normalises case and removes ASCII spaces" do
      assert Utr.compact(" k 22345 67890 ") == "K2234567890"
    end

    test "does not silently remove other separators" do
      assert Utr.compact("22345-67890K") == "22345-67890K"
      assert Utr.compact("22345\t67890K") == "22345\t67890K"
    end

    test "raises for a non-string or an invalid UTF-8 binary" do
      assert_raise ArgumentError, fn -> Utr.compact(nil) end
      assert_raise ArgumentError, fn -> Utr.compact(<<255>>) end
    end
  end

  describe "validate/1" do
    test "accepts HMRC's valid UTR fixtures" do
      valid = [
        "2234567890K",
        "2108834503K",
        "1097172564K",
        "2234567890",
        "K2234567890",
        "1097172564k",
        "k1097172564"
      ]

      for value <- valid do
        assert {:ok, _canonical} = Utr.validate(value)
      end
    end

    test "returns the canonical form and preserves the K position" do
      assert Utr.validate(" 22345 67890 k ") == {:ok, "2234567890K"}
      assert Utr.validate(" k 22345 67890 ") == {:ok, "K2234567890"}
    end

    test "accepts only the calculated check digit for a body" do
      accepted_check_digits =
        for check_digit <- 0..9,
            Utr.valid?(Integer.to_string(check_digit) <> "234567890") do
          check_digit
        end

      assert accepted_check_digits == [2]
    end

    test "rejects malformed strings" do
      malformed = [
        "",
        "123456",
        "inv@lid123K",
        "1nv@l-d~&*!",
        "1234567890E",
        "12345678905",
        "1097172564KZ",
        "K1097172564K",
        "1234567890123",
        "22345-67890K",
        "22345\t67890K"
      ]

      for value <- malformed do
        assert {:error, %Error{reason: :invalid_structure}} = Utr.validate(value)
      end
    end

    test "rejects invalid checksums" do
      for value <- ["1234567890", "1234567890K", "5550000621"] do
        assert {:error, %Error{reason: :invalid_checksum}} = Utr.validate(value)
      end
    end

    test "rejects non-string input without copying it into the error" do
      assert {:error, %Error{reason: :invalid_type, message: message}} = Utr.validate(nil)
      refute message =~ "nil"
    end

    test "rejects invalid UTF-8" do
      assert {:error, %Error{reason: :invalid_encoding}} = Utr.validate(<<255>>)
    end
  end

  describe "validate!/1 and valid?/1" do
    test "return canonical and boolean results" do
      assert Utr.validate!("22345 67890 k") == "2234567890K"
      assert Utr.valid?("2108834503")
      refute Utr.valid?("1234567890")
      refute Utr.valid?(nil)
    end

    test "validate!/1 raises a redacted Juris.Error" do
      error = assert_raise Error, fn -> Utr.validate!("1234567890") end

      assert error.reason == :invalid_checksum
      assert Exception.message(error) =~ "correct the identifier"
      refute Exception.message(error) =~ "1234567890"
    end
  end

  describe "format/1" do
    test "uses HMRC's compact display form" do
      assert Utr.format("22345 67890 k") == {:ok, "2234567890K"}
      assert Utr.format("k 22345 67890") == {:ok, "K2234567890"}
    end

    test "returns the validation error" do
      assert {:error, %Error{reason: :invalid_checksum}} = Utr.format("1234567890")
    end
  end
end
