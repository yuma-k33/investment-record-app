class CreatePositions < ActiveRecord::Migration[8.1]
  def change
    create_table :positions do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :asset_type, null: false
      t.string :symbol, null: false
      t.integer :side, null: false
      t.date :entry_date, null: false
      t.decimal :entry_price, precision: 24, scale: 12, null: false
      t.string :price_currency, null: false
      t.decimal :quantity, precision: 24, scale: 12, null: false
      t.string :quantity_unit, null: false

      t.timestamps
    end
  end
end
