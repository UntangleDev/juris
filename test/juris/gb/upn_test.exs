defmodule Juris.GB.UpnTest do
  use ExUnit.Case, async: true

  alias Juris.Error
  alias Juris.GB.Upn

  doctest Upn

  @check_letters "ABCDEFGHJKLMNPQRTUVWXYZ"
  @valid_authority_boundaries [
    1,
    5,
    201,
    213,
    301,
    320,
    330,
    336,
    340,
    344,
    350,
    359,
    370,
    373,
    380,
    384,
    390,
    394,
    420,
    660,
    681,
    701,
    708,
    800,
    803,
    805,
    808,
    810,
    813,
    815,
    816,
    820,
    823,
    825,
    826,
    830,
    831,
    835,
    841,
    845,
    846,
    850,
    852,
    855,
    857,
    860,
    861,
    865,
    896,
    908,
    909,
    916,
    919,
    921,
    925,
    926,
    928,
    929,
    931,
    933,
    935,
    938,
    940,
    943
  ]

  test "validates published permanent and temporary examples" do
    assert {:ok, "X00180001701A"} = Upn.validate("X00180001701A")
    assert {:ok, "L001800017011"} = Upn.validate("L001800017011")
    assert Upn.valid?("X00180001701A")
  end

  test "accepts the boundaries of every current DfE authority range" do
    for authority_code <- @valid_authority_boundaries do
      upn = valid_upn(authority_code)
      assert {:ok, ^upn} = Upn.validate(upn)
    end
  end

  test "normalises case and ASCII spaces" do
    assert Upn.compact(" x001 80001701a ") == "X00180001701A"
    assert {:ok, "X00180001701A"} = Upn.validate("x001 80001701a")
  end

  test "rejects malformed values and excluded check alphabet letters" do
    for value <- [
          "",
          "X00180001701",
          "X0018000170111",
          "I001800017011",
          "X00180001701S",
          "X00A800017011",
          "X001800A17011",
          "X001-800017011"
        ] do
      assert {:error, %Error{reason: :invalid_structure}} = Upn.validate(value)
    end
  end

  test "rejects local-authority codes outside the current DfE set" do
    for code <- [0, 6, 200, 214, 321, 659, 682, 804, 814, 824, 897, 907, 944, 999] do
      authority = code |> Integer.to_string() |> String.pad_leading(3, "0")
      value = "A" <> authority <> "800017011"

      assert {:error, %Error{reason: :invalid_authority_code}} = Upn.validate(value)
      refute Upn.valid?(value)
    end
  end

  test "rejects an incorrect check letter" do
    assert {:error, %Error{reason: :invalid_checksum}} = Upn.validate("A001800017011")
  end

  test "formats the validated compact value" do
    assert {:ok, "X00180001701A"} = Upn.format("x001 80001701a")
    assert {:error, %Error{reason: :invalid_checksum}} = Upn.format("A001800017011")
  end

  test "validate! returns or raises" do
    assert Upn.validate!("x00180001701a") == "X00180001701A"
    assert_raise Error, fn -> Upn.validate!("A001800017011") end
  end

  test "handles invalid types and encodings" do
    assert {:error, %Error{reason: :invalid_type}} = Upn.validate(nil)
    assert {:error, %Error{reason: :invalid_encoding}} = Upn.validate(<<255>>)
    assert_raise ArgumentError, fn -> Upn.compact(nil) end
    assert_raise ArgumentError, fn -> Upn.compact(<<255>>) end
  end

  defp valid_upn(authority_code) do
    authority = authority_code |> Integer.to_string() |> String.pad_leading(3, "0")
    body = authority <> "800017011"

    weighted_sum =
      body
      |> String.to_charlist()
      |> Enum.map(&(&1 - ?0))
      |> Enum.zip(2..13)
      |> Enum.reduce(0, fn {digit, weight}, sum -> sum + digit * weight end)

    <<:binary.at(@check_letters, rem(weighted_sum, 23))>> <> body
  end
end
