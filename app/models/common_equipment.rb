class CommonEquipment
  CATALOG = JSON.parse(Rails.root.join("config/common_equipment.json").read).freeze
end
