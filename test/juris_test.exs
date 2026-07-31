defmodule JurisTest do
  use ExUnit.Case, async: true

  test "loads the public namespaces" do
    assert Code.ensure_loaded?(Juris)
    assert Code.ensure_loaded?(Juris.GB)
    assert Code.ensure_loaded?(Juris.Error)
  end
end
