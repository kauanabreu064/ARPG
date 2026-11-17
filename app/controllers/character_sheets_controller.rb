class CharacterSheetsController < ApplicationController
    before_action :set_campaign_and_membership,
                only: [ :show, :new, :create, :edit, :update ]
    before_action :validate_character_sheet_creation, only: [ :new, :create ]
    before_action :validate_character_sheet_editing,
                only: [ :edit, :update ]

    def show
        unless @membership.player?
            redirect_to campaign_path(@campaign), alert: "A consulta está disponível apenas para sua própria ficha de jogador."
            return
        end

        @character_sheet = @membership.character_sheet
        unless @character_sheet&.creation_completed?
            redirect_to campaign_path(@campaign), alert: "Conclua sua ficha para consultá-la."
            return
        end

        @collective_purposes = @membership.current_collective_purposes
        if @campaign.in_progress?
            @inventory_catalog = InventoryCatalog.entries(campaign: @campaign)
            @active_assimilation_event = @character_sheet.assimilation_events.where(status: [ :awaiting_roll, :awaiting_cards, :shopping ]).order(id: :desc).first
            if Rails.env.development? && params[:preview_assimilation] == "1"
                @active_assimilation_event = @character_sheet.assimilation_events.order(id: :desc).first&.dup
                if @active_assimilation_event
                    @active_assimilation_event.id = @character_sheet.assimilation_events.maximum(:id)
                    @active_assimilation_event.status = :awaiting_roll
                    @preview_assimilation_notice = true
                end
            end
            @purpose_cycle_notice = PurposeCycleParticipant.joins(:purpose_cycle).includes(:purpose_cycle)
                .where(campaign_membership: @membership, purpose_cycles: { campaign_id: @campaign.id, status: [ :proposing, :choosing ] })
                .order("purpose_cycles.number DESC").detect do |participant|
                    participant.submitted_at.nil? || (participant.purpose_cycle.choosing? && participant.confirmed_at.nil?)
                end
            if Rails.env.development? && params[:preview_cycle_notice] == "1"
                preview_cycle = @campaign.purpose_cycles.build(number: 2, status: :proposing)
                @purpose_cycle_notice = preview_cycle.participants.build(campaign_membership: @membership, role: :player)
                @preview_cycle_notice = true
            end
            @shop_requests = @character_sheet.shop_characteristic_requests.where(status: [ :pending, :approved ]).order(:id).to_a
            purchases = @character_sheet.shop_purchases.order(id: :desc)
            purchases = purchases.where("id < ?", params[:shop_before].to_i) if params[:shop_before].present?
            @shop_purchases = purchases.limit(50)
        end
    end

    def new
        @character_sheet = @membership.build_character_sheet
        build_missing_personal_purposes
    end

    def create
        attributes = character_sheet_params

        if params[:complete] == "true"
            attributes = attributes.merge(creation_completed: true)
        end

        @character_sheet = @membership.build_character_sheet(attributes)

        if @membership.with_lock { @character_sheet.save }
            return render_draft_result if request.format.json?
            if @character_sheet.creation_completed?
                redirect_to campaign_path(@campaign)
            else
                redirect_to edit_campaign_character_sheet_path(@campaign)
            end
        else
            return render_draft_result(status: :unprocessable_entity) if request.format.json?
            build_missing_personal_purposes
            render :new, status: :unprocessable_entity
        end
    end

    def edit
        @character_sheet = @membership.character_sheet
        build_missing_personal_purposes
    end

    def update
        @character_sheet = @membership.character_sheet
        attributes = character_sheet_params

        if params[:complete] == "true"
            attributes = attributes.merge(creation_completed: true)
        end

        if @membership.with_lock {
          @character_sheet.reload
          if request.format.json? && params[:draft_revision] != @character_sheet.draft_revision
            @draft_conflict = true
            false
          else
            @character_sheet.creation_completed? || @character_sheet.update(reconcile_personal_purposes(attributes))
          end
        }
            return render_draft_result if request.format.json?
            if @character_sheet.creation_completed?
                redirect_to campaign_path(@campaign)
            else
                redirect_to edit_campaign_character_sheet_path(@campaign)
            end
        else
            if request.format.json?
              return render_draft_result(status: @draft_conflict ? :conflict : :unprocessable_entity)
            end
            # A revisão do rascunho vem do banco: os valores recusados ficam só em memória.
            @draft_revision = CharacterSheet.find(@character_sheet.id).draft_revision
            build_missing_personal_purposes
            render :edit, status: :unprocessable_entity
        end
    end
    private

    def reconcile_personal_purposes(attributes)
      submitted = attributes[:personal_purposes_attributes]
      return attributes unless submitted

      entries = submitted.is_a?(Array) ? submitted : submitted.values
      claimed_ids = entries.filter_map { |entry| entry[:id].presence }.map(&:to_s)
      available = @character_sheet.personal_purposes.reject { |purpose| claimed_ids.include?(purpose.id.to_s) }
      entries.each do |entry|
        next if entry[:id].present? || entry[:description].blank?
        matching = available.find { |purpose| purpose.description.to_s.gsub(/\r\n?/, "\n") == entry[:description].to_s.gsub(/\r\n?/, "\n") }
        next unless matching
        entry[:id] = matching.id
        available.delete(matching)
      end
      attributes
    end

    def render_draft_result(status: :ok)
      errors = @draft_conflict ? [ "A ficha mudou em outra aba. Recarregue antes de continuar." ] : CharacterCreationIssues.for(@character_sheet).map(&:message)
      # Failed nested updates remain in memory; the next revision must describe the database.
      @character_sheet.reload if status != :ok && @character_sheet.persisted?
      render json: {
        revision: @character_sheet.draft_revision,
        errors: errors,
        purposes: @character_sheet.personal_purposes.map { |purpose| { id: purpose.id, description: purpose.description } },
        completed: @character_sheet.creation_completed?,
        balance: 7 - @character_sheet.characteristics_cost - @character_sheet.aptitude_upgrades_cost
      }, status: status
    end

    def character_sheet_params
    attributes = params.expect(
        character_sheet: [
        :name,
        :age,
        :generation,
        :significant_event,
        :occupation,
        :initial_equipment_package,
        :initial_artifact_key,
        :keen_sense,
        :influence,
        :perception,
        :potency,
        :reaction,
        :resolution,
        :sagacity,
        :biology,
        :erudition,
        :engineering,
        :geography,
        :medicine,
        :security,
        :weapons,
        :athletics,
        :expression,
        :stealth,
        :manufacturing,
        :survival,
        :determination_level,
        :assimilation_level,
        characteristic_keys: [],
        initial_extra_equipment_keys: [],
        initial_aptitude_upgrades: InitialAptitudeAdvancement::APTITUDES.map(&:to_sym),
        personal_purposes_attributes: [ [
            :id,
            :description
        ] ]
        ]
    )
    attributes[:characteristic_keys] = attributes[:characteristic_keys].reject(&:blank?) if attributes[:characteristic_keys]
    if attributes[:initial_extra_equipment_keys]
      attributes[:initial_extra_equipment_keys] = attributes[:initial_extra_equipment_keys].reject(&:blank?)
    end
    attributes
    end

    def build_missing_personal_purposes
        missing_purposes = 2 - @character_sheet.personal_purposes.size

        missing_purposes.times do
            @character_sheet.personal_purposes.build
        end
    end

    def set_campaign_and_membership
        @campaign = Current.user.campaigns.find(params[:campaign_id])

        @membership = @campaign.campaign_memberships.find_by(
            user: Current.user
        )
    end

    def validate_character_sheet_creation
        unless @campaign.character_creation? || (@campaign.in_progress? && @membership.joined_after_start?)
            redirect_to campaign_path(@campaign), alert: "A criação de ficha não está disponível nesta fase da campanha."
            return
        end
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

    def validate_character_sheet_editing
        if !@membership.player?
            redirect_to campaign_path(@campaign),
                        alert: "Apenas jogadores podem editar uma ficha."
            return
        end

        if !@membership.character_sheet.present?
            redirect_to campaign_path(@campaign),
                        alert: "Você ainda não possui uma ficha nesta mesa."
            return
        end

        if @membership.character_sheet.creation_completed?
            redirect_to campaign_character_sheet_path(@campaign),
                        alert: "A criação desta ficha já foi concluída."
            return
        end
        unless @campaign.character_creation? || (@campaign.in_progress? && @membership.joined_after_start?)
            redirect_to campaign_path(@campaign), alert: "A criação de ficha não está disponível nesta fase da campanha."
            nil
        end
    end
end
