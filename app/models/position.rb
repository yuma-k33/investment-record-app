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

  validate :quantity_not_below_settled_quantity, on: :update
  validate :entry_date_not_after_first_settlement, on: :update

  def settled_quantity
    settlements.sum(:quantity)
  end

  def remaining_quantity
    quantity - settled_quantity
  end

  def total_profit_loss
    settlements.sum(:profit_loss)
  end

  def closed?
    settled = if settlements.loaded?
      settlements.sum(&:quantity)
    else
      settled_quantity
    end

    settled >= quantity
  end

  def holding_end_date(today: Date.current)
    return today unless closed?

    if settlements.loaded?
      settlements.map(&:settlement_date).max
    else
      settlements.maximum(:settlement_date)
    end
  end

  private

  def quantity_not_below_settled_quantity
    return if quantity.nil? || errors[:quantity].any?

    if quantity < settled_quantity
      errors.add(:quantity, :below_settled_quantity)
    end
  end

  def entry_date_not_after_first_settlement
    return if entry_date.nil?

    first_settlement_date = settlements.minimum(:settlement_date)

    return if first_settlement_date.nil?

    if entry_date > first_settlement_date
      errors.add(:entry_date, :after_first_settlement)
    end
  end
end
