class SettlementsController < ApplicationController
  before_action :require_login
  before_action :set_position

  def new
    @settlement = @position.settlements.build
  end

  def create
    @settlement = @position.settlements.build(settlement_params)

    if @settlement.save
      redirect_to position_path(@position), notice: "決済を登録しました", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_position
    @position = current_user.positions.find(params[:position_id])
  end

  def settlement_params
    params.require(:settlement).permit(
      :settlement_date,
      :settlement_price,
      :quantity,
      :profit_loss
    )
  end
end
