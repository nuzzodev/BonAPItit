# app/models/concerns/immutable_ledger.rb
# Los registros de historial (kardex, precios) son append-only.
# Cualquier modificación o borrado accidental debe fallar de forma explícita.
module ImmutableLedger
  extend ActiveSupport::Concern

  included do
    before_update :prevent_ledger_changes
    before_destroy :prevent_ledger_destroy
  end

  class << self
    # Bypass acotado para operaciones internas justificadas, como eliminar el
    # historial de precios de una compra anulada. No usar desde controladores.
    def allow_changes
      previous = Thread.current[:immutable_ledger_bypass]
      Thread.current[:immutable_ledger_bypass] = true
      yield
    ensure
      Thread.current[:immutable_ledger_bypass] = previous
    end

    def allowed?
      Thread.current[:immutable_ledger_bypass].present?
    end
  end

  private

  def prevent_ledger_changes
    return if ImmutableLedger.allowed?

    errors.add(:base, "un registro de historial no puede modificarse")
    throw :abort
  end

  def prevent_ledger_destroy
    return if ImmutableLedger.allowed?

    errors.add(:base, "un registro de historial no puede eliminarse")
    throw :abort
  end
end
