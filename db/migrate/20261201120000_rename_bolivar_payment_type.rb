class RenameBolivarPaymentType < ActiveRecord::Migration[8.1]
  OLD_NAME = "Efectivo Bs".freeze
  NEW_NAME = "Efectivo $".freeze

  def up
    rename_payment_type(OLD_NAME, NEW_NAME)
  end

  def down
    rename_payment_type(NEW_NAME, OLD_NAME)
  end

  private

  def rename_payment_type(from, to)
    execute <<~SQL.squish
      UPDATE payment_types
      SET name = #{connection.quote(to)}
      WHERE name = #{connection.quote(from)}
        AND NOT EXISTS (
          SELECT 1 FROM payment_types existing
          WHERE existing.name = #{connection.quote(to)}
            AND existing.discarded_at IS NULL
        )
    SQL
  end
end
