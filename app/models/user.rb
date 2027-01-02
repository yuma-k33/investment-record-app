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

  def holding_period_profit_losses
    totals = {
      short: BigDecimal("0"),
      medium: BigDecimal("0"),
      long: BigDecimal("0")
    }

    settlements.includes(:position).find_each do |settlement|
      period = settlement.holding_period
      next if period.nil?

      totals[period] += settlement.profit_loss
    end

    totals
  end

  def daily_profit_losses(start_date:, end_date:)
    settlements
      .where(settlement_date: start_date...end_date)
      .group(:settlement_date)
      .order(:settlement_date)
      .sum(:profit_loss)
  end

  def position_holding_periods(start_date:, end_date:, today: Date.current)
    positions
      .where("entry_date < ?", end_date)
      .includes(:settlements)
      .order(:entry_date, :id)
      .filter_map do |position|
        holding_end_date = position.holding_end_date(today: today)

        next if holding_end_date < start_date
        next if holding_end_date < position.entry_date

        {
          id: position.id,
          symbol: position.symbol,
          asset_type: position.asset_type,
          side: position.side,
          start_date: position.entry_date,
          end_date: holding_end_date,
          closed: position.closed?,
          total_profit_loss: position.settlements.sum(&:profit_loss),
          settlements: position.settlements
            .select do |settlement|
              settlement.settlement_date >= start_date &&
                settlement.settlement_date < end_date &&
                settlement.settlement_date <= holding_end_date
            end
            .sort_by { |settlement| [ settlement.settlement_date, settlement.id ] }
            .map do |settlement|
              {
                id: settlement.id,
                settlement_date: settlement.settlement_date,
                profit_loss: settlement.profit_loss
              }
            end
        }
      end
  end
end
