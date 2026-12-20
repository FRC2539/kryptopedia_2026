class GenerateEventExportJob < ApplicationJob
  queue_as :default

  def perform(*args)
    export = args[0]

    file = Tempfile.new("#{export.scouted_event.code}_#{Time.now.to_i}")
    Zip::OutputStream.open(file.path) do |zipfile|

      sheet = RODF::Spreadsheet.new

      sheet.table "teams" do |t|
        t.row do |r|
          r.cell "Number"
          r.cell "Nickname"
        end
        export.scouted_event.teams.each do |team|
          t.row do |r|
            r.cell team.number
            r.cell team.nickname
          end
        end
      end

      sheet.table "matches" do |t|
        t.row do |r|
          r.cell "Comp Level"
          r.cell "Match Number"
          r.cell "Red 1"
          r.cell "Red 2"
          r.cell "Red 3"
          r.cell "Blue 1"
          r.cell "Blue 2"
          r.cell "Blue 3"
        end
        export.scouted_event.matches.each do |m|
          t.row do |r|
            r.cell m.comp_level
            r.cell m.number
            r.cell m.red1&.number
            r.cell m.red2&.number
            r.cell m.red3&.number
            r.cell m.blue1&.number
            r.cell m.blue2&.number
            r.cell m.blue3&.number
          end
        end
      end

      scouting_data = export.scouted_event.scouting_data_items
      scouting_data_types = scouting_data.map(&:data_type).uniq

      includes_deleted_item = false

      scouting_data_types.each do |data_type|
        items = scouting_data.select { |d| d.data_type == data_type }
        columns = items.map(&:data).flat_map(&:keys).uniq
        columns.reject! { |col| col.include?("comment") } if export.includes_comments == false

        sheet.table data_type.humanize.pluralize do |t|
          t.row do |r|
            r.cell "uid"
            r.cell "Scouter hashid"
            r.cell "deleted at"
            r.cell "created at"
            r.cell "updated at"
            columns.each { |col| r.cell col.humanize }
          end
          items.each do |item|
            includes_deleted_item = true if item.deleted_at.present?
            t.row do |r|
              r.cell item.uid
              r.cell item.team_member.hashid
              r.cell item.deleted_at.to_i
              r.cell item.created_at.to_i
              r.cell item.updated_at.to_i
              columns.each { |col| r.cell item.data[col] }
            end
          end
        end
      end

      zipfile.put_next_entry("data.ods")
      zipfile.write(sheet.bytes)

      if export.includes_images
        scouting_data.each do |d|
          if d.image.attached?
            zipfile.put_next_entry("images/#{d.image.filename.to_str}")
            zipfile.write(d.image.download)
          end
        end
      end

      if export.includes_readme
        pdf = Prawn::Document.new

        pdf.canvas do
          pdf.fill_color export.scouted_event.owner.colors[:primary].delete("#")
          pdf.fill_rectangle [pdf.bounds.top_left, pdf.bounds.top], pdf.bounds.width, 100
        end

        pdf.fill_color "ffffff"
        pdf.text "Kryptopedia Event Export", size: 24, style: :bold
        pdf.move_down 10
        pdf.text "#{export.scouted_event.season.year} #{export.scouted_event.season.game_name} — Team #{export.scouted_event.owner.number} at #{export.scouted_event.name}"

        pdf.move_down 20
        pdf.fill_color "000000"
        pdf.text "Generated #{Time.now.strftime("%Y-%m-%d %H:%M:%S")}", size: 10

        pdf.move_down 50
        pdf.bounding_box([0, pdf.cursor], width: pdf.bounds.width) do
          pdf.pad(15) do
            pdf.indent(15, 15) do
              # TODO make this customizable from the dashboard, per-export or global for team?
              # should we have per-season data decoding instructions too or is that too much
              pdf.text "Thank you so much for scouting with us!! The tables and stuff in the app should hopefully be enough to help you explore the data, but if you want to do something special here's all the raw data. If you have any questions about this or the app please let me know! I hope this was useful for your team :) -Dominic"
            end
          end

          pdf.stroke_color export.scouted_event.owner.colors[:secondary].delete("#")
          pdf.stroke_rounded_rectangle pdf.bounds.top_left, pdf.bounds.width, pdf.bounds.height, 10
        end

        pdf.move_down 50
        pdf.text "Welcome to your event data export! You'll find all the data collected at this event, along with some supporting data, in the <i>data.ods</i> spreadsheet file.", inline_format: true
        pdf.move_down 10
        pdf.text "Be aware that <b>this is very raw app data</b> and the format of some of it isn't the most user-friendly. Sorry. If you're looking for information about what certain values mean, <i>/lib/models</i> in the app code might be a good place to look.#{" The data file also includes \"deleted\" data, which might be duplicates or other invalid data that you probably want to exclude from your analysis- look for where \"deleted at\" is anything other than \"0\"." if includes_deleted_item}", inline_format: true
        pdf.move_down 10
        pdf.text "You'll also find any photos collected at this event in the <i>images</i> folder.", inline_format: true if export.includes_images

        zipfile.put_next_entry("README.pdf")
        zipfile.write(pdf.render)
      end
    end

    export.file.attach(io: file, filename: "#{export.scouted_event.code}_#{Time.now.to_i}.zip", content_type: "application/zip")

    file.unlink
  end
end
