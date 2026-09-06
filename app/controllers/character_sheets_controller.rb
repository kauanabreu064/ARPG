class CharacterSheetsController < ApplicationController
    before_action :set_campaign_and_membership, only: [ :new, :create ]
    before_action :validate_character_sheet_creation, only: [ :new, :create ]

    def new
    @character_sheet = @membership.build_character_sheet
    end

    def create
        @character_sheet = @membership.build_character_sheet(character_sheet_params)

        if @character_sheet.save
            redirect_to campaign_path(@campaign)
        else
            render :new, status: :unprocessable_entity
        end
    end
    private

    def character_sheet_params
    params.expect(character_sheet: [ :name ])
    end

    def set_campaign_and_membership
        @campaign = Current.user.campaigns.find(params[:campaign_id])

        @membership = @campaign.campaign_memberships.find_by(
            user: Current.user
        )
    end

    def validate_character_sheet_creation
        if !@membership.player?
            redirect_to campaign_path(@campaign),
                        alert: "Apenas jogadores podem criar uma ficha."
            return
        end

        if @membership.character_sheet.present?
            redirect_to campaign_path(@campaign),
                        alert: "Você já possui uma ficha nesta mesa."
            nil
        end
    end
end
