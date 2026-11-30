class CreateAdminRoots < ActiveRecord::Migration[8.1]
  def change
    create_table :admin_roots, id: :uuid do |table|
      table.string :name, null: false
      table.timestamps
    end
  end
end
