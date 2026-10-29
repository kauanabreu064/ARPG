class InitialEquipmentPackage
  CATALOG = JSON.parse(Rails.root.join("config/initial_equipment_packages.json").read).freeze
end
