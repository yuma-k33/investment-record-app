class User < ApplicationRecord
  has_secure_password

  has_many :positions
  has_many :settlements, through: :positions

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 50 }
  validates :email, presence: true,
                    uniqueness: true,
                    length: { maximum: 255 },
                    format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :password_confirmation, presence: true, if: -> { password.present? }

  def daily_profit_losses(start_date:, end_date:)
    settlements
      .where(settlement_date: start_date...end_date)
      .group(:settlement_date)
      .order(:settlement_date)
      .sum(:profit_loss)
  end
end
