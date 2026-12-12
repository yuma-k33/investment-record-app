class Position < ApplicationRecord
  belongs_to :user
  has_many :settlements, dependent: :destroy

  enum :asset_type, {
    stock: 0,
    fx: 1,
    crypto: 2,
    commodity: 3,
    index: 4,
    other: 5
  }, validate: true, prefix: true

  enum :side, { long: 0, short: 1 }, validate: true, prefix: true

  validates :symbol, presence: true, length: { maximum: 50 }
  validates :entry_date, presence: true
  validates :entry_price, presence: true,
                        numericality: { greater_than: 0, allow_blank: true }
  validates :price_currency, presence: true, length: { maximum: 10 }
  validates :quantity, presence: true,
                     numericality: { greater_than: 0, allow_blank: true }
  validates :quantity_unit, presence: true, length: { maximum: 20 }
end
