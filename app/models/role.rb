# app/models/role.rb
class Role < ApplicationRecord
  include Discard::Model
  audited

  has_many :users, inverse_of: :role

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
end
