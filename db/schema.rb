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

ActiveRecord::Schema[8.1].define(version: 2026_07_04_114135) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "radiocomms_antennas", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "acma_antenna_id", null: false
    t.float "antenna_size"
    t.string "antenna_type"
    t.float "band_max_freq"
    t.string "band_max_freq_unit"
    t.float "band_min_freq"
    t.string "band_min_freq_unit"
    t.datetime "created_at", null: false
    t.float "gain"
    t.string "manufacturer"
    t.string "model"
    t.datetime "updated_at", null: false
    t.index ["acma_antenna_id"], name: "index_radiocomms_antennas_on_acma_antenna_id", unique: true
  end

  create_table "radiocomms_clients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "acma_client_no", null: false
    t.datetime "created_at", null: false
    t.string "licencee"
    t.string "trading_name"
    t.datetime "updated_at", null: false
    t.index ["acma_client_no"], name: "index_radiocomms_clients_on_acma_client_no", unique: true
  end

  create_table "radiocomms_devices", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "acma_antenna_id"
    t.bigint "acma_sdd_id", null: false
    t.bigint "acma_site_id"
    t.float "azimuth"
    t.float "bandwidth"
    t.string "call_sign"
    t.datetime "created_at", null: false
    t.string "device_type"
    t.float "eirp"
    t.string "eirp_unit"
    t.float "frequency"
    t.float "height"
    t.string "licence_no"
    t.string "polarisation"
    t.string "station_name"
    t.integer "sv_id"
    t.float "transmitter_power"
    t.string "transmitter_power_unit"
    t.datetime "updated_at", null: false
    t.index ["acma_antenna_id"], name: "index_radiocomms_devices_on_acma_antenna_id"
    t.index ["acma_sdd_id"], name: "index_radiocomms_devices_on_acma_sdd_id", unique: true
    t.index ["acma_site_id"], name: "index_radiocomms_devices_on_acma_site_id"
    t.index ["licence_no"], name: "index_radiocomms_devices_on_licence_no"
  end

  create_table "radiocomms_licences", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "acma_client_no"
    t.datetime "created_at", null: false
    t.date "date_issued"
    t.date "date_of_expiry"
    t.string "licence_category_name"
    t.string "licence_no", null: false
    t.string "licence_type_name"
    t.string "ship_name"
    t.string "status_text"
    t.integer "sv_id"
    t.datetime "updated_at", null: false
    t.index ["licence_no"], name: "index_radiocomms_licences_on_licence_no", unique: true
  end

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
