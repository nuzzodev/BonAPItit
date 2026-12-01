# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_01_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.string "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audits", force: :cascade do |t|
    t.uuid "auditable_id"
    t.string "auditable_type"
    t.uuid "associated_id"
    t.string "associated_type"
    t.uuid "user_id"
    t.string "user_type"
    t.string "username"
    t.string "action"
    t.text "audited_changes"
    t.integer "version", default: 0
    t.string "comment"
    t.string "remote_address"
    t.string "request_uuid"
    t.datetime "created_at"
    t.index ["associated_type", "associated_id"], name: "associated_index"
    t.index ["auditable_type", "auditable_id", "version"], name: "auditable_index"
    t.index ["created_at"], name: "index_audits_on_created_at"
    t.index ["request_uuid"], name: "index_audits_on_request_uuid"
    t.index ["user_id", "user_type"], name: "user_index"
  end

  create_table "combos", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.decimal "sale_price", precision: 14, scale: 2, null: false
    t.decimal "total_cost", precision: 14, scale: 2
    t.text "notes"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_combos_on_discarded_at"
    t.index ["name"], name: "index_combos_on_name", unique: true, where: "(discarded_at IS NULL)"
    t.check_constraint "sale_price >= 0::numeric", name: "combos_sale_price_non_negative"
  end

  create_table "customers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "document_number"
    t.string "full_name", null: false
    t.text "address"
    t.string "phone"
    t.string "email"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_customers_on_discarded_at"
    t.index ["document_number"], name: "index_customers_on_document_number", unique: true, where: "((document_number IS NOT NULL) AND (discarded_at IS NULL))"
  end

  create_table "dish_combos", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dish_id", null: false
    t.uuid "combo_id", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["combo_id"], name: "index_dish_combos_on_combo_id"
    t.index ["dish_id", "combo_id"], name: "index_dish_combos_on_dish_id_and_combo_id", unique: true
    t.index ["dish_id"], name: "index_dish_combos_on_dish_id"
    t.check_constraint "quantity > 0", name: "dish_combos_quantity_positive"
  end

  create_table "dish_ingredients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dish_id", null: false
    t.uuid "ingredient_id", null: false
    t.decimal "usable_quantity", precision: 12, scale: 3, null: false
    t.uuid "measure_id", null: false
    t.decimal "yield_pct", precision: 5, scale: 4, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dish_id", "ingredient_id"], name: "index_dish_ingredients_on_dish_id_and_ingredient_id", unique: true
    t.index ["dish_id"], name: "index_dish_ingredients_on_dish_id"
    t.index ["ingredient_id"], name: "index_dish_ingredients_on_ingredient_id"
    t.index ["measure_id"], name: "index_dish_ingredients_on_measure_id"
    t.check_constraint "usable_quantity > 0::numeric", name: "dish_ingredients_usable_quantity_positive"
    t.check_constraint "yield_pct > 0::numeric AND yield_pct <= 1.0", name: "dish_ingredients_yield_pct_valid"
  end

  create_table "dishes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "category"
    t.string "type", limit: 20, null: false
    t.decimal "sale_price", precision: 14, scale: 2, null: false
    t.decimal "cost", precision: 14, scale: 2, null: false
    t.decimal "profitability", precision: 10, scale: 4
    t.decimal "stock", precision: 12, scale: 3
    t.decimal "stock_min", precision: 12, scale: 3
    t.text "notes"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_dishes_on_discarded_at"
    t.index ["name"], name: "index_dishes_on_name", unique: true, where: "(discarded_at IS NULL)"
    t.index ["type"], name: "index_dishes_on_type"
    t.check_constraint "sale_price >= 0::numeric", name: "dishes_sale_price_non_negative"
    t.check_constraint "type::text = 'recipe'::text AND stock IS NULL AND stock_min IS NULL OR type::text = 'resale'::text AND stock IS NOT NULL", name: "dishes_stock_only_for_resale"
    t.check_constraint "type::text = ANY (ARRAY['recipe'::character varying::text, 'resale'::character varying::text])", name: "dishes_type_valid"
  end

  create_table "ingredient_price_histories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "ingredient_id", null: false
    t.decimal "base_price", precision: 18, scale: 6, null: false
    t.datetime "effective_date", null: false
    t.string "origin", limit: 30, null: false
    t.uuid "reference_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_id", "effective_date"], name: "idx_on_ingredient_id_effective_date_5f875c8820"
    t.index ["ingredient_id"], name: "index_ingredient_price_histories_on_ingredient_id"
    t.index ["reference_id", "origin"], name: "index_ingredient_price_histories_on_reference_id_and_origin"
    t.check_constraint "base_price >= 0::numeric", name: "ingredient_price_histories_base_price_non_negative"
    t.check_constraint "origin::text = ANY (ARRAY['purchase'::character varying::text, 'manual_adjustment'::character varying::text])", name: "ingredient_price_histories_origin_valid"
  end

  create_table "ingredients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.decimal "stock", precision: 12, scale: 3, default: "0.0", null: false
    t.string "category"
    t.uuid "base_measure_id", null: false
    t.decimal "stock_min", precision: 12, scale: 3
    t.boolean "perishable", default: false, null: false
    t.integer "shelf_life_days"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["base_measure_id"], name: "index_ingredients_on_base_measure_id"
    t.index ["discarded_at"], name: "index_ingredients_on_discarded_at"
    t.index ["name"], name: "index_ingredients_on_name", unique: true, where: "(discarded_at IS NULL)"
    t.check_constraint "stock >= 0::numeric", name: "ingredients_stock_non_negative"
  end

  create_table "measures", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "abbreviation", limit: 20, null: false
    t.string "type", limit: 50, null: false
    t.decimal "factor_base", precision: 18, scale: 6, null: false
    t.boolean "is_base", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["type", "name"], name: "index_measures_on_type_and_name", unique: true
    t.index ["type"], name: "index_measures_on_one_base_per_type", unique: true, where: "(is_base = true)"
  end

  create_table "order_details", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "order_id", null: false
    t.uuid "dish_id"
    t.uuid "combo_id"
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 14, scale: 2, null: false
    t.decimal "subtotal", precision: 14, scale: 2, null: false
    t.string "status", limit: 30, default: "pending"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["combo_id"], name: "index_order_details_on_combo_id"
    t.index ["dish_id"], name: "index_order_details_on_dish_id"
    t.index ["order_id"], name: "index_order_details_on_order_id"
    t.index ["status"], name: "index_order_details_on_status"
    t.check_constraint "dish_id IS NOT NULL AND combo_id IS NULL OR dish_id IS NULL AND combo_id IS NOT NULL", name: "order_details_dish_xor_combo"
    t.check_constraint "quantity > 0", name: "order_details_quantity_positive"
    t.check_constraint "unit_price >= 0::numeric AND subtotal >= 0::numeric", name: "order_details_amounts_non_negative"
  end

  create_table "orders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "customer_id"
    t.uuid "user_id", null: false
    t.string "status", limit: 30, default: "open", null: false
    t.datetime "opened_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "closed_at"
    t.decimal "subtotal", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "tax", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "tip", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "total", precision: 14, scale: 2, default: "0.0", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "tax_rate", precision: 5, scale: 4, null: false
    t.index ["customer_id"], name: "index_orders_on_customer_id"
    t.index ["opened_at"], name: "index_orders_on_opened_at"
    t.index ["status"], name: "index_orders_on_status"
    t.index ["user_id"], name: "index_orders_on_user_id"
    t.check_constraint "status::text = ANY (ARRAY['open'::character varying::text, 'in_preparation'::character varying::text, 'ready'::character varying::text, 'served'::character varying::text, 'paid'::character varying::text, 'cancelled'::character varying::text])", name: "orders_status_valid"
    t.check_constraint "subtotal >= 0::numeric AND tax >= 0::numeric AND tip >= 0::numeric AND total >= 0::numeric", name: "orders_amounts_non_negative"
  end

  create_table "payment_details", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "payment_type_id", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.string "reference"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "payment_id", null: false
    t.index ["payment_id", "payment_type_id", "reference"], name: "index_payment_details_on_payment_type_and_reference", unique: true, where: "((reference IS NOT NULL) AND ((reference)::text <> ''::text))"
    t.index ["payment_id"], name: "index_payment_details_on_payment_id"
    t.index ["payment_type_id"], name: "index_payment_details_on_payment_type_id"
    t.check_constraint "amount > 0::numeric", name: "payment_details_amount_positive"
  end

  create_table "payment_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_payment_types_on_discarded_at"
    t.index ["name"], name: "index_payment_types_on_name", unique: true, where: "(discarded_at IS NULL)"
  end

  create_table "payments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "order_id", null: false
    t.decimal "total", precision: 14, scale: 2, null: false
    t.datetime "date", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.uuid "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_payments_on_created_by_id"
    t.index ["date"], name: "index_payments_on_date"
    t.index ["order_id"], name: "index_payments_on_order_id", unique: true
  end

  create_table "purchase_details", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "purchase_id", null: false
    t.uuid "ingredient_id"
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.uuid "measure_id", null: false
    t.decimal "base_quantity", precision: 18, scale: 6, null: false
    t.decimal "unit_cost_purchase", precision: 12, scale: 4, null: false
    t.decimal "unit_cost_base", precision: 18, scale: 6, null: false
    t.decimal "line_subtotal", precision: 14, scale: 2
    t.string "batch"
    t.date "expiration_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "dish_id"
    t.index ["dish_id"], name: "index_purchase_details_on_dish_id"
    t.index ["ingredient_id"], name: "index_purchase_details_on_ingredient_id"
    t.index ["measure_id"], name: "index_purchase_details_on_measure_id"
    t.index ["purchase_id"], name: "index_purchase_details_on_purchase_id"
    t.check_constraint "base_quantity > 0::numeric", name: "purchase_details_base_quantity_positive"
    t.check_constraint "ingredient_id IS NOT NULL AND dish_id IS NULL OR ingredient_id IS NULL AND dish_id IS NOT NULL", name: "purchase_details_item_xor"
    t.check_constraint "quantity > 0::numeric", name: "purchase_details_quantity_positive"
    t.check_constraint "unit_cost_base >= 0::numeric", name: "purchase_details_unit_cost_base_non_negative"
    t.check_constraint "unit_cost_purchase >= 0::numeric", name: "purchase_details_unit_cost_purchase_non_negative"
  end

  create_table "purchases", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "invoice_number"
    t.date "date", null: false
    t.uuid "supplier_id", null: false
    t.decimal "subtotal", precision: 14, scale: 2
    t.decimal "tax", precision: 14, scale: 2
    t.decimal "total", precision: 14, scale: 2
    t.uuid "payment_type_id"
    t.text "notes"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_purchases_on_date"
    t.index ["discarded_at"], name: "index_purchases_on_discarded_at"
    t.index ["invoice_number"], name: "index_purchases_on_invoice_number"
    t.index ["payment_type_id"], name: "index_purchases_on_payment_type_id"
    t.index ["supplier_id", "invoice_number"], name: "purchases_supplier_invoice_unique", unique: true, where: "((invoice_number IS NOT NULL) AND (discarded_at IS NULL))"
    t.index ["supplier_id"], name: "index_purchases_on_supplier_id"
  end

  create_table "roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_roles_on_discarded_at"
    t.index ["name"], name: "index_roles_on_name", unique: true, where: "(discarded_at IS NULL)"
  end

  create_table "sale_price_histories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dish_id"
    t.uuid "combo_id"
    t.decimal "previous_price", precision: 14, scale: 2
    t.decimal "new_price", precision: 14, scale: 2, null: false
    t.text "reason"
    t.datetime "date", null: false
    t.uuid "changed_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["changed_by_id"], name: "index_sale_price_histories_on_changed_by_id"
    t.index ["combo_id"], name: "index_sale_price_histories_on_combo_id"
    t.index ["date"], name: "index_sale_price_histories_on_date"
    t.index ["dish_id"], name: "index_sale_price_histories_on_dish_id"
    t.check_constraint "dish_id IS NOT NULL AND combo_id IS NULL OR dish_id IS NULL AND combo_id IS NOT NULL", name: "sale_price_histories_dish_xor_combo"
    t.check_constraint "new_price >= 0::numeric", name: "sale_price_histories_new_price_non_negative"
  end

  create_table "settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.text "value"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_settings_on_key", unique: true
  end

  create_table "stock_movements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "ingredient_id"
    t.string "type", limit: 40, null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.uuid "measure_id", null: false
    t.decimal "base_quantity", precision: 18, scale: 6, null: false
    t.decimal "unit_cost_base", precision: 18, scale: 6
    t.decimal "value", precision: 14, scale: 2
    t.string "reference_type", limit: 50
    t.uuid "reference_id"
    t.datetime "date", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.uuid "created_by_id"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "dish_id"
    t.index ["created_by_id"], name: "index_stock_movements_on_created_by_id"
    t.index ["date"], name: "index_stock_movements_on_date"
    t.index ["dish_id", "date"], name: "index_stock_movements_on_dish_id_and_date"
    t.index ["dish_id"], name: "index_stock_movements_on_dish_id"
    t.index ["ingredient_id", "date"], name: "index_stock_movements_on_ingredient_id_and_date"
    t.index ["ingredient_id"], name: "index_stock_movements_on_ingredient_id"
    t.index ["measure_id"], name: "index_stock_movements_on_measure_id"
    t.index ["reference_type", "reference_id"], name: "index_stock_movements_on_reference_type_and_reference_id"
    t.index ["type"], name: "index_stock_movements_on_type"
    t.check_constraint "ingredient_id IS NOT NULL AND dish_id IS NULL OR ingredient_id IS NULL AND dish_id IS NOT NULL", name: "stock_movements_item_xor"
    t.check_constraint "type::text = ANY (ARRAY['purchase'::character varying::text, 'sale_consumption'::character varying::text, 'waste'::character varying::text, 'adjustment_positive'::character varying::text, 'adjustment_negative'::character varying::text, 'resale_entry'::character varying::text, 'resale_exit'::character varying::text])", name: "stock_movements_type_valid"
  end

  create_table "suppliers", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "rif", null: false
    t.string "name", null: false
    t.string "phone"
    t.string "phone_secondary"
    t.text "location"
    t.string "email"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["discarded_at"], name: "index_suppliers_on_discarded_at"
    t.index ["rif"], name: "index_suppliers_on_rif", unique: true, where: "(discarded_at IS NULL)"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.string "name"
    t.string "username"
    t.uuid "role_id"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["discarded_at"], name: "index_users_on_discarded_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role_id"], name: "index_users_on_role_id"
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true, where: "((username IS NOT NULL) AND (discarded_at IS NULL))"
  end

  create_table "wastes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "ingredient_id"
    t.datetime "date", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.uuid "measure_id", null: false
    t.decimal "base_quantity", precision: 18, scale: 6, null: false
    t.decimal "unit_cost_base", precision: 18, scale: 6, null: false
    t.decimal "value", precision: 14, scale: 2, null: false
    t.string "type", limit: 30, null: false
    t.text "reason"
    t.string "status", limit: 30, default: "pending", null: false
    t.uuid "reported_by_id"
    t.uuid "approved_by_id"
    t.datetime "discarded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "dish_id"
    t.index ["approved_by_id"], name: "index_wastes_on_approved_by_id"
    t.index ["date"], name: "index_wastes_on_date"
    t.index ["discarded_at"], name: "index_wastes_on_discarded_at"
    t.index ["dish_id"], name: "index_wastes_on_dish_id"
    t.index ["ingredient_id"], name: "index_wastes_on_ingredient_id"
    t.index ["measure_id"], name: "index_wastes_on_measure_id"
    t.index ["reported_by_id"], name: "index_wastes_on_reported_by_id"
    t.index ["status"], name: "index_wastes_on_status"
    t.check_constraint "base_quantity > 0::numeric", name: "wastes_base_quantity_positive"
    t.check_constraint "ingredient_id IS NOT NULL AND dish_id IS NULL OR ingredient_id IS NULL AND dish_id IS NOT NULL", name: "wastes_item_xor"
    t.check_constraint "quantity > 0::numeric", name: "wastes_quantity_positive"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'approved'::character varying::text, 'rejected'::character varying::text])", name: "wastes_status_valid"
    t.check_constraint "type::text = ANY (ARRAY['production'::character varying::text, 'expiration'::character varying::text, 'shortage'::character varying::text, 'adjustment'::character varying::text])", name: "wastes_type_valid"
    t.check_constraint "value >= 0::numeric", name: "wastes_value_non_negative"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "dish_combos", "combos"
  add_foreign_key "dish_combos", "dishes"
  add_foreign_key "dish_ingredients", "dishes"
  add_foreign_key "dish_ingredients", "ingredients"
  add_foreign_key "dish_ingredients", "measures"
  add_foreign_key "ingredient_price_histories", "ingredients"
  add_foreign_key "ingredients", "measures", column: "base_measure_id"
  add_foreign_key "order_details", "combos"
  add_foreign_key "order_details", "dishes"
  add_foreign_key "order_details", "orders"
  add_foreign_key "orders", "customers"
  add_foreign_key "orders", "users"
  add_foreign_key "payment_details", "payment_types"
  add_foreign_key "payment_details", "payments"
  add_foreign_key "payments", "orders"
  add_foreign_key "payments", "users", column: "created_by_id"
  add_foreign_key "purchase_details", "dishes"
  add_foreign_key "purchase_details", "ingredients"
  add_foreign_key "purchase_details", "measures"
  add_foreign_key "purchase_details", "purchases"
  add_foreign_key "purchases", "payment_types"
  add_foreign_key "purchases", "suppliers"
  add_foreign_key "sale_price_histories", "combos"
  add_foreign_key "sale_price_histories", "dishes"
  add_foreign_key "sale_price_histories", "users", column: "changed_by_id"
  add_foreign_key "stock_movements", "dishes"
  add_foreign_key "stock_movements", "ingredients"
  add_foreign_key "stock_movements", "measures"
  add_foreign_key "stock_movements", "users", column: "created_by_id"
  add_foreign_key "users", "roles"
  add_foreign_key "wastes", "dishes"
  add_foreign_key "wastes", "ingredients"
  add_foreign_key "wastes", "measures"
  add_foreign_key "wastes", "users", column: "approved_by_id"
  add_foreign_key "wastes", "users", column: "reported_by_id"
end
