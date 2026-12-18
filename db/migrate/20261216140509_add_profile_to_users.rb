class AddProfileToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string, null: false
    add_column :users, :role, :integer, null: false, default: 1

    add_check_constraint :users,
      "role IN (0, 1, 2)",
      name: "users_valid_role"
  end
end
