

# ---- ręcznie napisane (nie z transpilera): zachowanie typów JS, których GDScript nie ma ----
static func px(g, c, x, y):
	if (typeof(x) == TYPE_FLOAT and x != floor(x)) or (typeof(y) == TYPE_FLOAT and y != floor(y)):
		return null   # JS zapisałby ułamkowy indeks jako właściwość tablicy: nic nie rysuje
	var xi := int(x)
	var yi := int(y)
	if yi >= 0 and yi < H and xi >= 0 and xi < W:
		g[yi][xi] = c
	return null


static func has(T, a = null, b = null, c = null, d = null, e = null, f = null, g = null, h = null, i = null, j = null, k = null, l = null, m = null, n = null, o = null):
	for x in [a, b, c, d, e, f, g, h, i, j, k, l, m, n, o]:
		if x != null and T.has(x):
			return true
	return false


## Noc: pasma jasności wokół lampy i chłodny odcień; wynik jak Uint8ClampedArray z JS (zaokrąglenie do parzystej).
static func _clamp_byte(v: float) -> int:
	var r := roundf(v)
	if absf(v - floorf(v) - 0.5) < 1e-12 and int(floorf(v)) % 2 == 0:
		r = floorf(v)   # remis: do parzystej
	return clampi(int(r), 0, 255)


static func nightRGBA(grid, light = null):
	var im: Dictionary = Pix.rgba(grid, 1)
	var L: Array = light if light != null else [64, 36, 20, 44]
	var d: PackedByteArray = im.data
	for y in H:
		for x in W:
			var ch: String = grid[y][x]
			if ch == "y" or ch == "e":
				continue
			var dist := sqrt(pow(float(x - L[0]), 2.0) + pow(float(y - L[1]) * 1.15, 2.0))
			var band := 0 if dist < L[2] else (1 if dist < L[3] else 2)
			if band == 0 and dist > L[2] - 3 and ((x + y) & 1) != 0:
				band = 1
			elif band == 1 and dist > L[3] - 4 and ((x + y) & 1) != 0:
				band = 2
			var m: float = [1.0, 0.68, 0.42][band]
			var i: int = int((y * W + x) * 4)
			d[i] = _clamp_byte(minf(255.0, float(d[i]) * m * 0.88))
			d[i + 1] = _clamp_byte(minf(255.0, float(d[i + 1]) * m * 0.95))
			d[i + 2] = _clamp_byte(minf(255.0, float(d[i + 2]) * m * 1.12 + (8.0 if band != 0 else 0.0)))
	im["data"] = d
	return im


static func _to_set(tokens):
	if tokens == null:
		return {}
	if tokens is Dictionary:
		return tokens
	return JS.new_set(tokens)


static func job(id, tokens = null, frame = null, opts = null):
	return JOB_SCENES[id].call(_to_set(tokens), 0 if frame == null else frame, {} if opts == null else opts)


## Pomocnicze funkcje testów parytetu (tools/golden.js, moduł "scenes"): wyniki jako wiersze tekstu albo skrót MD5 bajtów RGBA.
static func _norm(v):
	if v is float and v == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_norm(x))
		return out
	if v is Dictionary:
		var d := {}
		for k in v.keys():
			d[k] = _norm(v[k])
		return d
	return v


static func _rows(grid) -> Array:
	var out: Array = []
	for r in grid:
		out.append("".join(r))
	return out


static func _md5(im) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(im.data)
	return ctx.finish().hex_encode()


static func golden_job(id, tokens, frame, opts = null):
	return _rows(job(id, _norm(tokens), _norm(frame), _norm(opts)))


static func golden_night(id, tokens, frame, light = null):
	return _md5(nightRGBA(job(id, _norm(tokens), _norm(frame)), _norm(light)))


static func golden_people(id, tokens, frame, o):
	return _rows(people(job(id, _norm(tokens), _norm(frame)), _norm(o)))


static func golden_hq(o, f):
	return _rows(hq(_norm(o), _norm(f)))


static func golden_hq_night(o, f):
	return _md5(nightRGBA(hq(_norm(o), _norm(f))))


static func golden_action(id, tokens, frame, kind, t, at):
	return _rows(action(job(id, _norm(tokens), _norm(frame)), kind, t, _norm(at)))


static var _booted: bool = _run_setup()


static func _run_setup() -> bool:
	setup()
	return true
