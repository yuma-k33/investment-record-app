class HoldingPeriodProfitLossesController < ApplicationController
  before_action :require_login

  def index
    no_store

    @profit_losses = current_user.holding_period_profit_losses
    @total_profit_loss = @profit_losses.values.sum
  end
end
