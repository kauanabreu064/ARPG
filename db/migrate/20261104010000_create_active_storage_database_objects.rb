class CreateActiveStorageDatabaseObjects < ActiveRecord::Migration[8.1]
  def change
    create_table :active_storage_database_objects, id: false do |t|
      t.string :key, null: false, primary_key: true
      t.binary :data, null: false
    end
  end
end
