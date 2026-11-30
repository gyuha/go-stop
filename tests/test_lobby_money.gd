extends "res://tests/test_case.gd"

func test_MONEY_integer_boundaries_and_truncation() -> void:
	for pair in [[0, "0냥"], [-1, "0냥"], [9999, "9,999냥"], [10000, "1만냥"], [38970, "약 3.89만냥"], [15000000, "1500만냥"], [99999999, "약 9999.99만냥"], [100000000, "1억냥"], [1234567890, "약 12.34억냥"], [1000000000000, "1조냥"], [9223372036854775807, "약 9223372.03조냥"]]:
		assert_eq(LobbyMoney.compact(pair[0]), pair[1])


func test_MONEY_width_and_exact_integer_preservation() -> void:
	var font: Font = load("res://assets/fonts/Fredoka.ttf")
	for amount in [0, 38970, 15000000, 1234567890, 9223372036854775807]:
		var result := LobbyMoney.display(amount, font, 100, 880)
		assert_true(result.font_size >= 75)
		assert_true(font.get_string_size(result.text, HORIZONTAL_ALIGNMENT_LEFT, -1, result.font_size).x <= 880)
	assert_eq(UI.money(9223372036854775807), "9,223,372,036,854,775,807")


func test_MONEY_reduced_precision_never_rounds_up() -> void:
	assert_eq(LobbyMoney.compact(9223372036854775807, 0), "약 9223372조냥")
	assert_eq(LobbyMoney.compact(1234567890, 1), "약 12.3억냥")
	assert_eq(LobbyMoney.compact(1200000000, 1), "12억냥")


func test_MONEY_narrow_wallet_extreme_keeps_korean_unit_and_exact_currency_separate() -> void:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/Fredoka.ttf")
	font.variation_opentype = {2003265652:700.0}
	font.fallbacks = [load("res://assets/fonts/TmoneyRoundWindExtraBold.otf")]
	var display := LobbyMoney.display(9223372036854775807,font,100,486)
	assert_eq(display.text,"약 9223372조")
	assert_eq(display.font_size,75)
	assert_true(font.get_string_size(display.text,HORIZONTAL_ALIGNMENT_LEFT,-1,display.font_size).x <= 486)
