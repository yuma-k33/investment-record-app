class Settlement < ApplicationRecord
  belongs_to :position

  validates :settlement_date, presence: true
  validates :settlement_price, presence: true,
                               numericality: { greater_than: 0, allow_blank: true }
  validates :quantity, presence: true,
                       numericality: { greater_than: 0, allow_blank: true }
  validates :profit_loss, presence: true,
                          numericality: { allow_blank: true }
end
