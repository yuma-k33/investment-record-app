module ApplicationHelper
  def profit_loss_color(profit_loss)
    if profit_loss.positive?
      "text-green-600"
    elsif profit_loss.negative?
      "text-red-600"
    else
      "text-gray-600"
    end
  end
end
