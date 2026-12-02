class_name AnalyticsService
extends Node
## Firebase Analytics (Android) & Google Analytics 4 gtag.js (Web) adapter.
## Desktop/test runs are intentionally no-op.
## No user identifiers, card data, or raw balances are sent.

var _core: Object
var _analytics: Object
var _ready_to_log := false
var _is_web := false
var _pending: Array[Dictionary] = []

func _ready() -> void:
	if OS.has_feature("web"):
		_is_web = true
		_ready_to_log = true
		return
	if not Engine.has_singleton("GodotxFirebaseCore") or not Engine.has_singleton("GodotxFirebaseAnalytics"):
		return
	_core = Engine.get_singleton("GodotxFirebaseCore")
	_analytics = Engine.get_singleton("GodotxFirebaseAnalytics")
	_core.core_initialized.connect(_on_core_initialized)
	_analytics.analytics_initialized.connect(_on_analytics_initialized)
	_core.initialize()

func _on_core_initialized(success: bool) -> void:
	if success:
		_analytics.initialize()
	else:
		push_warning("Firebase Core initialization failed")

func _on_analytics_initialized(success: bool) -> void:
	_ready_to_log = success
	if not success:
		push_warning("Firebase Analytics initialization failed")
		_pending.clear()
		return
	for item in _pending:
		_analytics.log_event(item["name"], item["params"])
	_pending.clear()

func log_event(event_name: String, params: Dictionary = {}) -> void:
	if _is_web:
		var js := "if (typeof window.gtag === 'function') { window.gtag('event', %s, %s); }" % [
			JSON.stringify(event_name),
			JSON.stringify(params),
		]
		JavaScriptBridge.eval(js)
		return
	if _analytics == null:
		return
	if _ready_to_log:
		_analytics.log_event(event_name, params)
	elif _pending.size() < 20:
		_pending.append({"name": event_name, "params": params.duplicate()})
