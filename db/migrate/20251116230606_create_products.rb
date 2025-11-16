class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name, null: false
      t.decimal :price, precision: 10, scale: 2
      t.integer :stock_quantity, null: false, default: 0

      t.timestamps
    end
  end
end
