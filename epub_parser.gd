extends RefCounted
class_name EpubParser

static func load_sample_book() -> Array[String]:
	var out: Array[String] = []
	var f := FileAccess.open("res://sample_book.json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary and parsed.has("pages"):
			for p in parsed["pages"]:
				out.append(str(p))
	if out.is_empty():
		out.append("Welcome to CozyEpubReader3D v2.\n\nTap the left or right outer edge of the screen to turn pages.")
	return out
