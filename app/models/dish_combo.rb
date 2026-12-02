# app/models/dish_combo.rb
class DishCombo < ApplicationRecord
  audited associated_with: :combo

  belongs_to :dish, inverse_of: :dish_combos
  belongs_to :combo, inverse_of: :dish_combos

  after_save_commit :recalculate_affected_combo_total_costs
  after_destroy_commit :recalculate_combo_total_cost

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :combo_id, uniqueness: { scope: :dish_id }
  validate :dish_must_be_kept, if: :dish_reference_changed?

  private

  def dish_reference_changed?
    new_record? || will_save_change_to_dish_id?
  end

  def dish_must_be_kept
    errors.add(:dish, "está descartado") if dish&.discarded?
  end

  def recalculate_affected_combo_total_costs
    combo_ids = [ combo_id ]
    previous_combo_id = saved_change_to_combo_id&.first
    combo_ids << previous_combo_id if previous_combo_id

    recalculate_combo_total_costs(combo_ids)
  end

  def recalculate_combo_total_cost
    recalculate_combo_total_costs([ combo_id ])
  end

  def recalculate_combo_total_costs(combo_ids)
    Combo.where(id: combo_ids.compact.uniq).find_each(&:recalculate_total_cost!)
  end
end