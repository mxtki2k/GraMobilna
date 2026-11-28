extends RefCounted
## Biblioteka wykonawcza dla kodu przetranspilowanego z JS (tools/js2gd.js): prawdziwość wartości, dzielenie
## zmiennoprzecinkowe, bezpieczny dostęp do elementów i właściwości oraz metody tablic i napisów z JavaScriptu.

const Mathx = preload("res://core/mathx.gd")
static var _gen: Dictionary = {}


static func t(v) -> bool:
	if v == null:
		return false
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT:
			return v != 0
		TYPE_FLOAT:
			return v != 0.0 and not is_nan(v)
		TYPE_STRING:
			return v != ""
	return true


## Porównania z undefined w JS są fałszywe: null zamieniamy na NaN.
static func num(x):
	return NAN if x == null else x


static func div(a, b) -> float:
	return float(a) / float(b)


static func mod(a, b):
	if typeof(a) == TYPE_INT and typeof(b) == TYPE_INT:
		return a % b
	return fmod(float(a), float(b))


static func floor(x) -> int:
	return int(floorf(float(x)))


static func ceil(x) -> int:
	return int(ceilf(float(x)))


static func trunc(x) -> int:
	return int(x)


static func round(x) -> int:
	return Mathx.round_js(float(x))


static func hypot(a, b) -> float:
	return sqrt(float(a) * float(a) + float(b) * float(b))


static func at(a, i):
	if a == null:
		return null
	if a is Array:
		if typeof(i) == TYPE_FLOAT and i != floorf(i):
			return null
		var k := int(i)
		return a[k] if k >= 0 and k < a.size() else null
	if a is Dictionary:
		return a.get(i)
	if a is String:
		var k2 := int(i)
		return a[k2] if k2 >= 0 and k2 < a.length() else null
	if a is PackedByteArray:
		var k3 := int(i)
		return a[k3] if k3 >= 0 and k3 < a.size() else null
	return null


static func prop(o, k):
	if o is Dictionary:
		return o.get(k)
	return null


static func len(x) -> int:
	if x == null:
		return 0
	if x is String:
		return x.length()
	if x is Dictionary:
		return x.size()
	return x.size()


static func new_set(src = null) -> Dictionary:
	var d := {}
	if src != null:
		for x in src:
			d[x] = true
	return d


static func _argc(f: Callable) -> int:
	return f.get_argument_count()


static func _call(f: Callable, item, idx):
	var n := _argc(f)
	if n >= 2:
		return f.call(item, idx)
	return f.call(item) if n == 1 else f.call()


static func m_forEach(a, f: Callable) -> void:
	var i := 0
	for x in a:
		_call(f, x, i)
		i += 1


static func m_map(a, f: Callable) -> Array:
	var out: Array = []
	var i := 0
	for x in a:
		out.append(_call(f, x, i))
		i += 1
	return out


static func m_filter(a, f: Callable) -> Array:
	var out: Array = []
	var i := 0
	for x in a:
		if t(_call(f, x, i)):
			out.append(x)
		i += 1
	return out


static func m_some(a, f: Callable) -> bool:
	var i := 0
	for x in a:
		if t(_call(f, x, i)):
			return true
		i += 1
	return false


static func m_every(a, f: Callable) -> bool:
	var i := 0
	for x in a:
		if not t(_call(f, x, i)):
			return false
		i += 1
	return true


static func m_reduce(a, f: Callable, init = null):
	var acc = init
	var start := 0
	if init == null:
		acc = a[0]
		start = 1
	for k in range(start, a.size()):
		acc = f.call(acc, a[k], k)
	return acc


static func m_split(s: String, sep: String) -> Array:
	var out: Array = []
	if sep == "":
		for i in s.length():
			out.append(s[i])
		return out
	for p in s.split(sep):
		out.append(p)
	return out


static func m_slice(a, i = 0, j = null):
	var n: int = a.size() if not (a is String) else a.length()
	var s := int(i)
	var e := n if j == null else int(j)
	if s < 0:
		s = maxi(0, n + s)
	if e < 0:
		e = maxi(0, n + e)
	s = mini(s, n)
	e = mini(e, n)
	if a is String:
		return a.substr(s, maxi(0, e - s))
	return a.slice(s, e)


static func m_join(a, sep = ",") -> String:
	var parts: PackedStringArray = []
	for x in a:
		parts.append(str(x))
	return str(sep).join(parts)


static func m_replace(s: String, a: String, b: String) -> String:
	var k := s.find(a)
	return s if k < 0 else s.substr(0, k) + b + s.substr(k + a.length())


static func m_replace_all(s: String, a: String, b: String) -> String:
	return s.replace(a, b)


static func m_indexOf(a, x) -> int:
	if a is String:
		return a.find(x)
	return a.find(x)


static func m_includes(a, x) -> bool:
	if a is String:
		return a.contains(x)
	return a.has(x)


static func m_concat(a, b) -> Array:
	var out: Array = a.duplicate()
	out.append_array(b)
	return out


static func m_charCodeAt(s: String, i) -> int:
	return s.unicode_at(int(i))


static func m_has(t_, x) -> bool:
	return t_.has(x)


static func m_add(t_, x):
	t_[x] = true
	return t_


static func m_fill(a, v):
	a.fill(v)
	return a


static func m_push(a, x) -> int:
	a.append(x)
	return a.size()


static func m_toUpperCase(s: String) -> String:
	return s.to_upper()


static func m_toLowerCase(s: String) -> String:
	return s.to_lower()


static func m_startsWith(s: String, p: String) -> bool:
	return s.begins_with(p)


static func m_trim(s: String) -> String:
	return s.strip_edges()


static func obj_keys(o) -> Array:
	return o.keys() if o is Dictionary else []


static func obj_values(o) -> Array:
	return o.values() if o is Dictionary else []


static func obj_entries(o) -> Array:
	var out: Array = []
	if o is Dictionary:
		for k in o.keys():
			out.append([k, o[k]])
	return out


static func obj_assign(target, a = null, b = null, c = null):
	for src in [a, b, c]:
		if src is Dictionary:
			for k in src.keys():
				target[k] = src[k]
	return target


static func arr_from(src, f = null) -> Array:
	var out: Array = []
	if src is Dictionary and src.has("length"):
		for i in int(src.length):
			out.append(_call(f, null, i) if f != null else null)
		return out
	var i2 := 0
	for x in src:
		out.append(_call(f, x, i2) if f != null else x)
		i2 += 1
	return out


static func arr_concat_all(parts: Array) -> Array:
	var out: Array = []
	for p in parts:
		out.append_array(p)
	return out


## Dane generatora robót do scen ogólnych: JOBS (kroki z opcjami) i META (tło, obiekt, animacje).
static func load_gen() -> Dictionary:
	if _gen.is_empty():
		_gen = {"JOBS": JSON.parse_string(FileAccess.get_file_as_string("res://data/roboty.json")), "META": JSON.parse_string(FileAccess.get_file_as_string("res://data/roboty_meta.json"))}
	return _gen
