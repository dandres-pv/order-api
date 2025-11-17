class Api::V1::OrdersController < ApplicationController
  def create
    result = OrderCreatorService.new(order_params).call

    if result[:success]
      render json: result[:order], status: :created
    else
      render json: { errors: result[:errors] }, status: :unprocessable_entity
    end
  end

  private

  def order_params
    params.require(:order).permit(
      line_items: [ :product_id, :quantity ]
    )
  end
end
