module TeamConcern
  extend ActiveSupport::Concern

  included do
    before_action :set_team
    layout "teams"
  end

  def set_team
    @team = Team.find_by(number: params[:team_number]) if params[:team_number].present?
    unless @team&.access?
      raise ActionController::RoutingError.new("Not Found")
    end
  end

  def restrict_to_team_admin
    redirect_to team_login_path(@team), alert: "log in first" and return unless current_user.present?

    unless current_user&.admin? && current_user.team == @team
      redirect_to root_path, alert: "no access!! go away!"
    end
  end

  def restrict_to_team_member
    redirect_to team_login_path(@team), alert: "log in first" and return unless current_user.present?

    unless current_user&.team == @team
      redirect_to root_path, alert: "no access!! go away!"
    end
  end

  def restrict_to_device
    unless current_user.is_a?(Device) && current_user.team == @team
      render plain: "no access!! go away!", status: :forbidden
    end
  end

  def default_url_options
    { team_number: @team.number }
  end

end
