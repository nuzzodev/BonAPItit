class User < ApplicationRecord
  include Discard::Model

  devise :database_authenticatable, :registerable, :recoverable, :rememberable,
         :trackable, :confirmable, :lockable, :validatable

  belongs_to :role, optional: true, inverse_of: :users

  has_many :orders, inverse_of: :user
  has_many :payment_details, foreign_key: :created_by_id, inverse_of: :created_by
  has_many :stock_movements, foreign_key: :created_by_id, inverse_of: :created_by
  has_many :sale_price_histories, foreign_key: :changed_by_id, inverse_of: :changed_by
  has_many :reported_wastes, class_name: "Waste", foreign_key: :reported_by_id, inverse_of: :reported_by
  has_many :approved_wastes, class_name: "Waste", foreign_key: :approved_by_id, inverse_of: :approved_by

  validates :username,
            uniqueness: { conditions: -> { where(discarded_at: nil).where.not(username: nil) } },
            allow_nil: true
end
