class AddAccessToTeam < ActiveRecord::Migration[8.1]
  def up
    add_column :teams, :access, :boolean, default: false, null: false

    Team.find_each do |team|
      team.update_column(:access, true) if team.team_members.any?
    end
  end
end
