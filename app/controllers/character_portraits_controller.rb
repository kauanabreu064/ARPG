class CharacterPortraitsController < ApplicationController
  before_action :set_character
  before_action :require_owner, only: [ :update, :destroy ]

  def show
    raise ActiveRecord::RecordNotFound unless @sheet.portrait.attached?

    response.headers["Cache-Control"] = "private, no-store"
    response.headers["X-Content-Type-Options"] = "nosniff"
    send_data @sheet.portrait.download, type: "image/webp", disposition: "inline"
  end

  def update
    upload = params[:portrait]
    unless upload.is_a?(ActionDispatch::Http::UploadedFile) && upload.size.between?(1, 5.megabytes) &&
        %w[image/jpeg image/png image/webp].include?(Marcel::MimeType.for(upload.tempfile))
      redirect_to destination, alert: "Escolha uma imagem JPG, PNG ou WebP de até 5 MB."
      return
    end

    source = Vips::Image.new_from_file(upload.tempfile.path, access: :sequential)
    if source.width * source.height > 24_000_000
      redirect_to destination, alert: "A imagem é grande demais. Use um retrato de até 24 megapixels."
      return
    end
    output = ImageProcessing::Vips.source(upload.tempfile).resize_to_limit(1200, 1200).convert("webp").saver(strip: true).call
    @sheet.portrait.attach(io: output, filename: "retrato.webp", content_type: "image/webp")
    @sheet.update!(updated_at: Time.current)
    redirect_to destination, notice: "Retrato atualizado."
  rescue Vips::Error, ImageProcessing::Error
    redirect_to destination, alert: "Não foi possível ler essa imagem. Escolha outro arquivo."
  ensure
    output&.close!
  end

  def destroy
    @sheet.portrait.purge
    @sheet.update!(updated_at: Time.current)
    redirect_to destination, notice: "Retrato removido."
  end

  private

  def set_character
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @member = @campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    @sheet = @member.character_sheet || raise(ActiveRecord::RecordNotFound)
  end

  def require_owner
    raise ActiveRecord::RecordNotFound unless @member.user_id == Current.user.id && !@campaign.finished? && ENV["PORTRAIT_UPLOADS_ENABLED"] != "false"
  end

  def destination
    campaign_character_sheet_path(@campaign)
  end
end
