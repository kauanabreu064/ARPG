#!/usr/bin/env ruby
# frozen_string_literal: true

Dir.chdir(File.expand_path("..", __dir__))
# A Discloud usa Ruby "latest"; a versão no log mostra quando o runtime mudar.
warn "Iniciando com Ruby #{RUBY_VERSION}"
require "bundler/setup"
require "dotenv"
Dotenv.load(".env")

ENV["RAILS_ENV"] = "production"
ENV["RACK_ENV"] = "production"
ENV["PORT"] = "8080"
ENV["ASSUME_SSL"] = "true"
ENV["SINGLE_DATABASE"] = "true"
ENV["WEB_CONCURRENCY"] ||= "0"
ENV["RAILS_MAX_THREADS"] ||= "5"
ENV["PORTRAIT_STORAGE"] = "database"
ENV["PORTRAIT_UPLOADS_ENABLED"] = "true"
ENV["PASSWORD_RECOVERY_ENABLED"] ||= "false"

%w[DATABASE_URL SECRET_KEY_BASE APP_HOST].each do |key|
  abort "Variável obrigatória ausente: #{key}" if ENV[key].to_s.empty?
end
abort "Assets ausentes; publique com bin/package-discloud." unless File.file?("public/assets/.manifest.json")

# Do not create accounts or run seeds when migrating an existing installation.
system({ "DATABASE_URL" => ENV.fetch("DATABASE_URL_UNPOOLED", ENV.fetch("DATABASE_URL")) },
  "bin/rails", "db:prepare", exception: true)
exec "bundle", "exec", "puma", "-C", "config/puma.rb", "-b", "tcp://0.0.0.0:8080"
