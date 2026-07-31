defmodule JurisTest do
  use ExUnit.Case, async: true

  test "loads the public namespaces" do
    assert Code.ensure_loaded?(Juris)
    assert Code.ensure_loaded?(Juris.GB)
    assert Code.ensure_loaded?(Juris.Error)
  end

  test "identifier modules provide the common public API" do
    modules = [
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

    functions = [compact: 1, validate: 1, validate!: 1, valid?: 1, format: 1]

    for module <- modules do
      assert Code.ensure_loaded?(module)

      for {function, arity} <- functions do
        assert function_exported?(module, function, arity)
      end
    end
  end
end
