class TeamMemberMailerPreview < ActionMailer::Preview
  def verification_code_email
    team_member = TeamMember.find_by(email: "dominic@userexe.me")
    TeamMemberMailer.verification_code_email(team_member)
  end
end