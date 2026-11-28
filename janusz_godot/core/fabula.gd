extends RefCounted
## Port fabula.js: sceny fabularne, zakończenia, tajemniczy klient. Treść scen z data/fabula.json (bez funkcji),
## warunki `when` i `requires` są tu, w kodzie.

const Mathx = preload("res://core/mathx.gd")
static var _beats: Array = []


static func beats() -> Array:
	if _beats.is_empty():
		_beats = JSON.parse_string(FileAccess.get_file_as_string("res://data/fabula.json"))
	return _beats


static func fresh() -> Dictionary:
	return {"fired": [], "flags": {}, "log": [], "ending": null}


static func has(ctx: Dictionary, f: String) -> bool:
	var fl = ctx.get("flags")
	return fl != null and bool(fl.get(f, false))


static func _crew_has(ctx: Dictionary, id: String) -> bool:
	return id in ctx.get("crew", [])


static func when(id: String, c: Dictionary) -> bool:
	var done := float(c.get("done", 0))
	match id:
		"spadek":
			return done == 0.0
		"gienek":
			return done >= 2.0
		"kacper_prawo":
			return done >= 4.0 and _crew_has(c, "kacper") and not has(c, "kacper_prawko")
		"bogdan":
			return done >= 5.0
		"basia":
			return done >= 7.0 and not bool(c.get("accountant", false))
		"donos":
			return done >= 8.0 and float(c.get("taxRisk", 0)) >= 35.0
		"przyslugi":
			var oc = c.get("owedContact")
			if oc == null:
				return false
			if typeof(oc) == TYPE_STRING:
				return oc != ""
			if typeof(oc) == TYPE_BOOL:
				return oc
			return true
		"inwestor":
			return done >= 12.0 and float(c.get("rating", 0)) >= 2.8 and float(c.get("tier", 0)) >= 1.0
		"finał":
			return done >= 18.0
	return false


static func choice_available(beat_id: String, idx: int, ctx: Dictionary) -> bool:
	if beat_id == "inwestor" and idx == 1:
		return float(ctx.get("gossip", 0)) >= 60.0
	return true


static func due(story: Dictionary, ctx: Dictionary):
	for b in beats():
		if b.id in story.fired:
			continue
		if when(b.id, ctx):
			return b
	return null


static func resolve(story: Dictionary, beat_id: String, idx: int) -> Dictionary:
	var b = null
	for x in beats():
		if x.id == beat_id:
			b = x
			break
	assert(b != null, "Nieznana scena " + beat_id)
	var ch: Dictionary = b.choices[idx]
	var s := story.duplicate(true)
	s.fired.append(beat_id)
	for f in ch.effects.get("flags", []):
		s.flags[f] = true
	s.log.append({"beat": beat_id, "title": b.title, "choice": ch.label})
	return {"story": s, "effects": ch.effects}


static func ending(ctx: Dictionary) -> Dictionary:
	var rating := float(ctx.get("rating", 0))
	if has(ctx, "sprzedane"):
		return {"id": "holding", "title": "Holding Bogdana", "text": "Sprzedałeś ziemię. Bogdan-Bud zbudował osiedle, a ty dostałeś posadę „kierownika ds. relacji z mieszkańcami”. Pensja jest, spokój też."}
	if rating >= 4.0 and float(ctx.get("fusz", 0)) <= 25.0:
		return {"id": "uczciwy", "title": "Uczciwy majster", "text": "Dobra robota przyciąga klientów. Twoja rudera stała się marką na osiedlu, a pan Gienek poleca cię znajomym."}
	if float(ctx.get("tier", 0)) >= 3.0 and rating < 3.2:
		return {"id": "krol", "title": "Król fuszerki", "text": "Siedziba lśni, a pod tynkiem… cóż. Wszystko działa do pierwszej kontroli. Pan z teczką już idzie."}
	return {"id": "klasyk", "title": "Janusz Biznesu klasyczny", "text": "Jakoś to jest. Nie bogacz i nie bankrut, ale na osiedlu wszyscy cię znają. „Jakoś to będzie” zostaje twoim hasłem."}


static func roll_mystery(ctx: Dictionary, rng) -> bool:
	return float(ctx.get("done", 0)) >= 4.0 and rng.next() < 0.12


static func resolve_mystery(result: Dictionary) -> Dictionary:
	var idx := float(result.index)
	if idx >= 40.0:
		return {"kind": "kara", "money": -300, "gossip": -10, "text": "🕵️ Tajemniczy klient okazał się kontrolerem jakości. Fuszerka wyszła na jaw: kara 300 zł i zła opinia."}
	if idx <= 15.0:
		return {"kind": "premia", "money": 300, "gossip": 10, "text": "🕵️ Tajemniczy klient okazał się kontrolerem jakości i jest pod wrażeniem: premia 300 zł i dobra opinia."}
	return {"kind": "neutral", "money": 0, "gossip": 0, "text": "🕵️ Tajemniczy klient okazał się kontrolerem jakości. Wynik: „bez uwag, ale bez zachwytów”."}
