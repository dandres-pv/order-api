require 'rails_helper'

RSpec.describe OrderCreatorService, type: :service do
  let!(:product1) { create(:product, price: 10, stock_quantity: 10) }
  let!(:product2) { create(:product, price: 5, stock_quantity: 10) }

  context "cuando el stock es suficiente (Escenario Exitoso - Commit)" do
    it "crea el pedido, las líneas de pedido y reduce el stock" do
      params = { line_items: [
        { product_id: product1.id, quantity: 2 }, # 2 * 10 = 20
        { product_id: product2.id, quantity: 1 }  # 1 * 5 = 5
      ] }

      # Esperamos que el código cree nuevos registros
      expect {
        OrderCreatorService.new(params).call
      }.to change(Order, :count).by(1)
       .and change(LineItem, :count).by(2)

      # Verificamos que el stock se redujo
      expect(product1.reload.stock_quantity).to eq(8)
      expect(product2.reload.stock_quantity).to eq(9)

      # Verificamos el precio total
      order = Order.last
      expect(order.total_price).to eq(25.00)
      expect(order.status).to eq("pending")
    end
  end

  context "cuando el stock es insuficiente (Escenario Fallido - Rollback)" do
    it "no crea nada y revierte la transacción" do
      params = { line_items: [
        { product_id: product1.id, quantity: 11 } # Pedimos 11, solo hay 10
      ] }

      # Esperamos que NADA se cree en la DB
      expect {
        OrderCreatorService.new(params).call
      }.to change(Order, :count).by(0)
       .and change(LineItem, :count).by(0)

      # Verificamos que el stock NO cambió
      expect(product1.reload.stock_quantity).to eq(10)
    end
  end
end
