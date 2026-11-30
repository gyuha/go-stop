class_name LobbyMoney
extends RefCounted
## Wallet amounts are nonnegative signed 64-bit integers; invalid negatives display zero.
## Integer division only: truncation never rounds a displayed balance upward.

static func compact(amount: int, digits: int = 2) -> String:
	var n := maxi(0, amount)
	var unit := 1
	var suffix := ""
	if n >= 1000000000000:
		unit = 1000000000000
		suffix = "조"
	elif n >= 100000000:
		unit = 100000000
		suffix = "억"
	elif n >= 10000:
		unit = 10000
		suffix = "만"
	if unit == 1:
		return UI.money(n) + "냥"
	@warning_ignore("integer_division")
	var whole := n / unit
	var remainder := n % unit
	@warning_ignore("integer_division")
	var precision := 100 if digits == 2 else (10 if digits == 1 else 1)
	@warning_ignore("integer_division")
	var fraction := remainder / (unit / precision)
	var decimal := ""
	if fraction > 0 and digits > 0:
		decimal = (".%02d" if digits == 2 else ".%d") % fraction
		if digits == 2:
			decimal = decimal.trim_suffix("0")
	return ("약 " if remainder % (unit / precision) != 0 else "") + str(whole) + decimal + suffix + "냥"


static func display(amount: int, font: Font, base: int, width: float) -> Dictionary:
	var text := UI.money(maxi(0, amount)) + "냥"
	var lower := int(ceil(base * 0.75))
	var font_size := base
	while font_size > lower and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	var abbreviated := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width
	if abbreviated:
		text = compact(amount)
		font_size = base
		while font_size > lower and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			font_size -= 1
		# Narrow wallet beside the charge button: reduce fractional precision before going below 75%.
		for digits in [1, 0]:
			if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
				break
			text = compact(amount, digits)
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			text = text.trim_suffix("냥")  # Only extreme values: the exact line still carries the currency.
	return {"text": text, "font_size": font_size, "abbreviated": abbreviated}
