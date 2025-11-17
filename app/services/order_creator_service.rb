class OrderCreatorService
  attr_reader :order

  def initialize(params)
    @line_items_data = params[:line_items] || []
    @order = Order.new(status: "pending")
    @total_price = 0
  end

  def call
    ActiveRecord::Base.transaction do
      # Save the order first to get an ID for line items
      @order.save!

      process_line_items

      # Update order total price
      @order.update!(total_price: @total_price)
    end

    # Return success response
    { success: true, order: @order }

  rescue ActiveRecord::RecordInvalid => e
    { success: false, errors: e.message }
  rescue StandardError => e
    { success: false, errors: e.message }
  end

  private

  def process_line_items
    @line_items_data.each do |item_data|
      product = Product.find(item_data[:product_id])
      quantity = item_data[:quantity].to_i

      unless product && product.stock_quantity >= quantity
        # Handle insufficient stock
        raise "Stock insuficiente para el producto: #{product&.name}"
      end

      @order.line_items.create!(
        product: product,
        quantity: quantity,
        unit_price: product.price # Price in this moment
      )

      # Update stock
      product.decrement!(:stock_quantity, quantity)

      # Calculate total price
      @total_price += product.price * quantity
    end
  end
end
