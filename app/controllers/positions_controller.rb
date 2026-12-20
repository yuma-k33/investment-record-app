class PositionsController < ApplicationController
  before_action :require_login

  def index
    @positions = current_user.positions.order(entry_date: :desc, id: :desc).load
  end

  def show
    @position = current_user.positions.find(params[:id])
    @settlements = @position.settlements.order(settlement_date: :asc, id: :asc).load
    @settled_quantity = @settlements.sum(BigDecimal("0"), &:quantity)
    @remaining_quantity = @position.quantity - @settled_quantity
    @total_profit_loss = @settlements.sum(BigDecimal("0"), &:profit_loss)
  end

  def new
    @position = current_user.positions.build
  end

  def create
    @position = current_user.positions.build(position_params)

    if @position.save
      redirect_to calendar_path, notice: "ポジションを登録しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @position = current_user.positions.find(params[:id])
  end

  def update
    @position = current_user.positions.find(params[:id])

    if @position.update(position_params)
      redirect_to position_path(@position), notice: "ポジションを更新しました", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def confirm_delete
    @position = current_user.positions.find(params[:id])
  end

  def destroy
    @position = current_user.positions.find(params[:id])

    if @position.destroy
      redirect_to positions_path, notice: "ポジションを削除しました", status: :see_other
    else
      redirect_to position_path(@position), alert: "ポジションを削除できませんでした", status: :see_other
    end
  end

  private

  def position_params
    params.require(:position).permit(
      :asset_type,
      :symbol,
      :side,
      :entry_date,
      :entry_price,
      :price_currency,
      :quantity,
      :quantity_unit
    )
  end
end
