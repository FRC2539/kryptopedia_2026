class PagesController < ApplicationController
  def index
    @teams = Team.where(access: true).sort_by(&:number)
  end
end
