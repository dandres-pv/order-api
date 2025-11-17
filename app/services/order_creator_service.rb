class OrderCreatorService
  attr_reader :order

  def initialize(params)
    @line_items_data = params[:line_items] || []
    @order = Order.new(status: "pending")
    @total_price = 0
  end

  def call
    # 1. 🌟 LA TRANSACCIÓN:
    # Todo lo que está dentro de este bloque se ejecuta atómicamente.
    # Si algo falla (lanza una excepción), todo se revierte (Rollback).
    ActiveRecord::Base.transaction do
      # 2. Guardamos la orden inicial (aún sin precio total)
      @order.save!

      # 3. Procesamos cada línea de pedido
      process_line_items

      # 4. Actualizamos el precio total al final
      @order.update!(total_price: @total_price)
    end

    # Si llegamos aquí, fue exitoso
    { success: true, order: @order }

  rescue ActiveRecord::RecordInvalid => e
    # Captura errores de validación (ej. quantity: 0)
    { success: false, errors: e.message }
  rescue StandardError => e
    # Captura nuestro error de stock (o cualquier otro)
    { success: false, errors: e.message }
  end

  private

  def process_line_items
    @line_items_data.each do |item_data|
      product = Product.find(item_data[:product_id])
      quantity = item_data[:quantity].to_i

      # 5. 🚨 LA VERIFICACIÓN CRÍTICA (Disparador del Rollback)
      # Usamos 'find_by' para evitar que 'find' lance un error si el producto no existe
      unless product && product.stock_quantity >= quantity
        # 6. LANZAR LA EXCEPCIÓN: Esto detiene la ejecución
        # y le dice al bloque 'transaction' que haga un Rollback.
        raise "Stock insuficiente para el producto: #{product&.name}"
      end

      # 7. Creamos la línea de pedido
      @order.line_items.create!(
        product: product,
        quantity: quantity,
        unit_price: product.price # Capturamos el precio en este momento
      )

      # 8. Actualizamos el stock (usando 'decrement!' que es atómico)
      product.decrement!(:stock_quantity, quantity)

      # 9. Acumulamos el precio total
      @total_price += product.price * quantity
    end
  end
end
