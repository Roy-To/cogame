extends Node
class_name RuntimeDiagnostics

const MAX_FRAME_SAMPLES = 300

var _frame_ms: Array[float] = []

func _process(delta: float) -> void:
	_frame_ms.append(delta * 1000.0)
	if _frame_ms.size() > MAX_FRAME_SAMPLES:
		_frame_ms.remove_at(0)

func snapshot() -> Dictionary:
	var sorted = _frame_ms.duplicate()
	sorted.sort()
	return {
		"sample_count": sorted.size(),
		"frame_ms_p50": _percentile(sorted, 0.50),
		"frame_ms_p95": _percentile(sorted, 0.95),
		"frame_ms_max": sorted[-1] if not sorted.is_empty() else 0.0,
		"node_count": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resource_count": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"orphan_node_count": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"static_memory_peak_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))
	}

func _percentile(sorted: Array[float], percentile: float) -> float:
	if sorted.is_empty():
		return 0.0
	var index = clampi(int(ceil((sorted.size() - 1) * percentile)), 0, sorted.size() - 1)
	return float(sorted[index])
