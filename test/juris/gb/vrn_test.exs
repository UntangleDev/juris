defmodule Juris.GB.VrnTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Vrn

  doctest Vrn

  describe "compact/1" do
    test "removes ASCII spaces" do
      assert Vrn.compact(" 101 7476 96 ") == "101747696"
    end

    test "does not silently remove other separators or prefixes" do
      assert Vrn.compact("101-7476-96") == "101-7476-96"
      assert Vrn.compact("GB101747696") == "GB101747696"
    end

    test "raises for a non-string or an invalid UTF-8 binary" do
      assert_raise ArgumentError, fn -> Vrn.compact(nil) end
      assert_raise ArgumentError, fn -> Vrn.compact(<<255>>) end
    end
  end

  describe "validate/1" do
    test "accepts HMRC's base and add-55 checksum fixtures" do
      assert Vrn.validate("101747696") == {:ok, "101747696"}
      assert Vrn.validate("101747641") == {:ok, "101747641"}
      assert Vrn.validate("000000097") == {:ok, "000000097"}
    end

    test "preserves HMRC's exact-97 checksum boundary" do
      assert Vrn.validate("000489900") == {:ok, "000489900"}
      assert Vrn.validate("000008900") == {:ok, "000008900"}
    end

    test "returns the canonical form after normalisation" do
      assert Vrn.validate(" 101 7476 96 ") == {:ok, "101747696"}
    end

    test "accepts only the two HMRC checksum variants for a body" do
      accepted_check_digits =
        for check_digits <- 0..99,
            suffix = check_digits |> Integer.to_string() |> String.pad_leading(2, "0"),
            Vrn.valid?("1017476" <> suffix) do
          check_digits
        end

      assert accepted_check_digits == [41, 96]
    end

    test "rejects malformed strings and the obsolete persistence shape" do
      malformed = [
        "",
        "123456",
        "12345",
        "123abc789",
        "GB101747696",
        "101-7476-96",
        "1017476960",
        "10174769"
      ]

      for value <- malformed do
        assert {:error, %Error{reason: :invalid_structure}} = Vrn.validate(value)
      end
    end

    test "rejects invalid checksums" do
      for value <- ["123456789", "101747600", "000000000"] do
        assert {:error, %Error{reason: :invalid_checksum}} = Vrn.validate(value)
      end
    end

    test "rejects non-string and invalid UTF-8 input" do
      assert {:error, %Error{reason: :invalid_type, message: message}} = Vrn.validate(nil)
      refute message =~ "nil"

      assert {:error, %Error{reason: :invalid_encoding}} = Vrn.validate(<<255>>)
    end
  end

  describe "validate!/1 and valid?/1" do
    test "return canonical and boolean results" do
      assert Vrn.validate!("101 7476 96") == "101747696"
      assert Vrn.valid?("101747696")
      refute Vrn.valid?("123456789")
      refute Vrn.valid?(nil)
    end

    test "validate!/1 raises a redacted Juris.Error" do
      error = assert_raise Error, fn -> Vrn.validate!("123456789") end

      assert error.reason == :invalid_checksum
      refute Exception.message(error) =~ "123456789"
    end
  end

  describe "format/1" do
    test "returns the standard grouped display form" do
      assert Vrn.format("101747696") == {:ok, "101 7476 96"}
      assert Vrn.format("101 7476 41") == {:ok, "101 7476 41"}
    end

    test "returns the validation error" do
      assert {:error, %Error{reason: :invalid_checksum}} = Vrn.format("123456789")
    end
  end
end
