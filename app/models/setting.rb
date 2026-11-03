class Setting < ApplicationRecord
  audited

  validates :key, presence: true, uniqueness: true
end