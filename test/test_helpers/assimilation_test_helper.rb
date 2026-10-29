require_relative "shop_test_helper"

module AssimilationTestHelper
  include ShopTestHelper
  def start_assimilation(kind: "initial", token: SecureRandom.uuid, singular_cards: [])
    ManageAssimilation.start(sheet: @sheet.reload, actor: @master.user, kind: kind, token: token, singular_cards: singular_cards)
  end

  def assimilation_change(event, operation, **attributes)
    ManageAssimilation.change(event: event.reload, actor: operation == "cancel" ? @master.user : @member.user,
      operation: operation, revision: event.revision, attributes: attributes)
  end

  def assimilation_buy(event, key, token: SecureRandom.uuid)
    ManageAssimilation.buy(event: event, actor: @member.user, mutation_key: key, token: token)
  end

  def restore_before_assimilation_entry(entry)
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, actor: @member.user, entry: entry)
    ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve",
      token: request.review_token(CharacterSheetSnapshot.capture(@sheet.reload)))
  end
end
