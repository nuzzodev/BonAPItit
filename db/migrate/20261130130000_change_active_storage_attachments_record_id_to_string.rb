class ChangeActiveStorageAttachmentsRecordIdToString < ActiveRecord::Migration[8.1]
  # The app uses UUID primary keys (`Dish`, `Combo`, ...). Active Storage's
  # generated migration creates `record_id` as `bigint`, which cannot store
  # UUIDs. Make `record_id` a string so polymorphic attachments work for both
  # integer and UUID records. No app-level images existed before this migration.
  def up
    change_column :active_storage_attachments, :record_id, :string
  end

  def down
    change_column :active_storage_attachments, :record_id, :bigint
  end
end
