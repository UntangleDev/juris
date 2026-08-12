defmodule JurisTest do
  use ExUnit.Case, async: true

  @identifier_modules [
    Juris.GB.Nino,
    Juris.GB.Utr,
    Juris.GB.Vrn,
    Juris.GB.Eori,
    Juris.GB.AccountsOfficeReference,
    Juris.GB.EmployerPayeReference,
    Juris.GB.SdltReference,
    Juris.GB.AtedUtr,
    Juris.GB.OtherTaxReference,
    Juris.GB.AgentReferenceNumber,
    Juris.GB.PsaId,
    Juris.GB.PspId,
    Juris.GB.Crn,
    Juris.GB.PassportNumber,
    Juris.GB.NhsNumber,
    Juris.GB.Upn
  ]

  @callbacks [compact: 1, validate: 1, validate!: 1, valid?: 1, format: 1]

  @unicode_case_regressions [
    {Juris.GB.AccountsOfficeReference, "846Pſ00928342", "846Pſ00928342"},
    {Juris.GB.AgentReferenceNumber, "ſARN0000024", "ſARN0000024"},
    {Juris.GB.AtedUtr, "XſAT00000000006", "XſAT00000000006"},
    {Juris.GB.Crn, "ſc1234", "ſC1234"},
    {Juris.GB.EmployerPayeReference, "123/ſb456", "123/ſB456"},
    {Juris.GB.Eori, "xı123456789001", "Xı123456789001"},
    {Juris.GB.Nino, "ſb123456c", "ſB123456C"},
    {Juris.GB.OtherTaxReference, "XP00CATıNTHEHAT", "XP00CATıNTHEHAT"},
    {Juris.GB.PsaId, "ſ1234567", "ſ1234567"},
    {Juris.GB.SdltReference, "335626481Mſ", "335626481Mſ"},
    {Juris.GB.Upn, "X00180001701ſ", "X00180001701ſ"},
    {Juris.GB.Utr, "2234567890ß", "2234567890ß"}
  ]

  test "loads the public namespaces" do
    assert Code.ensure_loaded?(Juris)
    assert Code.ensure_loaded?(Juris.GB)
    assert Code.ensure_loaded?(Juris.Error)
    assert Code.ensure_loaded?(Juris.Identifier)
  end

  test "identifier behaviour defines the common public API" do
    assert Enum.sort(Juris.Identifier.behaviour_info(:callbacks)) == Enum.sort(@callbacks)
  end

  test "identifier modules implement the common public API" do
    for module <- @identifier_modules do
      assert Code.ensure_loaded?(module)
      assert Juris.Identifier in Keyword.fetch!(module.__info__(:attributes), :behaviour)

      for {function, arity} <- @callbacks do
        assert function_exported?(module, function, arity)
      end
    end
  end

  test "normalisation does not change non-ASCII letters into ASCII" do
    for {module, input, compact} <- @unicode_case_regressions do
      assert module.compact(input) == compact
      assert {:error, %Juris.Error{reason: :invalid_structure}} = module.validate(input)
    end
  end
end
