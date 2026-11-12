# db/migrate/XXXXXX_change_audits_ids_to_uuid.rb
class ChangeAuditsIdsToUuid < ActiveRecord::Migration[8.1]
  def up
    # Audits es data de auditoría; truncar es aceptable si no hay compliance.
    # Si hay data crítica, migrar con mapeo (complejo).
    execute "TRUNCATE audits CASCADE"

    change_column :audits, :auditable_id, :uuid, using: "auditable_id::text::uuid"
    change_column :audits, :associated_id, :uuid, using: "associated_id::text::uuid"
    change_column :audits, :user_id, :uuid, using: "user_id::text::uuid"
  end

  def down
    change_column :audits, :auditable_id, :integer
    change_column :audits, :associated_id, :integer
    change_column :audits, :user_id, :integer
  end
end