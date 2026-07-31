defmodule Juris.GB.EmployerPayeReferenceTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.EmployerPayeReference

  doctest EmployerPayeReference

  test "accepts documented system and manual forms" do
    for reference <- ["123/AB456", "001/AZ12345", "999/1", "123/ABC1234"] do
      assert {:ok, ^reference} = EmployerPayeReference.validate(reference)
      assert EmployerPayeReference.valid?(reference)
    end
  end

  test "normalises case and ASCII spaces while preserving the slash" do
    assert EmployerPayeReference.compact(" 123 / ab 456 ") == "123/AB456"
    assert {:ok, "123/AB456"} = EmployerPayeReference.validate("123 / ab 456")
  end

  test "rejects malformed office numbers, separators, references, and lengths" do
    for value <- [
          "",
          "12/AB456",
          "1234/AB456",
          "123-AB456",
          "123/",
          "123/ABCDEFGH",
          "123/AB-456",
          "ABC/123456"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} =
               EmployerPayeReference.validate(value)

      refute EmployerPayeReference.valid?(value)
    end
  end

  test "formats the compact slash-separated value" do
    assert {:ok, "123/AB456"} = EmployerPayeReference.format("123 / ab456")

    assert {:error, %Error{reason: :invalid_structure}} =
             EmployerPayeReference.format("123-AB456")
  end

  test "validate! returns or raises" do
    assert EmployerPayeReference.validate!("123/ab456") == "123/AB456"
    assert_raise Error, fn -> EmployerPayeReference.validate!("123-AB456") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = EmployerPayeReference.validate(123)

    assert {:error, %Error{reason: :invalid_encoding}} =
             EmployerPayeReference.validate(<<255>>)

    assert_raise ArgumentError, fn -> EmployerPayeReference.compact(123) end
    assert_raise ArgumentError, fn -> EmployerPayeReference.compact(<<255>>) end
  end
end
