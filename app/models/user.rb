# app/models/user.rb
class User < ApplicationRecord
  include Discard::Model
  audited except: %i[
    email
    encrypted_password reset_password_token reset_password_sent_at
    remember_created_at sign_in_count current_sign_in_at last_sign_in_at
    current_sign_in_ip last_sign_in_ip confirmation_token confirmed_at
    confirmation_sent_at unconfirmed_email failed_attempts unlock_token locked_at
  ]

  devise :database_authenticatable, :registerable, :recoverable, :rememberable,
         :trackable,  :lockable, :validatable

  belongs_to :role, optional: true, inverse_of: :users

  has_many :orders, inverse_of: :user
  has_many :payments, foreign_key: :created_by_id, inverse_of: :created_by
  has_many :stock_movements, foreign_key: :created_by_id, inverse_of: :created_by
  has_many :sale_price_histories, foreign_key: :changed_by_id, inverse_of: :changed_by
  has_many :reported_wastes, class_name: "Waste", foreign_key: :reported_by_id, inverse_of: :reported_by
  has_many :approved_wastes, class_name: "Waste", foreign_key: :approved_by_id, inverse_of: :approved_by

  validates :username,
            uniqueness: { conditions: -> { where(discarded_at: nil).where.not(username: nil) } },
            presence: true

  #1: bloquear login de usuarios descartados.
  def active_for_authentication?
    super && kept?
  end

  def inactive_message
    kept? ? super : :account_discarded
  end
end