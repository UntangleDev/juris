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
    Juris.GB.NhsNumber,
    Juris.GB.Upn
  ]

  @callbacks [compact: 1, validate: 1, validate!: 1, valid?: 1, format: 1]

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
end
