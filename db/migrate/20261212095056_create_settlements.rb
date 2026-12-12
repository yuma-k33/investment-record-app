class CreateSettlements < ActiveRecord::Migration[8.1]
  def change
    create_table :settlements do |t|
      t.references :position, null: false, foreign_key: true
      t.date :settlement_date, null: false
      t.decimal :settlement_price, precision: 24, scale: 12, null: false
      t.decimal :quantity, precision: 24, scale: 12, null: false
      t.decimal :profit_loss, precision: 15, scale: 2, null: false

      t.timestamps
    end
  end
end
