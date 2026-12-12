# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_12_095056) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "positions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "asset_type", null: false
    t.string "symbol", null: false
    t.integer "side", null: false
    t.date "entry_date", null: false
    t.decimal "entry_price", precision: 24, scale: 12, null: false
    t.string "price_currency", null: false
    t.decimal "quantity", precision: 24, scale: 12, null: false
    t.string "quantity_unit", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_positions_on_user_id"
  end

  create_table "settlements", force: :cascade do |t|
    t.bigint "position_id", null: false
    t.date "settlement_date", null: false
    t.decimal "settlement_price", precision: 24, scale: 12, null: false
    t.decimal "quantity", precision: 24, scale: 12, null: false
    t.decimal "profit_loss", precision: 15, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position_id"], name: "index_settlements_on_position_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "positions", "users"
  add_foreign_key "settlements", "positions"
end
