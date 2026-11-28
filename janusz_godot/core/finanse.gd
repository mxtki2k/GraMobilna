extends RefCounted
## Port finanse.js: pożyczki, podatki, kontrola skarbowa, księgowa.

const Mathx = preload("res://core/mathx.gd")
const LENDERS := {
	"bank": {"id": "bank", "name": "Bank „Spokojna Przystań”", "rate": 0.03, "max": 5000, "minRating": 2.5, "miss": 3},
	"kuzyn": {"id": "kuzyn", "name": "Kuzyn Heniek", "rate": 0.05, "max": 1500, "minRating": 0, "miss": 3},
	"gienek": {"id": "gienek", "name": "Pan Gienek (prywatnie)", "rate": 0.18, "max": 3000, "minRating": 0, "miss": 2},
}
const MIN_PAY := 0.15
const TAX_RATE := 0.10
const ACCOUNTANT_COST := 600
const ACCOUNTANT_UPKEEP := 40


static func fresh() -> Dictionary:
	return {"loans": [], "tax": {"risk": 0, "unreported": 0, "due": 0, "accountant": false}, "nextId": 1}


static func debt(f: Dictionary) -> float:
	var s := 0.0
	for l in f.loans:
		s += float(l.principal)
	return s


static func take_loan(fin: Dictionary, lender_id: String, amount: float, rating: float) -> Dictionary:
	if not LENDERS.has(lender_id):
		return {"ok": false, "reason": "Nie ma takiego pożyczkodawcy."}
	var L: Dictionary = LENDERS[lender_id]
	if rating < float(L.minRating):
		return {"ok": false, "reason": str(L.name) + " wymaga oceny firmy co najmniej " + Mathx.num_str(float(L.minRating)) + " ★."}
	var existing := 0.0
	for l in fin.loans:
		if l.lender == lender_id:
			existing += float(l.principal)
	if amount <= 0.0 or existing + amount > float(L.max):
		return {"ok": false, "reason": "Limit u " + str(L.name) + ": " + str(L.max) + " zł (masz już " + str(Mathx.round_js(existing)) + " zł)."}
	var f := fin.duplicate(true)
	f.loans.append({"id": f.nextId, "lender": lender_id, "principal": amount, "rate": L.rate, "missed": 0})
	f.nextId += 1
	return {"ok": true, "fin": f, "cash": amount}


static func add_debt(fin: Dictionary, lender_id: String, amount: float) -> Dictionary:
	var f := fin.duplicate(true)
	f.loans.append({"id": f.nextId, "lender": lender_id, "principal": amount, "rate": LENDERS[lender_id].rate, "missed": 0})
	f.nextId += 1
	return f


static func min_pay(loan: Dictionary) -> int:
	return ceili(float(loan.principal) * MIN_PAY)


## Dzień wypłaty: odsetki, potem raty od najdroższych. Zwraca {fin, paid, missed}.
static func settle(fin: Dictionary, money: float) -> Dictionary:
	var f := fin.duplicate(true)
	var left := money
	var paid := 0.0
	var missed: Array = []
	for l in f.loans:
		l.principal = minf(float(Mathx.round_js(float(l.principal) * (1.0 + float(l.rate)))), float(LENDERS[l.lender].max) * 2.0)
	var order: Array = f.loans.duplicate()  # te same słowniki, kolejność do sortowania
	for i in range(1, order.size()):  # stabilne sortowanie malejąco po oprocentowaniu
		var x = order[i]
		var j := i - 1
		while j >= 0 and float(order[j].rate) < float(x.rate):
			order[j + 1] = order[j]
			j -= 1
		order[j + 1] = x
	for l in order:
		var m := minf(float(min_pay(l)), float(l.principal))
		if left >= m:
			left -= m
			paid += m
			l.principal = float(l.principal) - m
			l.missed = 0
		else:
			l.missed += 1
			missed.append(l.id)
	var kept: Array = []
	for l in f.loans:
		if float(l.principal) > 0.0:
			kept.append(l)
	f.loans = kept
	return {"fin": f, "paid": paid, "missed": missed}


