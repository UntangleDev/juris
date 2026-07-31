defmodule Juris.GB.Modulus23 do
  @moduledoc false

  @check_characters "ABCDEFGHXJKLMNYPQRSTZVW"

  @spec check_character(binary(), [non_neg_integer()], (byte() -> non_neg_integer())) :: byte()
  def check_character(value, weights, character_value) do
    remainder =
      value
      |> :binary.bin_to_list()
      |> Enum.zip(weights)
      |> Enum.reduce(0, fn {character, weight}, sum ->
        sum + character_value.(character) * weight
      end)
      |> rem(23)

    :binary.at(@check_characters, remainder)
  end
end
