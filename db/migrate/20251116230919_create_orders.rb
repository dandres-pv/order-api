class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.string :status
      t.decimal :total_price, precision: 10, scale: 2

      t.timestamps
    end
  end
end
