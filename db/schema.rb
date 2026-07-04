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

ActiveRecord::Schema[8.1].define(version: 2026_07_04_065207) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "radiocomms_sites", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "acma_site_id", null: false
    t.datetime "created_at", null: false
    t.float "latitude", null: false
    t.float "longitude", null: false
    t.string "name"
    t.string "postcode"
    t.string "state"
    t.datetime "updated_at", null: false
    t.index ["acma_site_id"], name: "index_radiocomms_sites_on_acma_site_id", unique: true
    t.index ["latitude", "longitude"], name: "index_radiocomms_sites_on_latitude_and_longitude"
  end
end
