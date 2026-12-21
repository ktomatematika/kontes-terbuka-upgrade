class HomeController < ApplicationController
  skip_before_action :require_login, only: %i[privacy terms contact]

  def privacy; end
  def terms; end
  def contact; end
end
