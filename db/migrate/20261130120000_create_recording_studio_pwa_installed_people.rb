# frozen_string_literal: true

class CreateRecordingStudioPwaInstalledPeople < ActiveRecord::Migration[8.1]
  def change
    create_table :recording_studio_pwa_installed_people, id: :uuid do |table|
      table.uuid :user_id, null: false
      table.datetime :first_seen_at, null: false
      table.datetime :last_seen_at, null: false
      table.string :platform, null: false
      table.timestamps
    end

    add_index :recording_studio_pwa_installed_people, :user_id, unique: true,
                                                                name: "index_rs_pwa_installed_people_on_user_id"
    add_index :recording_studio_pwa_installed_people, :last_seen_at,
              name: "index_rs_pwa_installed_people_on_last_seen_at"
  end
end
