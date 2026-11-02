# Optional first account for the private test deployment. Never changes an existing password.
if Rails.env.production? && ENV["BOOTSTRAP_EMAIL"].present? && ENV["BOOTSTRAP_PASSWORD"].present?
  User.find_or_create_by!(email_address: ENV.fetch("BOOTSTRAP_EMAIL").strip.downcase) do |user|
    user.password = ENV.fetch("BOOTSTRAP_PASSWORD")
    user.password_confirmation = ENV.fetch("BOOTSTRAP_PASSWORD")
  end
end
