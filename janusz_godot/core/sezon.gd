extends RefCounted
## Port sezon.js: wydarzenia sezonowe (okna kalendarza, mnożniki popytu, wypłat, cen).

const Czas = preload("res://core/czas.gd")
const Mathx = preload("res://core/mathx.gd")
const EVENTS := [
	{"id": "zima", "name": "Zima stulecia", "em": "❄️", "from": [11, 15], "to": [1, 15], "text": "Grzejniki i krany pękają, okna ciągną. Bus gorzej odpala.", "demand": {"grzejnik": 1.6, "kran": 1.3, "okno": 1.2, "syfon": 1.15}, "bus": 1.25},
	{"id": "roztopy", "name": "Wiosenne roztopy", "em": "💧", "from": [2, 10], "to": [3, 25], "text": "Piwnice zalane, rury rozmarznięte. Hydraulicy w cenie.", "demand": {"syfon": 1.5, "kran": 1.25, "plytki": 1.1}},
	{"id": "remonty", "name": "Sezon remontowy", "em": "🎨", "from": [3, 26], "to": [5, 30], "text": "Wszyscy odświeżają mieszkania przed latem.", "demand": {"malowanie": 1.3, "sciana": 1.25, "plytki": 1.25, "drzwi": 1.15}},
	{"id": "wakacje", "name": "Wakacje", "em": "🏖️", "from": [5, 1], "to": [6, 31], "text": "Klienci na urlopach, mniej zleceń i niższe stawki.", "pay": 0.95},
	{"id": "bf", "name": "Black Friday w Alledrogo", "em": "🛒", "from": [10, 22], "to": [10, 30], "text": "Narzędzia i ubrania tańsze o 25%. Podróbki też.", "toolPrice": 0.75, "clothesPrice": 0.75},
	{"id": "swieta", "name": "Świąteczne porządki", "em": "🎄", "from": [10, 10], "to": [11, 24], "text": "Przed świętami wszyscy chcą coś naprawić i dają napiwki.", "demand": {"malowanie": 1.3, "sciana": 1.2, "polka": 1.2, "gniazdko": 1.1}, "pay": 1.08},
]


static func _ord(m: int, d: int) -> int:
	return m * 100 + d


static func in_range(m: int, d: int, from: Array, to: Array) -> bool:
	var x := _ord(m, d)
	var a := _ord(int(from[0]), int(from[1]))
	var b := _ord(int(to[0]), int(to[1]))
	return (x >= a and x <= b) if a <= b else (x >= a or x <= b)


static func active(clock: float) -> Array:
	var d := Czas.date_of(clock)
	var out: Array = []
	for e in EVENTS:
		if in_range(d.m, d.day, e.from, e.to):
			out.append(e)
	return out


static func _prod(clock: float, key: String) -> float:
	var p := 1.0
	for e in active(clock):
		p *= float(e.get(key, 1.0))
	return p


static func demand(clock: float, job_id: String) -> float:
	var p := 1.0
	for e in active(clock):
		var dm: Dictionary = e.get("demand", {})
		p *= float(dm.get(job_id, 1.0))
	return p


static func pay(clock: float) -> float:
	return float(Mathx.round_js(_prod(clock, "pay") * 1000.0)) / 1000.0


static func bus(clock: float) -> float:
	return _prod(clock, "bus")


static func tool_price(clock: float) -> float:
	return _prod(clock, "toolPrice")


static func clothes_price(clock: float) -> float:
	return _prod(clock, "clothesPrice")
