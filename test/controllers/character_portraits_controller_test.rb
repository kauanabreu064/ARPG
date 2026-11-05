require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CharacterPortraitsControllerTest < ActionDispatch::IntegrationTest
  include ShopTestHelper

  setup do
    prepare_shop
    @image = Tempfile.new([ "portrait", ".png" ])
    @image.binmode
    @image.write(Vips::Image.black(40, 60).pngsave_buffer)
    @image.flush
    @path = campaign_character_portrait_path(@campaign, membership_id: @member.id)
  end

  teardown { @image.close! }

  test "owner uploads normalized portrait and fellow campaign member can view it" do
    sign_in_as(@member.user)
    version = @campaign.reload.sync_version
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    assert_redirected_to campaign_character_sheet_path(@campaign)
    assert @sheet.reload.portrait.attached?
    assert_equal "image/webp", @sheet.portrait.content_type
    assert_operator @campaign.reload.sync_version, :>, version
    sign_in_as(@master.user)
    get @path
    assert_response :success
    assert_equal "image/webp", response.media_type
    assert_equal "private, no-store", response.headers["Cache-Control"]
    get campaign_player_character_sheet_path(@campaign, membership_id: @member.id)
    assert_select ".character-portrait img", count: 1
    assert_select ".portrait-editor", count: 0
  end

  test "database storage keeps an uploaded portrait readable after reloading the sheet" do
    previous_service = ActiveStorage::Blob.service
    ActiveStorage::Blob.service = ActiveStorage::Service.configure(:database, database: { service: "Database" })
    sign_in_as(@member.user)
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }

    assert_redirected_to campaign_character_sheet_path(@campaign)
    assert @sheet.reload.portrait.attached?
    assert_equal "database", @sheet.portrait.blob.service_name
    get @path
    assert_response :success
    assert_equal "image/webp", response.media_type
    assert_operator response.body.bytesize, :>, 0
  ensure
    ActiveStorage::Blob.service = previous_service
  end

  test "cropped portrait keeps the preview aspect ratio after server normalization" do
    @image.rewind
    @image.truncate(0)
    @image.write(Vips::Image.black(840, 1080).jpegsave_buffer)
    @image.flush
    sign_in_as(@member.user)
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/jpeg") }

    assert_redirected_to campaign_character_sheet_path(@campaign)
    saved = Vips::Image.new_from_buffer(@sheet.reload.portrait.download, "")
    assert_equal [ 840, 1080 ], [ saved.width, saved.height ]
  end

  test "master cannot replace the player portrait and outsiders cannot read it" do
    sign_in_as(@master.user)
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    assert_response :not_found
    @campaign.campaign_memberships.where(user: @master.user).delete_all
    get @path
    assert_response :not_found
  end

  test "personal deployment rejects uploads when storage is disabled" do
    previous = ENV["PORTRAIT_UPLOADS_ENABLED"]
    ENV["PORTRAIT_UPLOADS_ENABLED"] = "false"
    sign_in_as(@member.user)
    get campaign_character_sheet_path(@campaign)
    assert_select ".portrait-editor", count: 0
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    assert_response :not_found
    assert_not @sheet.reload.portrait.attached?
  ensure
    previous.nil? ? ENV.delete("PORTRAIT_UPLOADS_ENABLED") : ENV["PORTRAIT_UPLOADS_ENABLED"] = previous
  end

  test "invalid upload is rejected without attachment" do
    sign_in_as(@member.user)
    @image.rewind
    @image.truncate(0)
    @image.write("not an image")
    @image.flush
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    assert_redirected_to campaign_character_sheet_path(@campaign)
    assert_not @sheet.reload.portrait.attached?
    assert_match "Escolha uma imagem", flash[:alert]
  end

  test "owner can remove portrait but cannot change it after campaign ends" do
    sign_in_as(@member.user)
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    delete @path
    assert_redirected_to campaign_character_sheet_path(@campaign)
    assert_not @sheet.reload.portrait.attached?
    @campaign.finished!
    patch @path, params: { portrait: Rack::Test::UploadedFile.new(@image.path, "image/png") }
    assert_response :not_found
  end
end
