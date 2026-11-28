extends RefCounted
## Port ubezpieczenie.js (OC). Nazwa pliku jak w JS-owym globalu: Ubezp.

const Mathx = preload("res://core/mathx.gd")
const BASE := 40
const PER_CLAIM := 10
const COVER := {"reklamacja": 0.6, "wypadek": 0.8}
const DEDUCT := 100
const MAX := 120


static func fresh() -> Dictionary:
	return {"active": false, "history": 0}


static func premium(oc: Dictionary) -> int:
	return mini(MAX, BASE + Mathx.round_js(float(oc.history) * PER_CLAIM))


static func toggle(oc: Dictionary, on: bool) -> Dictionary:
	var r := oc.duplicate(true)
	r["active"] = on
	return r


## claim: {kind, amount}. Zwraca {insurer, you, oc}.
static func cover(oc: Dictionary, claim: Dictionary) -> Dictionary:
	if not oc.active:
		return {"insurer": 0, "you": claim.amount, "oc": oc.duplicate(true)}
	var share: float = COVER["wypadek" if claim.kind == "wypadek" else "reklamacja"]
	var insurer := Mathx.round_js(maxf(0.0, float(claim.amount) - DEDUCT) * share)
	var o := oc.duplicate(true)
	o["history"] = oc.history + 1
	return {"insurer": insurer, "you": claim.amount - insurer, "oc": o}


static func decay(oc: Dictionary) -> Dictionary:
	var o := oc.duplicate(true)
	o["history"] = maxf(0.0, float(Mathx.round_js((float(oc.history) - 0.25) * 100.0)) / 100.0)
	return o
