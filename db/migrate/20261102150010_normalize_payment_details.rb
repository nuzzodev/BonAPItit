class NormalizePaymentDetails < ActiveRecord::Migration[8.1]
  class MigrationPayment < ActiveRecord::Base
    self.table_name = "payments"
  end

  class MigrationPaymentDetail < ActiveRecord::Base
    self.table_name = "payment_details"
  end

  def up
    add_reference :payment_details, :payment, type: :uuid, foreign_key: true, null: true

    MigrationPaymentDetail.reset_column_information
    MigrationPayment.reset_column_information

    say_with_time "Creando pagos a partir de los detalles existentes" do
      MigrationPaymentDetail.order(:order_id, :created_at).group_by(&:order_id).each do |order_id, details|
        payment = MigrationPayment.create!(
          order_id: order_id,
          total: details.sum { |detail| detail.amount.to_d },
          date: details.filter_map(&:date).min || Time.current,
          created_by_id: details.filter_map(&:created_by_id).first
        )

        MigrationPaymentDetail.where(id: details.map(&:id)).update_all(payment_id: payment.id)
      end
    end

    change_column_null :payment_details, :payment_id, false

    remove_reference :payment_details, :order, foreign_key: true
    remove_reference :payment_details, :created_by, foreign_key: { to_table: :users }
    remove_column :payment_details, :date

    add_index :payment_details,
      [ :payment_id, :payment_type_id, :reference ],
      unique: true,
      where: "reference IS NOT NULL AND reference <> ''",
      name: "index_payment_details_on_payment_type_and_reference"
  end

  def down
    add_reference :payment_details, :order, type: :uuid, foreign_key: true, null: true
    add_reference :payment_details, :created_by, type: :uuid, foreign_key: { to_table: :users }, null: true
    add_column :payment_details, :date, :datetime, null: false, default: -> { "CURRENT_TIMESTAMP" }

    MigrationPaymentDetail.reset_column_information
    MigrationPayment.reset_column_information

    say_with_time "Restaurando datos de pagos en los detalles" do
      MigrationPayment.find_each do |payment|
        MigrationPaymentDetail.where(payment_id: payment.id).update_all(
          order_id: payment.order_id,
          created_by_id: payment.created_by_id,
          date: payment.date
        )
      end
    end

    change_column_null :payment_details, :order_id, false
    change_column_null :payment_details, :date, false

    remove_index :payment_details, name: "index_payment_details_on_payment_type_and_reference"
    remove_reference :payment_details, :payment, foreign_key: true
  end
end
