require "test_helper"
require "yaml"
require "erb"

class PersonalDeploymentTest < ActiveSupport::TestCase
  test "single database deployment does not require auxiliary databases" do
    with_environment("SINGLE_DATABASE" => "true", "DATABASE_URL" => "postgresql://example.invalid/arpg") do
      configuration = YAML.safe_load(ERB.new(Rails.root.join("config/database.yml").read).result, aliases: true)
      assert_equal "postgresql://example.invalid/arpg", configuration.fetch("production").fetch("url")
      assert_equal "postgresql", configuration.fetch("production").fetch("adapter")
      assert_equal false, configuration.fetch("production").fetch("prepared_statements")
      assert_not configuration.fetch("production").key?("queue")
    end
  end

  test "bootstrap creates one account and never replaces an existing password" do
    with_environment("BOOTSTRAP_EMAIL" => "personal-test@example.com", "BOOTSTRAP_PASSWORD" => "first-test-password") do
      previous_environment = Rails.env
      begin
        Rails.env = "production"
        assert_difference "User.count", 1 do
          load Rails.root.join("script/bootstrap_personal_account.rb")
        end
        user = User.find_by!(email_address: "personal-test@example.com")
        ENV["BOOTSTRAP_PASSWORD"] = "replacement-not-applied"
        assert_no_difference "User.count" do
          load Rails.root.join("script/bootstrap_personal_account.rb")
        end
        assert user.reload.authenticate("first-test-password")
        assert_not user.authenticate("replacement-not-applied")
      ensure
        Rails.env = previous_environment
      end
    end
  end

  private

  def with_environment(values)
    previous = values.to_h { |key, _| [ key, ENV[key] ] }
    values.each { |key, value| ENV[key] = value }
    yield
  ensure
    previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end
end
