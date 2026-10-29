class EquipmentProposal < ApplicationRecord
  class Error < StandardError; end
  DEFINITION_ATTRIBUTES = %w[name kind description effects scarcity quality].freeze

  belongs_to :character_sheet
  belongs_to :requested_by, class_name: "User"
  belongs_to :reviewed_by, class_name: "User", optional: true
  belongs_to :revision_of, class_name: "EquipmentProposal", optional: true
  enum :kind, { common: 0, artifact: 1 }, validate: true
  enum :status, { pending: 0, approved: 1, rejected: 2 }
  attr_readonly(*DEFINITION_ATTRIBUTES, :character_sheet_id, :requested_by_id, :revision_of_id, :request_token)

  validates :name, presence: true, length: { maximum: 200 }
  validates :description, presence: true, length: { maximum: 4000 }
  validates :effects, presence: true, if: :artifact?
  validates :effects, length: { maximum: 4000 }
  validates :review_comment, length: { maximum: 2000 }
  validates :scarcity, :quality, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 6 }
  validates :request_token, format: { with: /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i }

  def self.submit(sheet:, actor:, attributes:, revision_of: nil)
    sheet.with_lock do
      member = sheet.campaign_membership
      unless member.player? && member.user_id == actor.id && sheet.creation_completed? && member.campaign.reload.in_progress?
        raise Error, "Somente o jogador pode propor equipamentos para sua ficha durante a campanha."
      end
      if revision_of && (!revision_of.approved? || revision_of.character_sheet.campaign_membership.campaign_id != member.campaign_id)
        raise Error, "A proposta original precisa estar aprovada nesta campanha."
      end
      values = attributes.to_h.stringify_keys.slice(*DEFINITION_ATTRIBUTES, "request_token")
      proposal = new(values.merge(character_sheet: sheet, requested_by: actor, revision_of: revision_of))
      existing = where(character_sheet: sheet, request_token: proposal.request_token).first
      if existing
        same = DEFINITION_ATTRIBUTES.all? { |key| existing.public_send(key) == proposal.public_send(key) } && existing.revision_of_id == revision_of&.id
        raise Error, "Este formulário já foi usado para outra proposta." unless same
        next existing
      end
      proposal.save!
      proposal
    end
  end

  def review_by(actor:, decision:, comment: "")
    character_sheet.with_lock do
      with_lock do
        campaign = character_sheet.campaign_membership.campaign
        raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.find_by(user: actor)&.master?
        raise Error, "A campanha precisa estar em andamento." unless campaign.reload.in_progress?
        raise Error, "Decisão inválida." unless %w[approve reject].include?(decision)
        next :already_reviewed unless pending?

        update!(status: decision == "approve" ? :approved : :rejected,
          reviewed_by: actor, reviewed_at: Time.current, review_comment: comment)
        if approved?
          ManageCharacterInventory.call(sheet: character_sheet, actor: actor, action: "add", attributes: {
            revision: character_sheet.inventory_revision, catalog_key: "custom:#{id}", quantity: "1"
          })
        end
        :reviewed
      end
    end
  end

  def catalog_entry
    { "name" => name, "kind" => kind, "description" => description, "effects" => effects,
      "scarcity" => scarcity, "quality" => quality, "proposal_id" => id, "traits" => [] }
  end
end
