extends RefCounted
## Port ksiega.js: księga przychodów i kosztów po miesiącach. Księga to Dictionary {months: {klucz: {cats, jobs, hours, net}}}.

const Mathx = preload("res://core/mathx.gd")
const CATS := {
	"zlecenia": {"type": "przychod", "label": "Zlecenia"}, "fuchy": {"type": "przychod", "label": "Fuchy ekipy"}, "zdarzenia": {"type": "przychod", "label": "Zdarzenia i premie"},
	"materialy": {"type": "koszt", "label": "Materiały"}, "transport": {"type": "koszt", "label": "Transport (kurier)"}, "wypadki": {"type": "koszt", "label": "Mandaty i wypadki"},
	"pensje": {"type": "koszt", "label": "Pensje"}, "utrzymanie": {"type": "koszt", "label": "Utrzymanie siedziby"}, "podatki": {"type": "koszt", "label": "Podatki"},
	"kary": {"type": "koszt", "label": "Kary i windykacja"}, "reklamacje": {"type": "koszt", "label": "Reklamacje"}, "kradziez": {"type": "koszt", "label": "Kradzieże"},
	"odsetki": {"type": "koszt", "label": "Odsetki"}, "ubezpieczenie": {"type": "koszt", "label": "Ubezpieczenie OC"}, "urlop": {"type": "koszt", "label": "Urlop"}, "ubrania": {"type": "koszt", "label": "Pranie i ubrania"}, "serwis": {"type": "koszt", "label": "Serwis narzędzi i busa"},
	"zakupy": {"type": "inwestycja", "label": "Inwestycje i zakupy"}, "wadium": {"type": "inwestycja", "label": "Wadium przetargów"}, "dlug": {"type": "dlug", "label": "Pożyczki i spłaty długu"},
	"inne": {"type": "koszt", "label": "Inne"},
}


static func _r2(x: float) -> float:
	return float(Mathx.round_js(x * 100.0)) / 100.0


static func fresh() -> Dictionary:
	return {"months": {}}


static func _month_of(l: Dictionary, key: String) -> Dictionary:
	return l.months[key] if l.months.has(key) else {"cats": {}, "jobs": 0, "hours": 0, "net": 0}


static func _ensure(n: Dictionary, key: String) -> Dictionary:
	if not n.months.has(key):
		n.months[key] = {"cats": {}, "jobs": 0, "hours": 0, "net": 0}
	return n.months[key]


static func book(l: Dictionary, key: String, cat: String, amount: float) -> Dictionary:
	if amount == 0.0:
		return l
	var n := l.duplicate(true)
	var m := _ensure(n, key)
	var old := float(m.cats.get(cat, 0))
	m.cats[cat] = _r2(old + amount)
	return n


static func note_job(l: Dictionary, key: String, net: float, hours: float) -> Dictionary:
	var n := l.duplicate(true)
	var m := _ensure(n, key)
	m.jobs += 1
	m.hours += hours
	m.net += net
	return n


static func summary(l: Dictionary, key: String, unbooked: float = 0.0) -> Dictionary:
	var m := _month_of(l, key)
	var cats: Dictionary = m.cats.duplicate(true)
	if unbooked != 0.0:
		cats["inne"] = _r2(float(cats.get("inne", 0)) + unbooked)
	var income := 0.0
	var costs := 0.0
	var invest := 0.0
	var debt := 0.0
	for c in cats.keys():
		var v := float(cats[c])
		var t: String = CATS[c].type
		if t == "przychod":
			income += v
		elif t == "koszt":
			if c == "inne" and v > 0.0:
				income += v
			else:
				costs += v
		elif t == "inwestycja":
			invest += v
		else:
			debt += v
	income = _r2(income)
	costs = _r2(costs)
	var plus := _r2(income + costs)
	var hours := float(m.hours)
	return {"key": key, "cats": cats, "income": income, "costs": costs, "plus": plus, "invest": invest, "debt": debt, "jobs": m.jobs, "hours": m.hours, "net": m.net,
		"perHour": _r2(float(m.net) / hours) if hours > 0.0 else 0}


static func booked_total(l: Dictionary, key: String) -> float:
	var s := 0.0
	for v in _month_of(l, key).cats.values():
		s += float(v)
	return s


static func keys(l: Dictionary) -> Array:
	var k: Array = l.months.keys()
	k.sort()
	return k
