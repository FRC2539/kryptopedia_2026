class ReworkScoutedEventExports < ActiveRecord::Migration[8.1]
  def up
    old_exports = connection.exec_query "SELECT * FROM scouted_event_exports"

    drop_table :scouted_event_exports

    create_table :scouted_event_exports do |t|
      t.references :scouted_event, null: false, foreign_key: true
      t.references :team_member, null: false, foreign_key: true
      t.boolean :includes_comments, null: false
      t.boolean :includes_images, null: false
      t.boolean :includes_readme, null: false

      t.timestamps
    end

    old_exports.rows.each do |export|
      execute <<-SQL
        INSERT INTO scouted_event_exports (scouted_event_id, team_member_id, includes_comments, includes_images, includes_readme, created_at, updated_at)
        VALUES (#{export[1]}, #{export[3]}, #{!export[2]}, false, false, '#{export[4]}', '#{export[5]}');
      SQL
    end

    execute <<-SQL
        UPDATE active_storage_attachments
        SET record_type = 'ScoutedEvent::Export'
        WHERE record_type = 'ScoutedEventExport'
    SQL
  end
end
