class ScoutedEventsController < ApplicationController
  include TeamConcern
  before_action :restrict_to_team_admin, except: [:schedule]
  before_action :set_scouted_event, except: [:index, :new, :create, :edit, :update, :destroy]

  layout "teams", only: [:index, :new, :create]

  def index
    @scouted_events = @team.scouted_events
    @seasons = @scouted_events.map(&:season).uniq.sort_by(&:year).reverse
    @selected_season = params[:season].present? ? Season.new(params[:season].to_i) : @seasons.first
    @scouted_events = @scouted_events.select { |event| event.season == @selected_season } if @selected_season.present?
  end

  def new
    @scouted_event = @team.scouted_events.new
  end

  def create
    @scouted_event = @team.scouted_events.new(new_scouted_event_params)

    if @scouted_event.tba_sync
      begin
        tba_event_data = TBAService.event_info(Date.current.year, @scouted_event.code)
      rescue Faraday::ResourceNotFound
        @scouted_event.errors.add(:code, "is invalid or not found on The Blue Alliance")
        render :new, status: :unprocessable_entity and return
      end
    end

    if tba_event_data.present?
      @scouted_event.name = tba_event_data["name"]
      @scouted_event.start_date = tba_event_data["start_date"]
      @scouted_event.end_date = tba_event_data["end_date"]

      if @scouted_event.name.include? "presented by"
        @scouted_event.name = @scouted_event.name.split("presented by").first.strip
      end

      if @scouted_event.name.ends_with? "District Championship"
        # TODO can cause problems with importing multiple championships. resolve after multiple years finished
        @scouted_event.name = "District Championship"
      end
      if @scouted_event.name.match?(/.+ District .+ Event$/)
        @scouted_event.name = @scouted_event.name.sub(/.+ District (.+) Event$/, '\1')
      end
    end

    if @scouted_event.save
      redirect_to edit_team_scouted_event_path(@team, @scouted_event), notice: "Scouted event created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @scouted_event = @team.scouted_events.find_by_hashid!(params[:id])

    if @scouted_event.test?
      @scouted_event.destroy!
      redirect_to team_scouted_events_path(@team), notice: "bye scouted event :("
    else
      redirect_to team_scouted_events_path(@team), alert: "Cannot delete a real scouted event."
    end
  end

  def edit
    @scouted_event = @team.scouted_events.find_by_hashid!(params[:id])
  end

  def update
    @scouted_event = @team.scouted_events.find_by_hashid!(params[:id])
    if @scouted_event.update(scouted_event_params)
      redirect_to edit_team_scouted_event_path(@team), notice: "Scouted event updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def index_teams
    @teams = @scouted_event.teams
  end

  def download_teams
    redirect_to edit_team_scouted_event_path(@scouted_event), alert: "TBA Sync is disabled" and return unless @scouted_event.tba_sync?

    teams_numbers = TBAService.event_teams(@scouted_event.season.year, @scouted_event.code).map { |team_data| team_data["team_number"] }
    teams = teams_numbers.map { |num| Team.find_or_create_by!(number: num) }

    @scouted_event.teams = teams

    redirect_to team_scouted_event_teams_path(@scouted_event), notice: "Teams downloaded!"
  end

  def schedule
    @matches = @scouted_event.matches
    # existing_assignments = @scouted_event.match_scouting_assignments
    # @assignments = @matches.map do |match|
    #
    # end
    @can_edit = current_user&.admin? && current_user.team == @team
  end

  def exports
    @new_export = @scouted_event.exports.new
    @exports = @scouted_event.exports.order(created_at: :desc)
  end

  def enqueue_export
    @new_export = @scouted_event.exports.new(new_export_params.merge(team_member: current_user))
    @new_export.save!
    GenerateEventExportJob.perform_later(@new_export)
    redirect_to team_scouted_event_exports_path(@scouted_event), notice: "Export queued, check back in a little bit"
  end

  private

  def new_scouted_event_params
    params.require(:scouted_event).permit(:name, :test, :code, :start_date, :end_date, :tba_sync)
  end

  def scouted_event_params
    params.require(:scouted_event).permit(:name, :code, :start_date, :end_date, :tba_sync, :min_app_version, :max_app_version)
  end

  def set_scouted_event
    @scouted_event = @team.scouted_events.find_by_hashid!(params[:scouted_event_id])
  end

  def new_export_params
    params.require(:scouted_event_export).permit(:includes_comments, :includes_images, :includes_readme)
  end
end
