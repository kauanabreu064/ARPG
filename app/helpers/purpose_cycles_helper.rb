module PurposeCyclesHelper
  def purpose_status(purpose)
    return "Cumprido" if purpose.fulfilled?
    purpose.active? ? "Ativo" : "Inerte"
  end
end
