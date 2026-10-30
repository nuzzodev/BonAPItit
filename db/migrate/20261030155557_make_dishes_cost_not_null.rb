class MakeDishesCostNotNull < ActiveRecord::Migration[8.1]
  def change
    change_column_null :dishes, :cost, false
  end
end
