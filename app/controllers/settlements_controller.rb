class SettlementsController < ApplicationController
  before_action :require_login
  before_action :set_position
  before_action :set_settlement, only: [ :edit, :update, :destroy ]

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

  def edit
  end

  def update
    if @settlement.update(settlement_params)
      redirect_to position_path(@position), notice: "決済を更新しました", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @settlement.destroy!
    redirect_to position_path(@position), notice: "決済を削除しました", status: :see_other
  end

  private

  def set_position
    @position = current_user.positions.find(params[:position_id])
  end

  def set_settlement
    @settlement = @position.settlements.find(params[:id])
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
