class CreateCustomers < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.string :name, null: false
      t.string :email
      t.string :phone, null: false
      t.text :address, null: false
      t.text :notes

      t.timestamps
    end

    add_index :customers, :name
  end
end
