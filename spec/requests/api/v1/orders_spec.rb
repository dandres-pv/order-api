# spec/requests/api/v1/orders_spec.rb
require 'rails_helper'

RSpec.describe "Api::V1::Orders", type: :request do
  let!(:product) { create(:product, stock_quantity: 10) }

  # Parámetros válidos
  let(:valid_params) do
    { order: { line_items: [ { product_id: product.id, quantity: 3 } ] } }
  end

  # Parámetros inválidos (stock insuficiente)
  let(:invalid_params) do
    { order: { line_items: [ { product_id: product.id, quantity: 11 } ] } }
  end

  describe "POST /api/v1/orders" do
    context "con parámetros válidos" do
      it "crea un pedido y responde 201 Created" do
        post "/api/v1/orders", params: valid_params, as: :json

        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)['total_price']).to eq("30.0")
        expect(product.reload.stock_quantity).to eq(7)
      end
    end

    context "con parámetros inválidos (stock)" do
      it "no crea un pedido y responde 422 Unprocessable Entity" do
        post "/api/v1/orders", params: invalid_params, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)['errors']).to include("Stock insuficiente")
        expect(product.reload.stock_quantity).to eq(10) # Rollback!
      end
    end
  end
end
