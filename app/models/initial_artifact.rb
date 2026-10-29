class InitialArtifact
  CATALOG = JSON.parse(Rails.root.join("config/initial_artifacts.json").read).freeze
end
