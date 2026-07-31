defmodule Juris.GB.AgentReferenceNumberTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.AgentReferenceNumber

  doctest AgentReferenceNumber

  test "validates ARNs with correct check letters" do
    for arn <- ["JARN1234567", "BARN7654321"] do
      assert {:ok, ^arn} = AgentReferenceNumber.validate(arn)
      assert AgentReferenceNumber.valid?(arn)
    end
  end

  test "normalises case and ASCII spaces" do
    assert AgentReferenceNumber.compact(" jarn 123 4567 ") == "JARN1234567"
    assert {:ok, "JARN1234567"} = AgentReferenceNumber.validate("jarn 1234567")
  end

  test "rejects malformed values" do
    for value <- [
          "",
          "JARN123456",
          "JARN12345678",
          "1ARN1234567",
          "JBBC1234567",
          "JARNA234567"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} =
               AgentReferenceNumber.validate(value)
    end
  end

  test "rejects invalid check letters" do
    assert {:error, %Error{reason: :invalid_checksum}} =
             AgentReferenceNumber.validate("BARN1234567")

    refute AgentReferenceNumber.valid?("BARN1234567")
  end

  test "formats the validated compact value" do
    assert {:ok, "JARN1234567"} = AgentReferenceNumber.format("jarn 123 4567")

    assert {:error, %Error{reason: :invalid_checksum}} =
             AgentReferenceNumber.format("BARN1234567")
  end

  test "validate! returns or raises" do
    assert AgentReferenceNumber.validate!("jarn1234567") == "JARN1234567"
    assert_raise Error, fn -> AgentReferenceNumber.validate!("BARN1234567") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = AgentReferenceNumber.validate(:arn)
    assert {:error, %Error{reason: :invalid_encoding}} = AgentReferenceNumber.validate(<<255>>)
    assert_raise ArgumentError, fn -> AgentReferenceNumber.compact(:arn) end
    assert_raise ArgumentError, fn -> AgentReferenceNumber.compact(<<255>>) end
  end
end
