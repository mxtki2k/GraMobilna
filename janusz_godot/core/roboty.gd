extends RefCounted
## Port logiki z jobs.js: niespodzianki w trakcie roboty, telefony z ulicy. Dane (roboty, klienci, niespodzianki
## z następstwami, poziomy) pochodzą z data/*.json, eksportowanych z JS po wczytaniu generatora .rob.

const Mathx = preload("res://core/mathx.gd")
const PAY_SCALE := 1.4
const CALL_BASE := {"dzien": 0.22, "noc": 0.08}
static var _cache: Dictionary = {}


static func table(name: String):
	if not _cache.has(name):
		_cache[name] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
	return _cache[name]


static func jobs() -> Dictionary:
	return table("roboty")


static func clients() -> Dictionary:
	return table("klienci")


static func levels() -> Array:
	return table("poziomy")


static func get_surprise(job_id: String, id: String):
	var S: Dictionary = table("niespodzianki")
	for x in S.get(job_id, []):
		if x.id == id:
			return x
	return null


## Losuje niespodziankę po ukończeniu kroku (indeks od 0). Następstwa (follow) są pomijane.
static func roll_surprise(job_id: String, done_step: int, rng):
	var S: Dictionary = table("niespodzianki")
	var x = null
	for s in S.get(job_id, []):
		if not s.get("follow", false) and int(s.after) == done_step:
			x = s
			break
	if x != null and rng.next() < float(x.chance):
		return x
	return null


static func call_chance(night: bool, stars = null, waited = null) -> float:
	var st := 2.5 if (stars == null or float(stars) == 0.0) else float(stars)
	var w := 0.0 if waited == null else float(waited)
	var p: float = float(CALL_BASE["noc" if night else "dzien"]) + (st - 2.5) * 0.03 + minf(5.0, w) * 0.04
	return maxf(0.03, minf(0.6, p))


static func roll_call(rng, stars = null, night: bool = false) -> Dictionary:
	var job_ids: Array = jobs().keys()
	var cl_ids: Array = clients().keys()
	var job: String = job_ids[int(floor(rng.next() * job_ids.size()))]
	var client: String = cl_ids[int(floor(rng.next() * cl_ids.size()))]
	var st := 2.5 if (stars == null or float(stars) == 0.0) else float(stars)
	var mult := float(Mathx.round_js((0.9 + rng.next() * 0.7) * (0.8 + st * 0.1) * 10.0)) / 10.0
	return {"job": job, "client": client, "mult": mult, "slot": "noc" if night else "dzien", "call": true}
