class CalendarsController < ApplicationController
  before_action :require_login

  def index
  end

  def daily_profit_losses
    no_store

    start_date = parse_calendar_date(params[:start])
    end_date = parse_calendar_date(params[:end])

    unless start_date < end_date && (end_date - start_date) <= 62
      return render json: { error: "集計期間が正しくありません" }, status: :bad_request
    end

    daily_profit_losses = current_user.daily_profit_losses(
      start_date: start_date,
      end_date: end_date
    )

    render json: daily_profit_losses
  rescue Date::Error
    render json: { error: "日付の形式が正しくありません" }, status: :bad_request
  end

  def show
    no_store

    @date = parse_calendar_date(params[:date])

    @settlements = current_user.settlements
                               .where(settlement_date: @date)
                               .includes(:position)
                               .order(:id)
                               .load

    @total_profit_loss = @settlements.sum(&:profit_loss)
  rescue Date::Error
    redirect_to calendar_path, alert: "日付の形式が正しくありません"
  end

  def position_holding_periods
    no_store

    start_date = parse_calendar_date(params[:start])
    end_date = parse_calendar_date(params[:end])

    unless start_date < end_date && (end_date - start_date) <= 62
      return render json: { error: "取得期間が正しくありません" }, status: :bad_request
    end

    holding_periods = current_user.position_holding_periods(
      start_date: start_date,
      end_date: end_date
    )

    render json: holding_periods
  rescue Date::Error
    render json: { error: "日付の形式が正しくありません" }, status: :bad_request
  end

  private

  def parse_calendar_date(value)
    unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)
      raise Date::Error
    end

    Date.iso8601(value)
  end
end
