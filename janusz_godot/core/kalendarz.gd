extends RefCounted
## Port kalendarz.js: pory roku (12 dni gry), popyt na roboty, pogoda. Tabela popytu (łącznie z robotami z generatora)
## pochodzi z data/popyt.json, eksportowanego z JS (tools/export_dane.js).

const Mathx = preload("res://core/mathx.gd")
const SEASONS := ["wiosna", "lato", "jesień", "zima"]
const DAYS_PER_SEASON := 12
static var _demand: Dictionary = {}


static func demand_table() -> Dictionary:
	if _demand.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/popyt.json"))
		_demand = parsed if parsed != null else {}
	return _demand


static func season_of(day: int) -> Dictionary:
	var d := maxi(1, day) - 1
	var idx := Mathx.fdiv(d, DAYS_PER_SEASON) % 4
	return {"name": SEASONS[idx], "idx": idx, "dayInSeason": (d % DAYS_PER_SEASON) + 1, "year": Mathx.fdiv(d, DAYS_PER_SEASON * 4) + 1}


static func demand_mult(season: String, job_id: String) -> float:
	var t := demand_table()
	if t.has(job_id) and t[job_id].has(season) and float(t[job_id][season]) != 0.0:
		return float(t[job_id][season])
	return 1.0


## Opóźnienie pogodowe w minutach: {delay, text}. rng: obiekt z next().
static func weather(season: String, rng) -> Dictionary:
	if season == "zima" and rng.next() < 0.4:
		return {"delay": 2 + int(floor(rng.next() * 3.0)), "text": "❄️ Mróz: farba nie schnie, ręce grabieją. Tracisz kilka minut."}
	if season == "jesień" and rng.next() < 0.35:
		return {"delay": 1 + int(floor(rng.next() * 2.0)), "text": "🌧️ Deszcz: wszystko się ślizga i trzeba czekać. Tracisz kilka minut."}
	if season == "lato" and rng.next() < 0.2:
		return {"delay": 1, "text": "☀️ Upał: przerwa na wodę. Minuta w plecy."}
	return {"delay": 0, "text": ""}


static func mood_penalty(season: String, comfort: float) -> float:
	return clampf(8.0 - comfort * 0.4, 0.0, 8.0) if season == "zima" else 0.0