static func repay(fin: Dictionary, loan_id: int, amount: float, money: float) -> Dictionary:
	var f := fin.duplicate(true)
	var loan = null
	for x in f.loans:
		if int(x.id) == loan_id:
			loan = x
			break
	if loan == null:
		return {"ok": false, "reason": "Nie ma takiej pożyczki."}
	var a := minf(minf(amount, money), float(loan.principal))
	if a <= 0.0:
		return {"ok": false, "reason": "Brak środków."}
	loan.principal = float(loan.principal) - a
	if float(loan.principal) <= 0.0:
		var kept: Array = []
		for x in f.loans:
			if int(x.id) != loan_id:
				kept.append(x)
		f.loans = kept
	else:
		loan.missed = 0
	return {"ok": true, "fin": f, "paid": a}


static func collection(loan: Dictionary):
	var L: Dictionary = LENDERS[loan.lender]
	if int(loan.missed) < int(L.miss):
		return null
	if loan.lender == "gienek":
		return {"kind": "windykacja", "moneyPct": 0.15, "text": "🧔 „Chłopaki do rozmowy” odwiedzili cię w imieniu Pana Gienka. Stracisz 15% kasy, szyld jest pomazany."}
	if loan.lender == "bank":
		return {"kind": "komornik", "moneyPct": 0.3, "text": "📄 Komornik zajął część konta: 30% kasy."}
	return {"kind": "obraza", "moneyPct": 0, "text": "😤 Kuzyn Heniek się obraził. Na święta nie dostaniesz zaproszenia."}


static func add_income(fin: Dictionary, payout: float, invoiced: bool) -> Dictionary:
	var f := fin.duplicate(true)
	if invoiced:
		f.tax.due = float(f.tax.due) + payout * TAX_RATE
	else:
		f.tax.unreported = float(f.tax.unreported) + payout
		f.tax.risk = clampf(float(f.tax.risk) + minf(12.0, payout / 40.0), 0.0, 100.0)
	return f


static func pay_tax(fin: Dictionary, money: float) -> Dictionary:
	var f := fin.duplicate(true)
	var pay := mini(Mathx.round_js(float(f.tax.due)), int(floor(money)))
	f.tax.due = maxf(0.0, float(f.tax.due) - pay)
	return {"fin": f, "paid": pay}


static func audit_chance(fin: Dictionary, mods: Dictionary = {}) -> float:
	return clampf(float(fin.tax.risk) / 200.0, 0.0, 0.6) * (0.6 if fin.tax.accountant else 1.0) * (0.5 if mods.get("cover", false) else 1.0)


static func roll_audit(fin: Dictionary, mods: Dictionary, rng) -> Dictionary:
	if not (mods.get("force", false) or rng.next() < audit_chance(fin, mods)):
		return {"fin": fin, "audit": null}
	var f := fin.duplicate(true)
	var raw := float(f.tax.unreported) * 0.6 * (0.7 if f.tax.accountant else 1.0) * (0.5 if mods.get("cover", false) else 1.0) + (400.0 if float(f.tax.risk) > 50.0 else 150.0)
	var penalty := Mathx.round_js(raw)
	f.tax.unreported = 0
	f.tax.risk = minf(float(f.tax.risk), 15.0)
	return {"fin": f, "audit": {"penalty": penalty, "text": "🧾 Kontrola skarbowa: kara " + str(penalty) + " zł za nieudokumentowane przychody."}}


static func decay_risk(fin: Dictionary) -> Dictionary:
	var f := fin.duplicate(true)
	f.tax.risk = float(Mathx.round_js(float(f.tax.risk) * 0.9 * 10.0)) / 10.0
	return f


static func hire_accountant(fin: Dictionary, money: float) -> Dictionary:
	if fin.tax.accountant:
		return {"ok": false, "reason": "Księgowa już u ciebie pracuje."}
	if money < ACCOUNTANT_COST:
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(ACCOUNTANT_COST - money) + " zł."}
	var f := fin.duplicate(true)
	f.tax.accountant = true
	return {"ok": true, "fin": f, "cost": ACCOUNTANT_COST}


static func upkeep(fin: Dictionary) -> int:
	return ACCOUNTANT_UPKEEP if fin.tax.accountant else 0
