extends PopupBase
## 파산: 바로 충전(파산 구제 ×2 반영)하거나, 충전할 수 없을 때(하루 횟수 소진)는 10분 뒤 대체 지원금을 받는다(docs/06 2절·6절).
## value = "claim" | "fallback_start" | "fallback_claim" | "close".


## data: wallet.bankrupt_options() = {can_claim: bool, limit_reached: bool, fallback_in: int, quote: Dictionary}
func open(data: Variant) -> void:
	clear_content()
	add_title("게임 머니가 부족해요")
	add_text("가장 작은 방은 %s냥부터예요." % UI.money(Rooms.cheapest_entry()), UiTheme.TEXT_DIM)
	var can_claim: bool = data["can_claim"]
	var wait: int = data["fallback_in"]
	var quote: Dictionary = data["quote"]
	var claim_button := add_choice("%s냥 받기" % UI.money(int(quote["amount"])), "claim", null, "green")
	claim_button.disabled = not can_claim
	if can_claim and int(quote["mult"]) > 1:
		add_text("×%d · %s" % [int(quote["mult"]), str(quote["reason_text"])], UiTheme.GOLD)
	if not can_claim:
		add_text("오늘 충전을 모두 썼어요.", UiTheme.TEXT_DIM)
	# 충전할 수 없거나, 이미 대체 지원금을 기다리는 중일 때만 대체 경로를 보여 준다.
	if not can_claim or wait >= 0:
		if wait < 0:
			add_choice("무료 지원금 받기 (10분 뒤 %s냥)" % UI.money(WalletService.FALLBACK_REWARD), "fallback_start", null, "neutral")
		elif wait > 0:
			var b := add_choice("무료 지원금까지 %d분 %02d초" % [wait / 60, wait % 60], "fallback_start", null, "neutral")
			b.disabled = true
		else:
			add_choice("무료 지원금 %s냥 받기" % UI.money(WalletService.FALLBACK_REWARD), "fallback_claim", null, "neutral")
	add_choice("닫기", "close", null, "red")
