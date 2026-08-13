extends SceneTree

const DataContracts = preload("res://scripts/generated/data_contracts.gd")
const DataStore = preload("res://scripts/core/data_store.gd")

func _init() -> void:
	var failures = []
	var diagnostics = []
	if not DataContracts.EFFECT_OPS.has("hp_damage") or not DataContracts.EFFECT_TARGETS.has("all_enemies"):
		failures.append("schema enums were not generated")
	if DataContracts.CATALOG_SCHEMAS.size() != 23:
		failures.append("catalog/schema manifest count differs")
	if not DataContracts.as_array({}, "fixture/items", diagnostics).is_empty():
		failures.append("invalid array did not use safe fallback")
	if diagnostics.size() != 1 or str(diagnostics[0].get("path", "")) != "fixture/items":
		failures.append("typed accessor did not retain JSON path")
	var store = DataStore.new()
	if not store.load_diagnostics.is_empty():
		failures.append("valid catalogs produced runtime diagnostics: %s" % store.load_diagnostics)
	if store.typed_string({"id": "card_a"}, "id", "cards/0") != "card_a":
		failures.append("typed string accessor rejected valid value")
	if failures.is_empty():
		print("Generated data contract checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)
