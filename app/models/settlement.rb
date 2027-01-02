class Settlement < ApplicationRecord
  belongs_to :position

  validates :settlement_date, presence: true
  validates :settlement_price, presence: true,
                               numericality: { greater_than: 0, allow_blank: true }
  validates :quantity, presence: true,
                       numericality: { greater_than: 0, allow_blank: true }
  validates :profit_loss, presence: true,
                          numericality: { allow_blank: true }

  validate :quantity_within_position
  validate :settlement_date_on_or_after_entry_date

  def holding_days
    return if settlement_date.nil? || position&.entry_date.nil?

    days = (settlement_date - position.entry_date).to_i
    return if days.negative?

    days
  end

  def holding_period
    days = holding_days
    return if days.nil?

    case days
    when 0..2
      :short
    when 3..13
      :medium
    else
      :long
    end
  end

  private

  def quantity_within_position
    return if position.nil? || quantity.nil?
    return if errors[:quantity].any? || position.quantity.nil?

    other_settled_quantity = position.settlements.where.not(id: id).sum(:quantity)

    if other_settled_quantity + quantity > position.quantity
      errors.add(:quantity, :exceeds_available_quantity)
    end
  end

  def settlement_date_on_or_after_entry_date
    return if position.nil? || settlement_date.nil?
    return if position.entry_date.nil?

    if settlement_date < position.entry_date
      errors.add(:settlement_date, :before_entry_date)
    end
  end
end
