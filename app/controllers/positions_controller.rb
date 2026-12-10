class PositionsController < ApplicationController
  before_action :require_login

  def index
    @positions = current_user.positions.order(entry_date: :desc, id: :desc)
  end

  def show
    @position = current_user.positions.find(params[:id])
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
