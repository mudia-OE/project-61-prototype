extends RefCounted
class_name HistoryResolver

static func present_variant(events: Dictionary, elapsed_minutes: float) -> String:
	if events.get("preserved", false):
		return "archive"
	if elapsed_minutes >= 90.0:
		return "baseline"
	return "baseline"

static func artifact_position(era: String, variant: String) -> Vector2:
	if era == "past":
		return Vector2(370, 285)
	if variant == "archive":
		return Vector2(515, 164)
	return Vector2(604, 300)
