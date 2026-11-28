extends RefCounted
## WYGENEROWANE przez tools/js2gd.js z prototypes/janusz/scenes.js. Nie edytuj ręcznie: popraw JS albo transpiler.
const JS = preload("res://render/jsrt.gd")
const Pix = preload("res://render/pix.gd")
static func self_script():
	return load("res://render/scenes.gd")

static var GEN = JS.load_gen()
static var W = 128
static var H = 80
static func G():
	return Pix.grid(W, H)

static func rc(g = null, c = null, x = null, y = null, w = null, h = null):
	return Pix.rect(g, c, x, y, w, h)

static func dith(g = null, c = null, x = null, y = null, w = null, h = null, ph = null):
	var j = y
	while (j < (y + h)):
		var i = x
		while (i < (x + w)):
			if ((int(((i + j) + (ph if JS.t(ph) else 0))) & int(1)) == 0):
				px(g, c, i, j)
			i += 1
		j += 1

static func line(g = null, c = null, x0 = null, y0 = null, x1 = null, y1 = null, th = null):
	th = (th if JS.t(th) else 1)
	var dx = abs((x1 - x0))
	var dy = (-abs((y1 - y0)))
	var sx = (1 if (x0 < x1) else (-1))
	var sy = (1 if (y0 < y1) else (-1))
	var err = (dx + dy)
	while true:
		var k = 0
		while (k < th):
			px(g, c, x0, (y0 + k))
			k += 1
		if ((x0 == x1) and (y0 == y1)):
			break
		var e2 = (2 * err)
		if (e2 >= dy):
			err += dy
			x0 += sx
		if (e2 <= dx):
			err += dx
			y0 += sy

static func disc(g = null, c = null, cx = null, cy = null, r = null):
	var y = (-r)
	while (y <= r):
		var x = (-r)
		while (x <= r):
			if (((x * x) + (y * y)) <= ((r * r) + (r * 0.6))):
				px(g, c, (cx + x), (cy + y))
			x += 1
		y += 1

static func spr(g = null, x = null, y = null, rows = null):
	var _ix1 = 0
	for r in rows:
		var j = _ix1
		var _ix2 = 0
		for c in JS.m_split(r, ""):
			var i = _ix2
			if ((c != ".") and (c != " ")):
				px(g, c, (x + i), (y + j))
			_ix2 += 1
		_ix1 += 1

static var CHECK = [".....Nn", "....Nn.", "N..Nn..", "nNNn...", ".nn...."]
static var CHECK_Y = [".....Ye", "....Ye.", "Y..Ye..", "eYYe...", ".ee...."]
static var QMARK = [".rrr.", "r...r", "....r", "..rr.", "..r..", ".....", "..r.."]
static var BANG = ["..k..", ".kyk.", ".kyk.", "kkykk", "kkkkk", "kkykk"]
static var HQ_NIGHT = false
static func nightGlass(g = null, x = null, y = null, w = null, h = null, f = null):
	rc(g, "B", x, y, w, h)
	dith(g, "d", x, ((y + h) - 6), w, 6)
	for _it3 in [[1, 2], [5, 6], [9, 3], [12, 9], [3, 12], [8, 14], [11, 1]]:
		var sx = JS.at(_it3, 0)
		var sy = JS.at(_it3, 1)
		if (((sx < w) and (sy < h)) and (JS.mod(((sx + sy) + f), 3) != 0)):
			px(g, "w", (x + sx), (y + sy))
	disc(g, "e", ((x + w) - 4), (y + 4), 2)
	px(g, "B", ((x + w) - 3), (y + 3))

static func inset(g = null, x = null, y = null, w = null, h = null):
	rc(g, "k", (x - 1), (y - 1), (w + 2), (h + 2))
	rc(g, "&", x, y, w, h)
	rc(g, "d", (x + 1), (y + 1), (w - 2), (h - 2))

static func tiledWall(g = null, h = null):
	rc(g, "4", 0, 0, W, h)
	var row = 0
	while ((row * 10) < h):
		var y = (row * 10)
		var x = ((-8) if JS.t(JS.mod(row, 2)) else 0)
		while (x < W):
			rc(g, "6", (x + 15), y, 1, 10)
			px(g, "#", (x + 1), (y + 1))
			px(g, "#", (x + 2), (y + 1))
			px(g, "#", (x + 1), (y + 2))
			dith(g, "5", (x + 8), (y + 5), 6, 3, row)
			x += 16
		rc(g, "6", 0, (y + 9), W, 1)
		row += 1
	dith(g, "5", 0, 0, W, 3)
	dith(g, "5", 0, 3, W, 1, 1)

static func wallpaper(g = null, y1 = null, pal = null):
	pal = (pal if JS.t(pal) else ["1", "2", "3"])
	rc(g, JS.at(pal, 0), 0, 0, W, y1)
	var x = 3
	while (x < W):
		rc(g, JS.at(pal, 1), x, 0, 1, y1)
		dith(g, JS.at(pal, 1), (x + 1), 0, 1, y1, x)
		x += 8
	dith(g, JS.at(pal, 2), 0, 0, W, 2)
	dith(g, JS.at(pal, 2), 0, (y1 - 2), W, 2, 1)

static func skirting(g = null, y = null, wall = null):
	rc(g, (wall if JS.t(wall) else "3"), 0, y, W, 4)
	rc(g, "+", 0, y, W, 1)
	rc(g, "2", 0, (y + 3), W, 1)

static func woodFloor(g = null, y0 = null):
	rc(g, "7", 0, y0, W, (H - y0))
	var r = 0
	var y = y0
	while (y < H):
		rc(g, "8", 0, y, W, 1)
		dith(g, "9", 0, (y + 1), W, 1, r)
		var x = (JS.mod(r, 2) * 14)
		while (x < W):
			rc(g, "8", x, y, 1, 6)
			x += 28
		dith(g, "8", 3, (y + 4), (W - 6), 1, (r + 1))
		y += 6
		r += 1

static func door(g = null, x = null, y = null, w = null, h = null, c = null):
	rc(g, c, x, y, w, h)
	rc(g, "8", x, y, w, 1)
	rc(g, "8", x, y, 1, h)

static func kran(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	tiledWall(g, 58)
	rc(g, "6", 0, 58, W, 22)
	var y = 60
	while (y < H):
		var x = 0
		while (x < W):
			if (JS.mod(((int(x) >> int(3)) + (int((y - 60)) >> int(3))), 2) == 0):
				rc(g, "5", x, y, 8, 8)
			x += 8
		y += 8
	rc(g, "&", 0, 58, W, 2)
	rc(g, "%", 0, 58, W, 1)
	rc(g, "&", 5, 7, 20, 27)
	rc(g, "+", 6, 8, 18, 24)
	rc(g, "^", 8, 10, 14, 20)
	dith(g, "~", 8, 10, 14, 8)
	rc(g, "+", 14, 10, 2, 20)
	rc(g, "+", 8, 19, 14, 2)
	rc(g, "=", 6, 32, 18, 2)
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 8, 10, 14, 20, f)
		rc(g, "+", 14, 10, 2, 20)
		rc(g, "+", 8, 19, 14, 2)
	rc(g, "&", 99, 5, 22, 28)
	rc(g, "#", 100, 6, 20, 26)
	rc(g, "%", 102, 8, 16, 22)
	dith(g, "#", 103, 9, 5, 18, 1)
	rc(g, "&", 100, 6, 20, 1)
	rc(g, "&", 100, 31, 20, 1)
	rc(g, "-", 24, 78, 82, 2)
	dith(g, "&", 22, 78, 86, 2)
	rc(g, "8", 28, 53, 74, 25)
	rc(g, "9", 29, 54, 72, 23)
	for x_2 in [31, 66]:
		rc(g, "8", x_2, 56, 33, 20)
		rc(g, "9", (x_2 + 1), 57, 31, 18)
		dith(g, "7", (x_2 + 1), 71, 31, 4)
		dith(g, "7", (x_2 + 28), 57, 4, 18, 1)
		rc(g, "y", (x_2 + (27 if (x_2 < 50) else 3)), 63, 2, 3)
	rc(g, "%", 24, 48, 82, 6)
	rc(g, "#", 24, 48, 82, 1)
	rc(g, "&", 24, 53, 82, 1)
	dith(g, "&", 24, 52, 82, 1)
	rc(g, "6", 45, 39, 40, 1)
	rc(g, "6", 43, 41, 44, 8)
	rc(g, "+", 46, 40, 38, 8)
	rc(g, "+", 44, 43, 42, 5)
	rc(g, "#", 44, 42, 42, 1)
	rc(g, "5", 46, 47, 38, 1)
	dith(g, "=", 46, 44, 38, 3, 1)
	rc(g, "&", 44, 48, 42, 1)
	var dripping = ((not JS.t(has(T, "seal-new", "seal-old", "tape", "glue", "woda-off"))) if JS.t(JS.m_has(T, "broken")) else JS.m_has(T, "broken"))
	if (JS.t(dripping) or JS.t(JS.m_has(T, "flood"))):
		rc(g, "a", 50, 44, 30, 3)
		dith(g, "#", (52 + (JS.mod(f, 2) * 3)), 44, 10, 1)
		dith(g, "A", 66, 46, 12, 1)
	rc(g, "%", 62, 22, 6, 22)
	rc(g, "#", 63, 22, 1, 22)
	rc(g, "&", 67, 22, 1, 22)
	rc(g, "%", 62, 19, 27, 6)
	rc(g, "#", 62, 19, 27, 1)
	rc(g, "&", 62, 24, 27, 1)
	rc(g, "#", 62, 20, 3, 4)
	rc(g, "%", 84, 25, 5, 9)
	rc(g, "#", 85, 25, 1, 9)
	rc(g, "&", 88, 25, 1, 9)
	rc(g, "&", 84, 33, 5, 1)
	rc(g, "&", 59, 41, 12, 3)
	rc(g, "%", 59, 41, 12, 1)
	rc(g, "r", 53, 36, 6, 5)
	rc(g, "R", 53, 40, 6, 1)
	rc(g, "#", 54, 36, 2, 1)
	rc(g, "%", 58, 38, 2, 2)
	rc(g, "b", 71, 36, 6, 5)
	rc(g, "B", 71, 40, 6, 1)
	rc(g, "c", 72, 36, 2, 1)
	rc(g, "%", 70, 38, 2, 2)
	if JS.t(JS.m_has(T, "fit-ok")):
		rc(g, "#", 58, 40, 14, 2)
		rc(g, "%", 58, 42, 14, 1)
		if (JS.mod(f, 4) < 2):
			px(g, "w", 59, 39)
			px(g, "w", 70, 40)
		rc(g, "n", 73, 41, 1, 1)
	if JS.t(JS.m_has(T, "fit-force")):
		rc(g, "&", 57, 41, 16, 3)
		rc(g, "k", 61, 41, 1, 3)
		rc(g, "k", 66, 42, 1, 2)
		line(g, "k", 58, 40, 60, 38)
		rc(g, "G", 96, 44, 8, 3)
		rc(g, "g", 92, 43, 5, 5)
		rc(g, "d", 94, 45, 2, 1)
	if JS.t(JS.m_has(T, "seal-new")):
		rc(g, "o", 61, 28, 8, 3)
		rc(g, "O", 61, 30, 8, 1)
		rc(g, "y", 62, 28, 3, 1)
	if JS.t(JS.m_has(T, "seal-old")):
		rc(g, "G", 61, 28, 8, 3)
		rc(g, "d", 61, 30, 8, 1)
		dith(g, "g", 62, 28, 5, 1)
	if JS.t(JS.m_has(T, "tape")):
		rc(g, "+", 60, 25, 10, 9)
		var i = 0
		while (i < 10):
			px(g, "=", (60 + i), (25 + JS.mod((i * 2), 9)))
			px(g, "=", (60 + i), (26 + JS.mod((i * 2), 9)))
			i += 1
		rc(g, "=", 60, 33, 10, 1)
	if JS.t(JS.m_has(T, "glue")):
		rc(g, "R", 85, 38, 16, 10)
		rc(g, "r", 86, 39, 14, 8)
		for _it4 in [[86, 42, 14], [86, 46, 14]]:
			var x_3 = JS.at(_it4, 0)
			var y_2 = JS.at(_it4, 1)
			var w = JS.at(_it4, 2)
			rc(g, "R", x_3, y_2, w, 1)
		rc(g, "R", 92, 39, 1, 3)
		rc(g, "R", 97, 43, 1, 3)
		rc(g, "e", 56, 40, 20, 4)
		rc(g, "Y", 56, 43, 20, 1)
		dith(g, "Y", 58, 41, 14, 2)
		rc(g, "e", 78, 31, 8, 4)
		rc(g, "Y", 78, 34, 8, 1)
	var slow = ((not JS.t(JS.m_has(T, "woda-off"))) if JS.t(JS.m_has(T, "woda-sink")) else JS.m_has(T, "woda-sink"))
	if (JS.t(dripping) and (not (JS.t(slow) and (JS.mod(f, 4) >= 2)))):
		var y_3 = JS.at([35, 38, 41, 44], JS.mod(f, 4))
		rc(g, "a", 85, y_3, 2, 3)
		px(g, "A", 85, (y_3 + 2))
		px(g, "#", 86, y_3)
		if (JS.mod(f, 4) == 3):
			px(g, "a", 83, 45)
			px(g, "a", 88, 45)
			px(g, "#", 85, 44)
		rc(g, "a", 84, 30, 1, 3)
		px(g, "#", 84, 30)
	if JS.t(JS.m_has(T, "flood")):
		rc(g, "a", 0, 62, W, 17)
		var y_4 = 63
		while (y_4 < 79):
			dith(g, "A", JS.mod((y_4 * 7), 6), y_4, W, 1, y_4)
			y_4 += 3
		var x_4 = JS.mod((f * 4), 12)
		while (x_4 < W):
			rc(g, "#", x_4, 66, 4, 1)
			rc(g, "#", (x_4 + 6), 72, 3, 1)
			x_4 += 12
		rc(g, "a", 28, 54, 2, 24)
		rc(g, "a", 100, 54, 2, 24)
		px(g, "#", 28, (56 + (JS.mod(f, 3) * 6)))
	if JS.t(JS.m_has(T, "woda-off")):
		disc(g, "N", 11, 44, 5)
		disc(g, "n", 11, 44, 4)
		spr(g, 8, 42, CHECK)
	if JS.t(JS.m_has(T, "woda-sink")):
		disc(g, "Y", 11, 44, 5)
		disc(g, "e", 11, 44, 4)
		spr(g, 8, 42, CHECK_Y)
		rc(g, "a", 34, 66, 3, 2)
	if JS.t(JS.m_has(T, "tested")):
		rc(g, "#", 104, 38, 8, 10)
		rc(g, "a", 105, 41, 6, 6)
		disc(g, "N", 108, 33, 4)
		disc(g, "n", 108, 33, 3)
		spr(g, 105, 31, CHECK)
	if JS.t(JS.m_has(T, "tested-quick")):
		disc(g, "Y", 108, 33, 4)
		disc(g, "e", 108, 33, 3)
		spr(g, 105, 31, CHECK_Y)
	if JS.t(JS.m_has(T, "untested")):
		disc(g, "R", 108, 33, 4)
		disc(g, "r", 108, 33, 3)
		spr(g, 106, 30, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "w"))))
	return g

static var HOLE = [[56, 74], [52, 78], [50, 80], [49, 82], [49, 83], [48, 83], [49, 82], [50, 82], [50, 81], [51, 81], [50, 80], [50, 80], [49, 79], [50, 80], [50, 80], [51, 79], [51, 78], [52, 77], [53, 75], [55, 72]]
static func holeSpans(y0 = null):
	return JS.m_map(HOLE, (func(r = null, i = null): return {"y": (y0 + (i * 2)), "x0": JS.at(r, 0), "x1": JS.at(r, 1)}))

static func holePoly(g = null, c = null, grow = null):
	grow = (grow if JS.t(grow) else 0)
	for r in holeSpans(20):
		rc(g, c, (JS.prop(r, "x0") - grow), (JS.prop(r, "y") - grow), (((JS.prop(r, "x1") - JS.prop(r, "x0")) + 1) + (2 * grow)), (2 + grow))

static func sciana(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	var sage = JS.m_has(T, "paint-full")
	wallpaper(g, 62, (["?", "$", "!"] if JS.t(sage) else null))
	skirting(g, 62, ("!" if JS.t(sage) else "3"))
	woodFloor(g, 66)
	rc(g, "&", 5, 9, 28, 38)
	rc(g, "+", 6, 10, 26, 36)
	rc(g, "^", 8, 12, 22, 32)
	dith(g, "~", 8, 12, 22, 12)
	rc(g, "+", 18, 12, 2, 32)
	rc(g, "+", 8, 27, 22, 2)
	rc(g, "c", 9, 13, 5, 1)
	rc(g, "#", 22, 30, 5, 1)
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 8, 12, 22, 32, f)
		rc(g, "+", 18, 12, 2, 32)
		rc(g, "+", 8, 27, 22, 2)
	rc(g, "#", 4, 46, 30, 3)
	rc(g, "%", 4, 48, 30, 1)
	rc(g, "o", 3, 8, 6, 38)
	dith(g, "O", 3, 8, 6, 38)
	rc(g, "o", 29, 8, 6, 38)
	dith(g, "O", 29, 8, 6, 38, 1)
	rc(g, "O", 3, 8, 32, 2)
	rc(g, "T", 104, 54, 14, 12)
	rc(g, "t", 105, 54, 12, 2)
	dith(g, "T", 106, 57, 10, 8, 1)
	for _it6 in [[106, 34, 4, 18], [111, 28, 4, 24], [101, 40, 5, 12], [114, 40, 5, 12]]:
		var x = JS.at(_it6, 0)
		var y = JS.at(_it6, 1)
		var w = JS.at(_it6, 2)
		var h = JS.at(_it6, 3)
		rc(g, "N", x, y, w, h)
		dith(g, "n", x, y, w, h)
		rc(g, "n", (x + 1), y, 1, (h - 2))
	var patched = has(T, "plaster-good", "plaster-thick", "foam")
	if (JS.t(JS.m_has(T, "broken")) and (not JS.t(patched))):
		for _it7 in [[54, 64], [60, 66], [66, 65], [72, 67], [78, 64], [58, 69], [70, 70]]:
			var x_2 = JS.at(_it7, 0)
			var y_2 = JS.at(_it7, 1)
			rc(g, "=", x_2, y_2, 3, 2)
			px(g, "+", x_2, y_2)
		dith(g, "2", 50, 62, 34, 6, 1)
	if (JS.t(JS.m_has(T, "broken")) and (not JS.t(patched))):
		if JS.t(JS.m_has(T, "prep-good")):
			holePoly(g, "b", 3)
			holePoly(g, "c", 2)
		holePoly(g, "3", 1)
		holePoly(g, "-", 0)
		var _ix8 = 0
		for r in holeSpans(20):
			var i = _ix8
			if ((i > 2) and (i < 17)):
				rc(g, "_", (JS.prop(r, "x0") + 3), JS.prop(r, "y"), ((JS.prop(r, "x1") - JS.prop(r, "x0")) - 5), 2)
			_ix8 += 1
		if JS.t(JS.m_has(T, "prep-good")):
			rc(g, "w", 52, 22, 3, 1)
			rc(g, "w", 76, 40, 3, 1)
		for _it9 in [[54, 52], [58, 52], [64, 54], [69, 52], [73, 54]]:
			var x_3 = JS.at(_it9, 0)
			var y_3 = JS.at(_it9, 1)
			rc(g, "r", x_3, y_3, 5, 2)
			px(g, "R", (x_3 + 4), (y_3 + 1))
		for _it10 in [[53, 24], [57, 22], [64, 28], [70, 24], [76, 30]]:
			var x_4 = JS.at(_it10, 0)
			var y_4 = JS.at(_it10, 1)
			rc(g, "+", x_4, y_4, 3, 1)
		for _it11 in [[56, 26], [74, 36], [51, 44]]:
			var x_5 = JS.at(_it11, 0)
			var y_5 = JS.at(_it11, 1)
			rc(g, "2", x_5, y_5, 2, 2)
	if ((JS.t(JS.m_has(T, "broken")) and (not JS.t(patched))) and JS.t(JS.m_has(T, "prep-dust"))):
		var i_2 = 0
		while (i_2 < 14):
			px(g, "=", (46 + JS.mod(((i_2 * 7) + (f * 3)), 40)), (18 + JS.mod((i_2 * 5), 40)))
			i_2 += 1
		dith(g, "2", 44, 16, 44, 44, f)
	if ((JS.t(JS.m_has(T, "broken")) and (not JS.t(patched))) and JS.t(JS.m_has(T, "prep-none"))):
		for _it12 in [[48, 26], [50, 40], [80, 24], [82, 44], [56, 56]]:
			var x_6 = JS.at(_it12, 0)
			var y_6 = JS.at(_it12, 1)
			rc(g, "=", x_6, y_6, 4, 3)
			px(g, "3", (x_6 + 3), (y_6 + 2))
		rc(g, "3", 46, 36, 3, 2)
	if (JS.t(JS.m_has(T, "broken")) and (not JS.t(patched))):
		var i_3 = 0
		while (i_3 < 5):
			px(g, "w", (40 + JS.mod(((i_3 * 9) + (f * 2)), 50)), (14 + JS.mod(((i_3 * 11) + (f * 2)), 40)))
			i_3 += 1
	var holeFill = (func(c = null): return holePoly(g, c, 0))
	if JS.t(JS.m_has(T, "plaster-good")):
		holePoly(g, "=", 1)
		holeFill.call("+")
		dith(g, "=", 56, 24, 22, 20, 0)
		rc(g, "#", 58, 24, 10, 1)
	if JS.t(JS.m_has(T, "plaster-thick")):
		holePoly(g, "=", 1)
		holeFill.call("+")
		line(g, "3", 58, 26, 66, 38)
		line(g, "3", 66, 38, 62, 48)
		line(g, "3", 72, 24, 76, 36)
		px(g, "3", 61, 31)
	if JS.t(JS.m_has(T, "foam")):
		holePoly(g, "Y", 2)
		holeFill.call("e")
		dith(g, "Y", 52, 24, 30, 26, 1)
		for _it13 in [[54, 30], [66, 28], [74, 40], [60, 46], [80, 34]]:
			var x_7 = JS.at(_it13, 0)
			var y_7 = JS.at(_it13, 1)
			rc(g, "w", x_7, y_7, 2, 2)
		rc(g, "e", 48, 52, 8, 3)
		rc(g, "Y", 48, 55, 8, 1)
	if (JS.t(JS.m_has(T, "sand-good")) and JS.t(patched)):
		dith(g, "#", 56, 24, 22, 22, 1)
		if (JS.mod(f, 4) < 2):
			px(g, "w", 60, 28)
			px(g, "w", 72, 38)
	if (JS.t(JS.m_has(T, "sand-light")) and JS.t(patched)):
		for _it14 in [[60, 30], [70, 42]]:
			var x_8 = JS.at(_it14, 0)
			var y_8 = JS.at(_it14, 1)
			rc(g, "=", x_8, y_8, 3, 2)
			px(g, "3", (x_8 + 2), (y_8 + 1))
	if (JS.t(JS.m_has(T, "sand-none")) and JS.t(patched)):
		for _it15 in [[52, 26], [70, 22], [78, 40], [58, 50], [66, 44]]:
			var x_9 = JS.at(_it15, 0)
			var y_9 = JS.at(_it15, 1)
			rc(g, "=", x_9, y_9, 3, 2)
			px(g, "3", (x_9 + 2), (y_9 + 1))
	if (JS.t(JS.m_has(T, "paint-patch")) and JS.t(patched)):
		holePoly(g, "3", 1)
		holeFill.call("2")
		dith(g, "=", 54, 24, 28, 24, 0)
	if JS.t(JS.m_has(T, "wardrobe")):
		rc(g, "-", 30, 62, 70, 2)
		dith(g, "3", 26, 62, 6, 4)
		dith(g, "3", 98, 20, 6, 44, 1)
		rc(g, "8", 34, 12, 62, 54)
		rc(g, "9", 36, 14, 58, 50)
		rc(g, "8", 33, 11, 64, 3)
		rc(g, "9", 33, 11, 64, 1)
		for x_10 in [38, 67]:
			rc(g, "8", x_10, 20, 25, 40)
			rc(g, "9", (x_10 + 1), 21, 23, 38)
			dith(g, "7", (x_10 + 1), 54, 23, 5)
			dith(g, "7", (x_10 + 19), 21, 5, 38, 1)
			rc(g, "#", (x_10 + 2), 22, 10, 1)
		rc(g, "y", 60, 38, 2, 5)
		rc(g, "y", 68, 38, 2, 5)
		rc(g, "Y", 61, 38, 1, 5)
		rc(g, "T", 36, 64, 6, 3)
		rc(g, "T", 88, 64, 6, 3)
	return g

static func gniazdko(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	rc(g, "4", 0, 0, W, 52)
	var row = 0
	while (row < 7):
		var col = 0
		while (col < 16):
			var x = (col * 8)
			var y = ((row * 8) + 2)
			rc(g, "5", (x + 7), y, 1, 8)
			rc(g, "5", x, (y + 7), 8, 1)
			px(g, "#", (x + 1), (y + 1))
			px(g, "#", (x + 2), (y + 1))
			col += 1
		row += 1
	for _it16 in [[0, 28], [100, 28]]:
		var x_2 = JS.at(_it16, 0)
		var w = JS.at(_it16, 1)
		rc(g, "8", x_2, 0, w, 26)
		rc(g, "9", (x_2 + 1), 0, (w - 2), 24)
		rc(g, "8", (x_2 + 1), 24, (w - 2), 2)
		dith(g, "7", (x_2 + 1), 18, (w - 2), 5)
		rc(g, "8", (int((x_2 + JS.div((w - 1), 2))) | int(0)), 2, 1, 20)
		rc(g, "y", (x_2 + (4 if JS.t(x_2) else 22)), 12, 2, 4)
	rc(g, "&", 0, 52, W, 2)
	rc(g, "#", 0, 52, W, 1)
	rc(g, "%", 0, 53, W, 5)
	rc(g, "&", 0, 57, W, 1)
	rc(g, "8", 0, 58, W, 22)
	rc(g, "9", 0, 59, W, 21)
	for x_3 in [0, 43, 86]:
		rc(g, "8", x_3, 60, 41, 18)
		rc(g, "9", (x_3 + 1), 61, 39, 16)
		dith(g, "7", (x_3 + 1), 72, 39, 5)
		rc(g, "y", (x_3 + 18), 63, 4, 2)
	dith(g, "3", 0, 78, W, 2)
	rc(g, "&", 86, 42, 22, 11)
	rc(g, "%", 87, 41, 20, 11)
	rc(g, "#", 88, 42, 4, 9)
	rc(g, "&", 105, 43, 2, 8)
	rc(g, "d", 90, 38, 12, 4)
	rc(g, "%", 92, 36, 8, 3)
	rc(g, "d", 96, 34, 2, 3)
	rc(g, "d", 106, 40, 7, 2)
	rc(g, "d", 111, 40, 2, 12)
	rc(g, "d", 106, 49, 6, 2)
	rc(g, "&", 84, 52, 26, 1)
	line(g, "d", 86, 50, 78, 50)
	line(g, "d", 78, 50, 71, 43)
	var broken = ((not JS.t(has(T, "outlet-new", "outlet-old", "outlet-glue"))) if JS.t(JS.m_has(T, "broken")) else JS.m_has(T, "broken"))
	var _fn17 = func(ox = null, oy = null, shear = null, c1 = null, c2 = null):
		var j = 0
		while (j < 14):
			var sx = JS.round((j * shear))
			rc(g, c2, (ox + sx), (oy + j), 14, 1)
			rc(g, c1, ((ox + sx) + 1), (oy + j), 12, 1)
			j += 1
		rc(g, "&", ox, oy, 14, 1)
		rc(g, "&", (ox + JS.round((13 * shear))), (oy + 13), 14, 1)
	var plate = _fn17
	if (JS.t(broken) or JS.t(JS.m_has(T, "outlet-old"))):
		var y_2 = 18
		while (y_2 < 54):
			var x_4 = 48
			while (x_4 < 80):
				var d = JS.hypot((x_4 - 64), ((y_2 - 36) * 1.1))
				if (((d < 16) and ((int((x_4 + y_2)) & int(1)) == 0)) and (d > 8)):
					px(g, "G", x_4, y_2)
				elif (((d < 12) and ((int((x_4 + y_2)) & int(1)) == 1)) and (d > 8)):
					px(g, "6", x_4, y_2)
				x_4 += 1
			y_2 += 1
	if JS.t(JS.m_has(T, "outlet-glue")):
		plate.call(57, 29, (-0.18), "#", "%")
		for dx in [0, 1]:
			rc(g, "_", ((60 + (dx * 5)) - 1), 33, 2, 5)
		rc(g, "e", 69, 40, 8, 5)
		rc(g, "Y", 69, 44, 8, 1)
		dith(g, "Y", 71, 41, 5, 2)
	else:
		var old = JS.m_has(T, "outlet-old")
		plate.call(57, 29, 0, ("e" if JS.t(old) else "+"), ("Y" if JS.t(old) else "%"))
		rc(g, "_", 60, 33, 2, 5)
		rc(g, "_", 66, 33, 2, 5)
		px(g, "&", 58, 30)
		px(g, "&", 69, 41)
		if JS.t(old):
			dith(g, "O", 58, 30, 12, 3)
			dith(g, "G", 62, 38, 8, 4, 1)
		if JS.t(broken):
			dith(g, "=", 58, 30, 12, 3)
			dith(g, "G", 58, 39, 12, 3, 1)
	if JS.t(JS.m_has(T, "outlet-new")):
		rc(g, "#", 58, 30, 12, 1)
	if (((JS.t(broken) and (not JS.t(JS.m_has(T, "prad-off")))) or JS.t(JS.m_has(T, "spark"))) or JS.t(JS.m_has(T, "prad-live"))):
		var fr = JS.mod(f, 4)
		dith(g, "e", (53 + fr), 25, 6, 4, fr)
		dith(g, "o", (70 - fr), (40 + (JS.mod(fr, 2) * 3)), 6, 3)
		var bolt = [[63, 22], [62, 24], [64, 25], [62, 28], [66, 27], [65, 24]]
		var _fn18 = func(pts = null, c = null):
			var i = 0
			while (i < (JS.len(pts) - 1)):
				line(g, c, JS.at(JS.at(pts, i), 0), JS.at(JS.at(pts, i), 1), JS.at(JS.at(pts, (i + 1)), 0), JS.at(JS.at(pts, (i + 1)), 1), 1)
				i += 1
		var zig = _fn18
		if (JS.mod(fr, 2) == 0):
			zig.call([[56, 24], [60, 28], [57, 31], [61, 35]], "y")
			zig.call([[75, 26], [71, 30], [74, 33]], "e")
			px(g, "w", 60, 28)
			px(g, "w", 71, 30)
			disc(g, "e", 64, 28, 1)
		else:
			zig.call([[64, 22], [61, 27], [65, 30], [62, 34]], "y")
			zig.call([[78, 34], [73, 36], [76, 40]], "e")
			px(g, "w", 61, 27)
			px(g, "w", 73, 36)
			disc(g, "e", 58, 38, 1)
		px(g, "w", (61 + fr), 30)
		px(g, "w", (70 - fr), 33)
	if JS.t(JS.m_has(T, "wires-twist")):
		line(g, "k", 64, 43, 64, 50, 2)
		rc(g, "k", 61, 46, 7, 4)
		dith(g, "d", 62, 46, 5, 3)
		rc(g, "G", 61, 46, 7, 1)
	if JS.t(JS.m_has(T, "prad-off")):
		disc(g, "N", 12, 40, 5)
		disc(g, "n", 12, 40, 4)
		spr(g, 9, 38, CHECK)
	if JS.t(JS.m_has(T, "prad-doubt")):
		disc(g, "Y", 12, 40, 5)
		disc(g, "e", 12, 40, 4)
		spr(g, 10, 37, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "k"))))
	if JS.t(JS.m_has(T, "prad-live")):
		rc(g, "k", 6, 34, 13, 12)
		rc(g, "r", 7, 35, 11, 10)
		spr(g, 10, 36, BANG)
	if JS.t(has(T, "wires-ok", "wires-twist", "wires-bare")):
		var x_5 = 88
		var y_3 = 6
		inset(g, x_5, y_3, 36, 26)
		if JS.t(JS.m_has(T, "wires-ok")):
			for _it19 in [[8, "r", "R"], [13, "b", "B"], [18, "n", "N"]]:
				var dy = JS.at(_it19, 0)
				var c_2 = JS.at(_it19, 1)
				var d_2 = JS.at(_it19, 2)
				rc(g, c_2, (x_5 + 3), (y_3 + dy), 20, 2)
				rc(g, d_2, (x_5 + 3), ((y_3 + dy) + 1), 20, 1)
				rc(g, "g", (x_5 + 23), (y_3 + dy), 5, 2)
				rc(g, "G", (x_5 + 23), ((y_3 + dy) + 1), 5, 1)
				rc(g, "w", (x_5 + 28), (y_3 + dy), 3, 2)
		if JS.t(JS.m_has(T, "wires-twist")):
			for _it20 in [[8, "r"], [14, "b"], [20, "n"]]:
				var dy_2 = JS.at(_it20, 0)
				var c_3 = JS.at(_it20, 1)
				rc(g, c_3, (x_5 + 3), (y_3 + dy_2), 14, 2)
			rc(g, "k", (x_5 + 15), (y_3 + 6), 9, 17)
			dith(g, "d", (x_5 + 16), (y_3 + 7), 7, 15)
			rc(g, "G", (x_5 + 15), (y_3 + 6), 9, 1)
			var i_2 = 0
			while (i_2 < 3):
				rc(g, "o", (x_5 + 24), ((y_3 + 9) + (i_2 * 5)), 8, 2)
				i_2 += 1
		if JS.t(JS.m_has(T, "wires-bare")):
			for _it21 in [[8, "o"], [13, "o"], [18, "o"]]:
				var dy_3 = JS.at(_it21, 0)
				var c_4 = JS.at(_it21, 1)
				rc(g, c_4, (x_5 + 3), (y_3 + dy_3), 16, 2)
				rc(g, "O", (x_5 + 3), ((y_3 + dy_3) + 1), 16, 1)
			for dy_4 in [7, 12, 17]:
				line(g, "e", (x_5 + 19), (y_3 + dy_4), (x_5 + 26), (((y_3 + dy_4) + 2) + JS.mod(f, 2)))
				line(g, "o", (x_5 + 19), ((y_3 + dy_4) + 1), (x_5 + 28), (((y_3 + dy_4) - 1) + (JS.mod(f, 2) * 2)))
			if (JS.mod(f, 2) == 0):
				px(g, "w", (x_5 + 28), (y_3 + 10))
				px(g, "y", (x_5 + 30), (y_3 + 15))
			else:
				px(g, "w", (x_5 + 27), (y_3 + 17))
				px(g, "y", (x_5 + 31), (y_3 + 8))
	if JS.t(JS.m_has(T, "tested")):
		rc(g, "k", 73, 30, 8, 6)
		rc(g, "d", 74, 31, 6, 4)
		rc(g, "n", 75, 32, 2, 2)
		rc(g, "g", 78, 32, 1, 2)
	if JS.t(has(T, "tested", "tested-kettle")):
		var k = 0
		while (k < 4):
			var y_4 = (28 - JS.mod(((f * 2) + (k * 5)), 22))
			rc(g, "#", (96 + JS.mod(((k * 3) + f), 3)), max(8, y_4), 2, 2)
			k += 1
	if JS.t(JS.m_has(T, "untested")):
		spr(g, 80, 30, JS.m_map(QMARK, (func(r_2 = null): return JS.m_replace_all(r_2, "r", "o"))))
		if JS.t(JS.mod(f, 2)):
			rc(g, "6", 66, 26, 2, 2)
			rc(g, "6", 68, 22, 2, 2)
	return g

static func polka(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	wallpaper(g, 62)
	skirting(g, 62)
	woodFloor(g, 66)
	rc(g, "B", 16, 46, 96, 24)
	rc(g, "b", 18, 48, 92, 14)
	dith(g, "B", 18, 48, 92, 3)
	rc(g, "B", 14, 54, 8, 16)
	rc(g, "b", 15, 55, 6, 14)
	rc(g, "B", 106, 54, 8, 16)
	rc(g, "b", 107, 55, 6, 14)
	rc(g, "b", 22, 58, 40, 10)
	rc(g, "b", 66, 58, 40, 10)
	rc(g, "B", 22, 67, 40, 1)
	rc(g, "B", 66, 67, 40, 1)
	rc(g, "B", 63, 58, 3, 10)
	dith(g, "c", 24, 59, 12, 2, 1)
	rc(g, "d", 16, 70, 3, 4)
	rc(g, "d", 108, 70, 3, 4)
	dith(g, "T", 10, 74, 108, 3)
	rc(g, "8", 100, 8, 20, 16)
	rc(g, "c", 102, 10, 16, 12)
	dith(g, "b", 102, 10, 16, 6)
	rc(g, "N", 102, 18, 16, 4)
	rc(g, "y", 112, 12, 3, 3)
	rc(g, "G", 6, 14, 2, 36)
	rc(g, "e", 2, 8, 10, 8)
	dith(g, "y", 2, 8, 10, 8, 1)
	rc(g, "G", 3, 50, 8, 2)
	if (JS.mod(f, 4) == 1):
		dith(g, "w", 3, 9, 8, 6)
	var _fn22 = func(x0 = null, y0 = null, x1 = null, y1 = null, sag = null):
		line(g, "8", x0, (y0 + 3), x1, (y1 + 3), 1)
		line(g, "9", x0, y0, x1, y1, 3)
		line(g, "#", x0, y0, x1, y1, 1)
		if JS.t(sag):
			var x = x0
			while (x <= x1):
				var k = JS.round((sin((JS.div((x - x0), (x1 - x0)) * PI)) * sag))
				px(g, "8", x, (((y0 + 3) + k) + JS.round(JS.div(((y1 - y0) * (x - x0)), (x1 - x0)))))
				x += 1
		for x_2 in [(x0 + 8), (x1 - 8)]:
			var y = (JS.round((y0 + JS.div(((y1 - y0) * (x_2 - x0)), (x1 - x0)))) + 4)
			rc(g, "&", x_2, y, 2, 6)
			rc(g, "&", (x_2 - 3), (y + 5), 6, 1)
			px(g, "%", x_2, y)
	var shelf = _fn22
	var shelfY = (func(x_3 = null, x0_2 = null, y0_2 = null, x1_2 = null, y1_2 = null): return JS.round((y0_2 + JS.div(((y1_2 - y0_2) * (x_3 - x0_2)), (x1_2 - x0_2)))))
	if (JS.t(JS.m_has(T, "broken")) and (not JS.t(JS.m_has(T, "shelf-on")))):
		shelf.call(24, 40, 104, 22, 0)
		rc(g, "&", 28, 42, 2, 2)
		for _it23 in [[46, 54, "r", "R"], [62, 56, "N", "n"], [76, 55, "B", "b"]]:
			var x_4 = JS.at(_it23, 0)
			var y_2 = JS.at(_it23, 1)
			var c = JS.at(_it23, 2)
			var d = JS.at(_it23, 3)
			rc(g, d, x_4, y_2, 12, 4)
			rc(g, c, (x_4 + 1), (y_2 + 1), 10, 2)
			rc(g, "+", (x_4 + 1), (y_2 + 3), 10, 1)
		rc(g, "r", 30, 66, 4, 2)
		rc(g, "o", 88, 68, 4, 2)
		var marks = ([[30, 38], [98, 26]] if JS.t(JS.m_has(T, "level-bad")) else ([[30, 31], [98, 29]] if JS.t(JS.m_has(T, "level-eye")) else ([[30, 30], [98, 30]] if JS.t(JS.m_has(T, "level-good")) else null)))
		if JS.t(marks):
			if JS.t(JS.m_has(T, "level-good")):
				var x_5 = (30 + JS.mod(f, 2))
				while (x_5 <= 98):
					px(g, "r", x_5, 30)
					x_5 += 2
			if JS.t(JS.m_has(T, "level-eye")):
				var x_6 = 30
				while (x_6 <= 98):
					px(g, "G", x_6, JS.round((31 + JS.div(((29 - 31) * (x_6 - 30)), 68))))
					x_6 += 4
			if JS.t(JS.m_has(T, "level-bad")):
				var x_7 = 30
				while (x_7 <= 98):
					px(g, "G", x_7, JS.round((38 + JS.div(((26 - 38) * (x_7 - 30)), 68))))
					x_7 += 5
			for _it24 in marks:
				var mx = JS.at(_it24, 0)
				var my = JS.at(_it24, 1)
				rc(g, "k", (mx - 2), my, 5, 1)
				rc(g, "k", mx, (my - 2), 1, 5)
				if JS.t(JS.m_has(T, "holes-ok")):
					rc(g, "+", (mx - 1), (my + 4), 3, 3)
					rc(g, "g", (mx - 1), (my + 6), 3, 1)
					rc(g, "#", mx, (my + 4), 1, 1)
				if JS.t(JS.m_has(T, "holes-bad")):
					rc(g, "-", (mx - 2), (my + 3), 5, 4)
					line(g, "k", (mx - 2), (my + 3), (mx - 5), (my + 9))
					line(g, "k", (mx + 2), (my + 6), (mx + 5), (my + 10))
					for d_2 in [[(-3), 8], [4, 9], [0, 10]]:
						px(g, "w", (mx + JS.at(d_2, 0)), (my + JS.at(d_2, 1)))
				if JS.t(JS.m_has(T, "holes-glue")):
					rc(g, "e", (mx - 3), (my + 3), 7, 3)
					rc(g, "Y", (mx - 3), (my + 5), 7, 1)
					rc(g, "G", mx, (my + 1), 1, 4)
					px(g, "g", mx, my)
	else:
		var lv = ([24, 34, 104, 24] if JS.t(JS.m_has(T, "level-bad")) else ([24, 32, 104, 28] if JS.t(JS.m_has(T, "level-eye")) else [24, 30, 104, 30]))
		var heavy = JS.m_has(T, "load-heavy")
		var wob = (1 if (JS.t(JS.m_has(T, "shelf-wobble")) and (JS.mod(f, 2) == 1)) else 0)
		shelf.call(JS.at(lv, 0), (JS.at(lv, 1) + wob), JS.at(lv, 2), (JS.at(lv, 3) + (1 if (JS.t(JS.m_has(T, "shelf-wobble")) and (JS.mod(f, 2) == 0)) else 0)), (3 if JS.t(heavy) else 0))
		if JS.t(JS.m_has(T, "shelf-wobble")):
			dith(g, "3", (JS.at(lv, 0) + 6), (JS.at(lv, 1) + 6), 8, 2)
		if JS.t(JS.m_has(T, "book")):
			rc(g, "R", 24, (JS.at(lv, 1) + 4), 14, 5)
			rc(g, "r", 25, (JS.at(lv, 1) + 5), 12, 3)
			rc(g, "+", 25, (JS.at(lv, 1) + 8), 12, 1)
		var items = ([["o", "O", 36, 10, 4], ["b", "B", 42, 12, 5]] if JS.t(JS.m_has(T, "load-light")) else ([["b", "B", 34, 14, 5], ["o", "O", 40, 12, 4], ["N", "n", 45, 15, 5], ["r", "R", 51, 13, 4]] if JS.t(JS.m_has(T, "load-ok")) else ([["b", "B", 30, 16, 5], ["o", "O", 36, 14, 5], ["p", "P", 42, 17, 5], ["N", "n", 48, 13, 5], ["r", "R", 54, 16, 5], ["y", "Y", 60, 13, 5], ["b", "B", 66, 15, 5], ["r", "R", 72, 12, 5], ["N", "n", 78, 17, 5], ["o", "O", 84, 14, 5]] if JS.t(heavy) else [])))
		for _it25 in items:
			var c_2 = JS.at(_it25, 0)
			var d_3 = JS.at(_it25, 1)
			var x_8 = JS.at(_it25, 2)
			var h = JS.at(_it25, 3)
			var w = JS.at(_it25, 4)
			var y_3 = (shelfY.callv([x_8] + lv) - h)
			rc(g, d_3, x_8, y_3, w, h)
			rc(g, c_2, (x_8 + 1), (y_3 + 1), (w - 2), (h - 2))
			rc(g, "+", (x_8 + 1), (y_3 + 3), (w - 2), 1)
		if JS.t(JS.m_has(T, "load-ok")):
			var x_9 = 78
			var y_4 = (shelfY.callv([x_9] + lv) - 14)
			rc(g, "c", x_9, (y_4 + 4), 10, 10)
			rc(g, "a", (x_9 + 1), (y_4 + 5), 8, 8)
			rc(g, "N", (x_9 + 4), (y_4 - 4), 2, 8)
			rc(g, "n", (x_9 + 1), (y_4 - 2), 4, 3)
			rc(g, "n", (x_9 + 6), (y_4 - 3), 4, 3)
	return g

static func win(g = null, x = null, y = null, w = null, h = null, lvl = null):
	var frame = JS.at(["T", "t", "+", "+"], lvl)
	rc(g, "&", (x - 1), (y - 1), (w + 2), (h + 2))
	rc(g, frame, x, y, w, h)
	rc(g, ("b" if (lvl >= 3) else "^"), (x + 1), (y + 1), (w - 2), (h - 2))
	dith(g, ("c" if (lvl >= 3) else "~"), (x + 1), (y + 1), (w - 2), (int((h - 2)) >> int(1)))
	if JS.t(HQ_NIGHT):
		rc(g, "y", (x + 1), (y + 1), (w - 2), (h - 2))
		dith(g, "e", (x + 1), (y + 1), (w - 2), (h - 2))
	rc(g, frame, (x + (int(w) >> int(1))), y, 1, h)
	if (h > 8):
		rc(g, frame, x, (y + (int(h) >> int(1))), w, 1)
	rc(g, "#", (x - 1), (y + h), (w + 2), 1)
	if (lvl == 0):
		line(g, "k", (x + 1), (y + 1), (x + 3), (y + 3))
		px(g, "k", (x + 4), (y + 2))

static func doorAt(g = null, x = null, y = null, w = null, h = null, lvl = null):
	var c = JS.at(["T", "t", "&", "G"], lvl)
	rc(g, "k", (x - 1), (y - 1), (w + 2), (h + 1))
	rc(g, c, x, y, w, h)
	rc(g, ("%" if (lvl >= 2) else "8"), x, y, w, 1)
	rc(g, ("%" if (lvl >= 2) else "8"), x, y, 1, h)
	if (lvl >= 3):
		rc(g, "c", (x + 2), (y + 2), (w - 4), 4)
		rc(g, "y", ((x + w) + 2), (y + 6), 2, 3)
	rc(g, "y", ((x + w) - 3), (y + (int(h) >> int(1))), 2, 2)
	dith(g, "8", (x + 1), ((y + h) - 5), (w - 2), 4)

static func roofFill(g = null, pts = null, lvl = null, snow = null):
	var c = JS.at(["R", "d", "r", "B"], lvl)
	var hl = JS.at(["r", "G", "R", "b"], lvl)
	for _it26 in pts:
		var x = JS.at(_it26, 0)
		var y = JS.at(_it26, 1)
		var w = JS.at(_it26, 2)
		var h = JS.at(_it26, 3)
		rc(g, c, x, y, w, h)
		dith(g, hl, x, y, w, h, y)
		if (lvl == 0):
			var i = 0
			while (i < w):
				rc(g, "k", ((x + 4) + i), (y + 1), 2, 1)
				i += 11
		if (lvl == 2):
			var j = y
			while (j < (y + h)):
				rc(g, "R", x, j, w, 1)
				j += 2
		if JS.t(snow):
			rc(g, "+", x, y, w, 1)

static func van(g = null, x = null, y = null, lvl = null):
	var body = ("y" if (lvl == 3) else ("g" if (lvl == 0) else "+"))
	var shade = ("Y" if (lvl == 3) else ("G" if (lvl == 0) else "="))
	rc(g, "k", (x - 1), (y - 1), 32, 15)
	rc(g, body, x, y, 30, 12)
	rc(g, shade, x, (y + 9), 30, 3)
	rc(g, body, (x + 20), (y - 4), 8, 4)
	rc(g, "k", (x + 19), (y - 5), 10, 1)
	rc(g, "c", (x + 21), (y - 3), 6, 4)
	rc(g, "c", (x + 22), (y + 2), 6, 4)
	rc(g, "k", (x + 21), (y + 6), 8, 1)
	if (lvl == 0):
		dith(g, "O", (x + 2), (y + 6), 10, 5)
		rc(g, "c", (x + 4), (y + 2), 12, 4)
	else:
		rc(g, "c", (x + 3), (y + 2), 14, 4)
	if (lvl >= 2):
		rc(g, "b", x, (y + 7), 30, 2)
	if (lvl == 3):
		rc(g, "k", (x + 6), (y + 4), 8, 3)
		rc(g, "y", (x + 8), (y + 3), 4, 2)
	for wx in [(x + 5), (x + 22)]:
		disc(g, "k", wx, (y + 12), 3)
		disc(g, "d", wx, (y + 12), 2)
		px(g, "g", wx, (y + 12))
	rc(g, "r", (x + 29), (y + 8), 1, 2)
	rc(g, "e", (x + 29), (y + 2), 1, 2)

static func hq(o = null, f = null):
	o = (o if JS.t(o) else {})
	HQ_NIGHT = (not (not JS.t(JS.prop(o, "night"))))
	var tier = (JS.prop(o, "tier") if JS.t(JS.prop(o, "tier")) else 0)
	var up = (JS.prop(o, "up") if JS.t(JS.prop(o, "up")) else {})
	var as_ = (JS.prop(o, "assets") if JS.t(JS.prop(o, "assets")) else {})
	var season = (JS.prop(o, "season") if JS.t(JS.prop(o, "season")) else "wiosna")
	var fr = (f if JS.t(f) else 0)
	var g = G()
	var u = (func(k = null): return (JS.at(up, k) if JS.t(JS.at(up, k)) else 0))
	var winter = (season == "zima")
	rc(g, ("4" if JS.t(winter) else "~"), 0, 0, W, 60)
	rc(g, ("5" if JS.t(winter) else "^"), 0, 0, W, 6)
	dith(g, ("5" if JS.t(winter) else "^"), 0, 6, W, 8)
	dith(g, ("5" if JS.t(winter) else "^"), 0, 14, W, 5, 1)
	var _fn27 = func(x = null, y = null):
		disc(g, "#", x, y, 4)
		disc(g, "#", (x + 6), (y - 1), 5)
		disc(g, "#", (x + 13), y, 4)
		rc(g, "#", x, y, 18, 4)
		dith(g, "%", x, (y + 3), 18, 2)
	var cloud = _fn27
	if JS.t(HQ_NIGHT):
		rc(g, "B", 0, 0, W, 60)
		dith(g, "d", 0, 30, W, 30, 0)
		var i = 0
		while (i < 26):
			if (JS.mod((i + fr), 4) != 0):
				px(g, "w", JS.mod((i * 41), W), JS.mod((i * 13), 34))
			i += 1
		disc(g, "e", 104, 10, 6)
		disc(g, "B", 107, 8, 5)
	else:
		cloud.call((8 + JS.mod(fr, 8)), 8)
		cloud.call((82 - JS.mod(fr, 8)), 16)
	if ((season == "lato") and (not JS.t(HQ_NIGHT))):
		disc(g, "e", 112, 10, 7)
		disc(g, "y", 112, 10, 5)
	var gr = ("+" if JS.t(winter) else "$")
	rc(g, gr, 0, 60, W, 8)
	dith(g, ("#" if JS.t(winter) else "!"), 0, 60, W, 8, 1)
	if (season == "wiosna"):
		var i_2 = 0
		while (i_2 < 18):
			px(g, JS.at(["m", "y", "w"], JS.mod(i_2, 3)), JS.mod((i_2 * 37), W), (62 + JS.mod((i_2 * 5), 6)))
			i_2 += 1
	if (season == "jesień"):
		var i_3 = 0
		while (i_3 < 24):
			px(g, JS.at(["o", "r", "y"], JS.mod(i_3, 3)), JS.mod((i_3 * 29), W), (61 + JS.mod((i_3 * 7), 7)))
			i_3 += 1
	rc(g, "%", 0, 66, W, 2)
	rc(g, "&", 0, 68, W, 12)
	dith(g, "G", 0, 68, W, 12, 1)
	var x_2 = 4
	while (x_2 < W):
		rc(g, "y", x_2, 75, 8, 1)
		x_2 += 16
	if JS.t(winter):
		dith(g, "#", 0, 66, W, 2)
		dith(g, "+", 0, 68, W, 2)
	var dx = 60
	var dy = 46
	var top = 40
	var x0 = 40
	var x1 = 88
	var snowRoof = winter
	if (tier == 0):
		x0 = 36
		x1 = 92
		top = 40
		rc(g, "k", 35, 39, 58, 23)
		rc(g, "R", 36, 42, 56, 20)
		dith(g, "r", 36, 42, 56, 20)
		var y_2 = 44
		while (y_2 < 62):
			rc(g, "R", 36, y_2, 56, 1)
			y_2 += 4
		var y_3 = 42
		var r = 0
		while (y_3 < 62):
			var x_3 = (36 + (JS.mod(r, 2) * 4))
			while (x_3 < 92):
				rc(g, "R", x_3, y_3, 1, 4)
				x_3 += 8
			y_3 += 4
			r += 1
		roofFill(g, [[33, 37, 62, 5]], u.call("dach"), snowRoof)
		rc(g, "k", 43, 46, 30, 16)
		rc(g, "%", 44, 47, 28, 15)
		var y_4 = 49
		while (y_4 < 62):
			rc(g, "&", 44, y_4, 28, 1)
			y_4 += 3
		rc(g, "#", 44, 47, 28, 1)
		dx = 78
		dy = 48
		win(g, 78, 47, 11, 9, u.call("okna"))
	elif (tier == 1):
		x0 = 18
		x1 = 110
		top = 38
		rc(g, "k", 17, 37, 94, 25)
		rc(g, "%", 18, 40, 92, 22)
		var x_4 = 19
		while (x_4 < 110):
			rc(g, "&", x_4, 40, 1, 22)
			x_4 += 4
		dith(g, "#", 18, 40, 92, 2)
		roofFill(g, [[15, 34, 98, 3], [18, 37, 92, 3]], u.call("dach"), snowRoof)
		win(g, 26, 46, 14, 9, u.call("okna"))
		win(g, 46, 46, 14, 9, u.call("okna"))
		dx = 92
		dy = 46
		doorAt(g, 92, 46, 12, 16, u.call("drzwi"))
	elif (tier == 2):
		x0 = 32
		x1 = 96
		top = 40
		rc(g, "k", 31, 39, 66, 23)
		rc(g, "2", 32, 40, 64, 22)
		dith(g, "3", 32, 40, 64, 22)
		line(g, "3", 40, 42, 44, 54)
		line(g, "3", 82, 44, 78, 58)
		dith(g, "=", 32, 58, 64, 4, 1)
		var r_2 = 0
		while (r_2 < 20):
			var wdt = (70 - (r_2 * 3))
			rc(g, JS.at(["R", "d", "r", "B"], u.call("dach")), (int((64 - JS.div(wdt, 2))) | int(0)), (40 - r_2), wdt, 1)
			if (wdt < 4):
				break
			r_2 += 1
		var r_3 = 0
		while (r_3 < 20):
			var wdt_2 = (70 - (r_3 * 3))
			if (wdt_2 < 4):
				break
			dith(g, JS.at(["r", "G", "R", "b"], u.call("dach")), (int((64 - JS.div(wdt_2, 2))) | int(0)), (40 - r_3), wdt_2, 1, r_3)
			if JS.t(snowRoof):
				rc(g, "+", (int((64 - JS.div(wdt_2, 2))) | int(0)), (40 - r_3), 2, 1)
				rc(g, "+", (int(((64 + JS.div(wdt_2, 2)) - 2)) | int(0)), (40 - r_3), 2, 1)
			r_3 += 1
		rc(g, "R", 82, 22, 7, 14)
		rc(g, "r", 82, 22, 7, 2)
		dith(g, "k", 83, 25, 5, 10)
		if (u.call("ogrz") > 0):
			disc(g, "#", 86, (18 - JS.mod(fr, 3)), 3)
			disc(g, "%", (89 + JS.mod(fr, 2)), (13 - JS.mod(fr, 3)), 2)
		win(g, 38, 46, 12, 10, u.call("okna"))
		win(g, 78, 46, 12, 10, u.call("okna"))
		dx = 57
		dy = 46
		doorAt(g, 57, 46, 12, 16, u.call("drzwi"))
	elif (tier == 3):
		x0 = 22
		x1 = 106
		top = 24
		rc(g, "k", 21, 23, 86, 39)
		rc(g, "1", 22, 26, 84, 36)
		dith(g, "2", 22, 26, 84, 36, 1)
		rc(g, "G", 20, 20, 88, 6)
		rc(g, "%", 20, 20, 88, 1)
		roofFill(g, [[20, 21, 88, 2]], u.call("dach"), snowRoof)
		for y_5 in [30, 44]:
			for x_5 in [28, 46, 78, 96]:
				win(g, x_5, y_5, 10, 9, u.call("okna"))
		dx = 57
		dy = 46
		doorAt(g, 57, 46, 14, 16, u.call("drzwi"))
		for x_6 in [2, 106]:
			rc(g, "G", x_6, 52, 20, 1)
			rc(g, "G", x_6, 60, 20, 1)
			var k_2 = 0
			while (k_2 < 20):
				rc(g, "G", (x_6 + k_2), 52, 1, 9)
				k_2 += 3
		rc(g, "T", 10, 44, 3, 9)
		disc(g, "N", 11, 40, 6)
		dith(g, "n", 5, 34, 12, 12)
	elif (tier == 4):
		x0 = 10
		x1 = 118
		top = 30
		rc(g, "k", 9, 29, 78, 33)
		rc(g, "b", 10, 32, 76, 30)
		var x_7 = 12
		while (x_7 < 86):
			rc(g, "B", x_7, 32, 1, 30)
			x_7 += 4
		dith(g, "c", 10, 32, 76, 3)
		roofFill(g, [[8, 27, 80, 5]], u.call("dach"), snowRoof)
		rc(g, "k", 25, 41, 40, 21)
		rc(g, "&", 26, 42, 38, 20)
		var y_6 = 44
		while (y_6 < 62):
			rc(g, "%", 26, y_6, 38, 1)
			y_6 += 3
		rc(g, "y", 26, 42, 38, 1)
		rc(g, "k", 85, 35, 33, 27)
		rc(g, "2", 86, 38, 31, 24)
		dith(g, "3", 86, 38, 31, 24, 1)
		rc(g, "G", 84, 34, 35, 5)
		roofFill(g, [[84, 35, 35, 2]], u.call("dach"), snowRoof)
		win(g, 90, 44, 10, 9, u.call("okna"))
		win(g, 104, 44, 10, 9, u.call("okna"))
		win(g, 14, 36, 8, 6, u.call("okna"))
		win(g, 70, 36, 8, 6, u.call("okna"))
		dx = 96
		dy = 46
		doorAt(g, 106, 52, 8, 10, u.call("drzwi"))
	else:
		x0 = 34
		x1 = 94
		top = 6
		rc(g, "k", 33, 5, 62, 57)
		rc(g, "c", 34, 6, 60, 56)
		var y_7 = 8
		while (y_7 < 60):
			rc(g, "b", 34, y_7, 60, 1)
			y_7 += 7
		var x_8 = 40
		while (x_8 < 94):
			rc(g, "b", x_8, 6, 1, 56)
			x_8 += 10
		for _it28 in [[36, 8], [56, 22], [78, 12], [44, 36], [70, 40]]:
			var x_9 = JS.at(_it28, 0)
			var y_8 = JS.at(_it28, 1)
			rc(g, "#", x_9, y_8, 4, 1)
			rc(g, "#", (x_9 + 1), (y_8 + 1), 2, 1)
		rc(g, "B", 32, 3, 64, 3)
		roofFill(g, [[32, 3, 64, 1]], u.call("dach"), snowRoof)
		rc(g, "k", 95, 34, 28, 28)
		rc(g, "c", 96, 36, 26, 26)
		var x_10 = 102
		while (x_10 < 122):
			rc(g, "b", x_10, 36, 1, 26)
			x_10 += 6
		rc(g, "B", 94, 33, 30, 3)
		dx = 56
		dy = 46
		doorAt(g, 56, 46, 14, 16, u.call("drzwi"))
		for x_11 in [38, 80]:
			rc(g, "y", x_11, 52, 8, 1)
	var cx = (JS.mod((fr * 22), 170) - 24)
	rc(g, "k", (cx - 1), 70, 14, 7)
	rc(g, JS.at(["r", "b", "n", "o"], JS.mod(JS.floor(JS.div(fr, 2)), 4)), cx, 71, 12, 4)
	rc(g, "c", (cx + 7), 69, 4, 2)
	rc(g, "k", (cx + 2), 76, 3, 2)
	rc(g, "k", (cx + 8), 76, 3, 2)
	if JS.t(HQ_NIGHT):
		rc(g, "y", (cx + 12), 72, 3, 2)
	if (not JS.t(HQ_NIGHT)):
		for _it29 in [[(JS.mod(((fr * 9) + 10), 150) - 10), 14], [(JS.mod(((fr * 7) + 70), 150) - 10), 22]]:
			var bx = JS.at(_it29, 0)
			var by = JS.at(_it29, 1)
			px(g, "k", bx, (by + JS.mod(fr, 2)))
			px(g, "k", (bx + 1), (by + 1))
			px(g, "k", (bx + 2), (by + JS.mod(fr, 2)))
	var sx = max(6, min((W - 30), (dx - 8)))
	var sy = (38 if (tier == 5) else max(8, min((dy - 10), 36)))
	if (u.call("szyld") == 1):
		rc(g, "k", (sx - 1), (sy - 1), 26, 9)
		rc(g, "+", sx, sy, 24, 7)
		rc(g, "r", (sx + 2), (sy + 2), 20, 3)
	if (u.call("szyld") >= 2):
		rc(g, "k", (sx - 1), (sy - 1), 28, 10)
		rc(g, "y", sx, sy, 26, 8)
		dith(g, "e", sx, sy, 26, 8)
		rc(g, "k", (sx + 2), (sy + 2), 18, 1)
		rc(g, "k", (sx + 2), (sy + 5), 12, 1)
		if (u.call("szyld") == 3):
			disc(g, "b", (sx + 22), (sy + 4), 2)
		if (JS.mod(fr, 2) == 0):
			dith(g, "w", sx, sy, 26, 1)
	if (u.call("alarm") >= 1):
		rc(g, "r", (dx - 6), (dy + 2), 4, 5)
		rc(g, "w", (dx - 5), (dy + 3), 2, 1)
	if (u.call("alarm") >= 2):
		rc(g, "k", (x0 + 1), (top + 2), 5, 4)
		rc(g, ("r" if JS.t(JS.mod(fr, 2)) else "y"), (x0 + 2), (top + 3), 3, 2)
	if (u.call("kamery") >= 1):
		rc(g, "G", (x1 - 6), (top + 3), 7, 3)
		rc(g, "d", (x1 - 8), (top + 4), 3, 5)
		rc(g, "&", (x1 - 6), (top + 3), 7, 1)
		if (u.call("kamery") >= 2):
			px(g, ("r" if JS.t(JS.mod(fr, 2)) else "R"), (x1 - 6), (top + 5))
	if (u.call("ochrona") >= 1):
		var px0 = max(6, (dx - 26))
		var t = JS.mod(fr, 2)
		rc(g, "h", px0, 55, 9, 5)
		rc(g, "H", px0, 59, 9, 1)
		rc(g, "h", (px0 + 8), 52, 4, 5)
		rc(g, "H", (px0 + 11), 53, 2, 1)
		px(g, "k", (px0 + 10), 53)
		rc(g, "h", (px0 - 2), (54 - t), 2, 2)
		rc(g, "H", (px0 + 1), 60, 1, 2)
		rc(g, "H", (px0 + 7), 60, 1, 2)
	if (u.call("ochrona") >= 2):
		var x_12 = 4
		while (x_12 < (W - 4)):
			if ((x_12 > (dx - 8)) and (x_12 < (dx + 20))):
				x_12 += 6
				continue
			rc(g, "G", x_12, 56, 1, 8)
			px(g, "%", x_12, 56)
			x_12 += 6
		for y_9 in [58, 62]:
			rc(g, "G", 4, y_9, max(0, (dx - 12)), 1)
			rc(g, "G", (dx + 20), y_9, ((W - dx) - 24), 1)
		rc(g, "d", (dx - 9), 55, 2, 9)
		rc(g, "d", (dx + 19), 55, 2, 9)
		px(g, "y", (dx - 9), 55)
		px(g, "y", (dx + 20), 55)
	if (u.call("ochrona") >= 3):
		var gx = min((W - 18), (dx + 24))
		rc(g, "k", gx, 49, 6, 13)
		rc(g, "s", (gx + 1), 50, 4, 4)
		rc(g, "B", gx, 49, 6, 2)
		rc(g, "y", (gx + 1), 54, 4, 5)
		rc(g, "d", (gx + 1), 59, 2, 3)
		rc(g, "d", (gx + 3), 59, 2, 3)
	if (JS.num(JS.prop(o, "tools")) > 0):
		rc(g, "k", (dx - 14), 58, 9, 5)
		rc(g, "r", (dx - 13), 59, 7, 3)
		rc(g, "y", (dx - 11), 58, 3, 1)
	van(g, 92, 63, (JS.prop(as_, "bus") if JS.t(JS.prop(as_, "bus")) else 0))
	return g

static func syfon(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	tiledWall(g, 34)
	rc(g, "1", 0, 34, W, 28)
	dith(g, "2", 0, 34, W, 28, 1)
	skirting(g, 58, "3")
	woodFloor(g, 62)
	rc(g, "&", 6, 6, 24, 22)
	rc(g, "+", 7, 7, 22, 20)
	rc(g, "^", 9, 9, 18, 16)
	dith(g, "~", 9, 9, 18, 7)
	rc(g, "+", 17, 9, 2, 16)
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 9, 9, 18, 16, f)
		rc(g, "+", 17, 9, 2, 16)
	rc(g, "8", 28, 31, 80, 4)
	rc(g, "9", 28, 31, 80, 1)
	rc(g, "-", 28, 35, 80, 1)
	rc(g, "G", 44, 26, 44, 7)
	rc(g, "g", 45, 27, 42, 5)
	rc(g, "#", 45, 27, 42, 1)
	rc(g, "G", 46, 31, 40, 1)
	rc(g, "%", 64, 14, 4, 12)
	rc(g, "#", 64, 14, 1, 12)
	rc(g, "%", 60, 12, 12, 3)
	rc(g, "&", 71, 14, 1, 9)
	rc(g, "a", 71, (23 + JS.mod(f, 2)), 1, 1)
	rc(g, "8", 28, 36, 80, 26)
	rc(g, "_", 31, 38, 74, 22)
	dith(g, "d", 31, 38, 74, 22, 1)
	rc(g, "9", 28, 36, 3, 26)
	rc(g, "9", 105, 36, 3, 26)
	rc(g, "8", 28, 60, 80, 2)
	rc(g, "g", 62, 33, 4, 10)
	rc(g, "#", 62, 33, 1, 10)
	rc(g, "G", 65, 33, 1, 10)
	rc(g, "g", 80, 40, 24, 4)
	rc(g, "#", 80, 40, 24, 1)
	rc(g, "G", 80, 43, 24, 1)
	var trapOut = has(T, "trap-off", "pipe-clean")
	var clogged = ((not JS.t(has(T, "trap-off", "pipe-clean", "gasket-new", "gasket-old", "silicone", "drain-ok", "drain-quick", "drain-none", "plunger", "hot-water"))) if JS.t(JS.m_has(T, "broken")) else JS.m_has(T, "broken"))
	var leaking = ((not JS.t(has(T, "bucket", "bucket-only", "towel"))) if JS.t(clogged) else clogged)
	if (not JS.t(trapOut)):
		rc(g, "g", 62, 42, 4, 6)
		rc(g, "g", 62, 46, 18, 4)
		rc(g, "g", 77, 40, 4, 10)
		rc(g, "#", 62, 46, 18, 1)
		rc(g, "G", 63, 49, 17, 1)
		rc(g, "#", 77, 40, 1, 10)
		rc(g, "G", 80, 40, 1, 10)
		rc(g, "y", 61, 44, 6, 2)
		rc(g, "Y", 61, 45, 6, 1)
		rc(g, "y", 76, 38, 6, 2)
		rc(g, "Y", 76, 39, 6, 1)
		if JS.t(clogged):
			rc(g, "T", 64, 47, 14, 2)
			dith(g, "H", 66, 47, 10, 2)
	else:
		rc(g, "k", 62, 43, 4, 2)
		rc(g, "k", 77, 40, 4, 2)
		rc(g, "y", 61, 42, 6, 1)
		rc(g, "y", 76, 38, 6, 1)
		rc(g, "g", 84, 55, 18, 4)
		rc(g, "g", 84, 49, 4, 8)
		rc(g, "g", 98, 49, 4, 8)
		rc(g, "#", 84, 55, 18, 1)
		rc(g, "y", 83, 49, 6, 1)
		rc(g, "y", 97, 49, 6, 1)
		rc(g, "k", 88, 56, 10, 2)
		if JS.t(JS.m_has(T, "pipe-clean")):
			var i = 0
			while (i < 10):
				px(g, "g", (88 + i), (52 + JS.mod((i + f), 2)))
				px(g, "#", (88 + i), (51 + JS.mod((i * 3), 3)))
				i += 1
			for _it30 in [[90, 48], [96, 46], [100, 50]]:
				var x = JS.at(_it30, 0)
				var y = JS.at(_it30, 1)
				px(g, ("w" if JS.t(JS.mod(f, 2)) else "e"), x, y)
		else:
			rc(g, "T", 88, 54, 8, 2)
			dith(g, "H", 87, 53, 10, 3)
	if JS.t(leaking):
		var y_2 = JS.at([50, 53, 56, 59], JS.mod(f, 4))
		rc(g, "a", 70, y_2, 2, 3)
		px(g, "#", 71, y_2)
		rc(g, "a", 62, 52, 1, 3)
	if JS.t(clogged):
		rc(g, "a", 47, 28, 38, 4)
		dith(g, "#", (49 + (JS.mod(f, 2) * 3)), 28, 12, 1)
		dith(g, "A", 60, 30, 16, 1)
		for _it31 in [[52, 27], [68, 26], [78, 27]]:
			var x_2 = JS.at(_it31, 0)
			var y_3 = JS.at(_it31, 1)
			px(g, "w", (x_2 + JS.mod(f, 2)), y_3)
	if JS.t(JS.m_has(T, "bucket")):
		rc(g, "b", 62, 51, 20, 10)
		rc(g, "B", 62, 59, 20, 2)
		rc(g, "c", 63, 51, 18, 1)
		rc(g, "B", 62, 51, 1, 10)
		rc(g, "B", 81, 51, 1, 10)
		rc(g, "N", 24, 63, 12, 4)
		rc(g, "n", 24, 64, 10, 2)
		rc(g, "+", 24, 66, 14, 2)
	if JS.t(JS.m_has(T, "bucket-only")):
		rc(g, "b", 62, 55, 16, 6)
		rc(g, "B", 62, 59, 16, 2)
		rc(g, "a", 83, 61, 10, 1)
		dith(g, "a", 80, 62, 14, 1)
	if JS.t(JS.m_has(T, "towel")):
		rc(g, "w", 56, 60, 28, 3)
		rc(g, "m", 56, 60, 28, 1)
		rc(g, "a", 60, 62, 20, 1)
		dith(g, "a", 58, 61, 26, 1)
	if JS.t(JS.m_has(T, "trap-off")):
		for _it32 in [[88, 47], [94, 52]]:
			var x_3 = JS.at(_it32, 0)
			var y_4 = JS.at(_it32, 1)
			rc(g, "N", x_3, y_4, 4, 4)
			rc(g, "n", x_3, y_4, 4, 1)
		rc(g, "n", 12, 62, 14, 2)
		spr(g, 10, 60, CHECK)
	if JS.t(JS.m_has(T, "trap-wrench")):
		rc(g, "R", 60, 44, 8, 4)
		for _it33 in [[61, 45], [64, 46], [66, 44]]:
			var x_4 = JS.at(_it33, 0)
			var y_5 = JS.at(_it33, 1)
			px(g, "r", x_4, y_5)
		rc(g, "R", 75, 39, 8, 3)
		px(g, "r", 78, 40)
		line(g, "G", 54, 36, 62, 44, 2)
		rc(g, "k", 52, 34, 4, 5)
		disc(g, "Y", 12, 62, 4)
		spr(g, 9, 60, CHECK_Y)
	if JS.t(JS.m_has(T, "chem")):
		rc(g, "n", 93, 44, 4, 10)
		rc(g, "N", 93, 52, 4, 2)
		rc(g, "e", 94, 41, 2, 3)
		var i_2 = 0
		while (i_2 < 6):
			disc(g, ("e" if JS.t(JS.mod(i_2, 2)) else "n"), ((52 + (i_2 * 6)) + JS.mod((f + i_2), 3)), (22 - (JS.mod((f + (i_2 * 2)), 4) * 2)), 1)
			i_2 += 1
		disc(g, "R", 12, 62, 4)
		disc(g, "r", 12, 62, 3)
		spr(g, 10, 59, JS.m_map(BANG, (func(r = null): return JS.m_replace_all(JS.m_replace_all(r, "k", "w"), "y", "r"))))
	if JS.t(JS.m_has(T, "plunger")):
		rc(g, "R", 60, 21, 10, 5)
		rc(g, "r", 61, 21, 8, 3)
		rc(g, "T", 64, 8, 2, 14)
		rc(g, "h", 64, 8, 2, 3)
	if JS.t(JS.m_has(T, "hot-water")):
		var i_3 = 0
		while (i_3 < 5):
			var x_5 = ((52 + (i_3 * 8)) + JS.mod((f + i_3), 2))
			var y_6 = (20 - JS.mod(((f * 2) + (i_3 * 3)), 12))
			rc(g, "#", x_5, y_6, 3, 2)
			px(g, "w", (x_5 + 1), (y_6 - 1))
			i_3 += 1
		rc(g, "o", 100, 22, 8, 9)
		rc(g, "O", 100, 30, 8, 1)
		rc(g, "G", 108, 24, 3, 2)
	if (JS.t(JS.m_has(T, "gasket-new")) and (not JS.t(trapOut))):
		for _it34 in [[60, 43, 8], [75, 37, 8]]:
			var x_6 = JS.at(_it34, 0)
			var y_7 = JS.at(_it34, 1)
			var w = JS.at(_it34, 2)
			rc(g, "o", x_6, y_7, w, 2)
			rc(g, "O", x_6, (y_7 + 2), w, 1)
		rc(g, "o", 63, 47, 2, 2)
	if (JS.t(JS.m_has(T, "gasket-old")) and (not JS.t(trapOut))):
		for _it35 in [[60, 43, 8], [75, 37, 8]]:
			var x_7 = JS.at(_it35, 0)
			var y_8 = JS.at(_it35, 1)
			var w_2 = JS.at(_it35, 2)
			rc(g, "G", x_7, y_8, w_2, 2)
			rc(g, "d", x_7, (y_8 + 2), w_2, 1)
			px(g, "k", (x_7 + 2), y_8)
			px(g, "k", (x_7 + 5), (y_8 + 1))
	if (JS.t(JS.m_has(T, "silicone")) and (not JS.t(trapOut))):
		for _it36 in [[60, 43], [75, 37], [66, 47], [76, 48]]:
			var x_8 = JS.at(_it36, 0)
			var y_9 = JS.at(_it36, 1)
			rc(g, "w", x_8, y_9, 8, 3)
			px(g, "#", (x_8 + 1), y_9)
			rc(g, "=", x_8, (y_9 + 2), 8, 1)
			px(g, "w", (x_8 + 3), (y_9 + 3))
	if JS.t(JS.m_has(T, "drain-ok")):
		rc(g, "#", 47, 28, 38, 3)
		disc(g, "N", 100, 20, 5)
		disc(g, "n", 100, 20, 4)
		spr(g, 97, 18, CHECK)
	if JS.t(JS.m_has(T, "drain-quick")):
		rc(g, "a", 47, 29, 38, 2)
		disc(g, "Y", 100, 20, 5)
		disc(g, "e", 100, 20, 4)
		spr(g, 97, 18, CHECK_Y)
	if JS.t(JS.m_has(T, "drain-none")):
		disc(g, "R", 100, 20, 5)
		disc(g, "r", 100, 20, 4)
		spr(g, 98, 17, JS.m_map(QMARK, (func(r_2 = null): return JS.m_replace_all(r_2, "r", "w"))))
	return g

static func drzwi(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	wallpaper(g, 66, ["2", "3", "1"])
	skirting(g, 66, "3")
	woodFloor(g, 70)
	rc(g, "9", 0, 70, 3, 10)
	rc(g, "T", 90, 71, 28, 6)
	rc(g, "t", 91, 72, 26, 4)
	dith(g, "T", 92, 73, 24, 2)
	rc(g, "8", 28, 4, 58, 66)
	rc(g, "7", 28, 4, 58, 1)
	rc(g, "_", 32, 8, 50, 62)
	var wedge = ((not JS.t(has(T, "hinge-ok", "hinge-tight", "hinge-glue", "plane-good", "plane-rough", "plane-none"))) if JS.t(JS.m_has(T, "broken")) else JS.m_has(T, "broken"))
	var sag = (3 if JS.t(wedge) else 0)
	rc(g, "t", 33, 9, 48, (61 - sag))
	rc(g, "T", 33, ((9 + 61) - sag), 48, 0)
	for _it37 in [[37, 13, 18, 22], [59, 13, 18, 22], [37, 40, 18, (22 - sag)], [59, 40, 18, (22 - sag)]]:
		var x = JS.at(_it37, 0)
		var y = JS.at(_it37, 1)
		var w = JS.at(_it37, 2)
		var h = JS.at(_it37, 3)
		rc(g, "T", x, y, w, h)
		rc(g, "t", (x + 1), (y + 1), (w - 2), (h - 2))
		dith(g, "T", (x + 2), (y + 2), (w - 4), 3, 1)
	rc(g, "T", 33, 9, 1, (61 - sag))
	rc(g, "h", 33, 9, 48, 1)
	if JS.t(wedge):
		var i = 0
		while (i < 5):
			rc(g, "k", (80 - i), ((64 + i) - sag), (1 + i), 1)
			i += 1
		rc(g, "e", 77, 62, 4, 1)
		rc(g, "k", 33, 69, 48, 1)
		dith(g, "T", 40, 72, 20, 2)
		rc(g, "T", 76, 70, 6, 1)
	rc(g, "G", 72, 38, 7, 10)
	rc(g, "g", 73, 39, 5, 8)
	rc(g, "k", 75, 41, 1, 3)
	rc(g, "y", 66, 42, 9, 3)
	rc(g, "Y", 66, 44, 9, 1)
	rc(g, "y", 62, 41, 6, 5)
	rc(g, "Y", 62, 45, 6, 1)
	for y_2 in [14, 38, 60]:
		rc(g, "G", 28, y_2, 6, 7)
		rc(g, "g", 29, (y_2 + 1), 4, 5)
		rc(g, "k", 30, (y_2 + 2), 1, 3)
		px(g, "d", 31, (y_2 + 3))
	if JS.t(JS.m_has(T, "diag-good")):
		rc(g, "y", 38, 6, 38, 4)
		rc(g, "Y", 38, 9, 38, 1)
		rc(g, "c", 52, 7, 9, 2)
		rc(g, "n", 56, 7, 2, 2)
		rc(g, "k", 38, 6, 1, 4)
		rc(g, "k", 75, 6, 1, 4)
	if JS.t(JS.m_has(T, "diag-eye")):
		for _it38 in [[88, 8], [94, 14]]:
			var x_2 = JS.at(_it38, 0)
			var y_3 = JS.at(_it38, 1)
			rc(g, "Y", x_2, y_3, 8, 8)
			rc(g, "e", (x_2 + 1), (y_3 + 1), 6, 6)
			spr(g, (x_2 + 1), y_3, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "k"))))
	if JS.t(JS.m_has(T, "diag-kick")):
		rc(g, "k", 48, 52, 8, 6)
		rc(g, "d", 49, 53, 6, 4)
		rc(g, "k", 50, 58, 2, 1)
		rc(g, "k", 54, 58, 2, 1)
		line(g, "r", 40, 50, 44, 54)
		line(g, "r", 44, 48, 48, 53)
	if JS.t(JS.m_has(T, "hinge-ok")):
		for y_4 in [14, 38, 60]:
			rc(g, "n", 26, y_4, 2, 7)
			rc(g, "o", 33, (y_4 + 1), 3, 5)
			px(g, "w", 29, (y_4 + 1))
	if JS.t(JS.m_has(T, "hinge-tight")):
		for y_5 in [14, 38, 60]:
			for dy in [1, 3, 5]:
				rc(g, "r", 29, (y_5 + dy), 2, 1)
				rc(g, "R", 31, (y_5 + dy), 1, 1)
	if JS.t(JS.m_has(T, "hinge-glue")):
		for y_6 in [14, 38, 60]:
			rc(g, "e", 26, (y_6 - 1), 12, 3)
			rc(g, "Y", 26, (y_6 + 2), 12, 1)
			rc(g, "e", 27, (y_6 + 8), 4, 3)
			px(g, "w", 28, y_6)
	if JS.t(JS.m_has(T, "lock-new")):
		rc(g, "e", 71, 37, 9, 12)
		rc(g, "y", 72, 38, 7, 10)
		rc(g, "k", 74, 41, 2, 4)
		rc(g, "#", 72, 38, 7, 1)
		if (JS.mod(f, 4) < 2):
			px(g, "w", 78, 38)
			px(g, "w", 71, 47)
	if JS.t(JS.m_has(T, "lock-oil")):
		rc(g, "o", 74, 47, 3, 3)
		rc(g, "O", 75, 50, 1, (3 + JS.mod(f, 3)))
		rc(g, "o", 74, 46, 3, 1)
	if JS.t(JS.m_has(T, "lock-tape")):
		rc(g, "g", 81, 40, 6, 7)
		rc(g, "G", 81, 40, 1, 7)
		var i_2 = 0
		while (i_2 < 6):
			px(g, "=", (81 + i_2), (41 + (JS.mod(i_2, 3) * 2)))
			i_2 += 1
	if JS.t(JS.m_has(T, "plane-good")):
		rc(g, "k", 81, 9, 1, 61)
		rc(g, "k", 33, 69, 48, 1)
		var i_3 = 0
		while (i_3 < 5):
			px(g, "e", (90 + (i_3 * 4)), (76 - JS.mod(i_3, 2)))
			i_3 += 1
	if JS.t(JS.m_has(T, "plane-rough")):
		var y_7 = 9
		while (y_7 < 70):
			rc(g, "k", (81 - JS.mod(JS.div(y_7, 6), 3)), y_7, (1 + JS.mod(JS.div(y_7, 6), 3)), 6)
			y_7 += 6
		var i_4 = 0
		while (i_4 < 12):
			px(g, "e", (84 + (i_4 * 3)), (73 + JS.mod(i_4, 3)))
			i_4 += 1
		rc(g, "e", 40, 73, 30, 1)
	if JS.t(JS.m_has(T, "plane-none")):
		rc(g, "T", 78, 64, 8, 6)
		rc(g, "h", 78, 64, 8, 1)
		rc(g, "H", 78, 69, 8, 1)
		rc(g, "k", 81, 9, 1, 55)
	if JS.t(JS.m_has(T, "door-ok")):
		disc(g, "N", 106, 24, 6)
		disc(g, "n", 106, 24, 5)
		spr(g, 103, 22, CHECK)
	if JS.t(JS.m_has(T, "door-quick")):
		disc(g, "Y", 106, 24, 6)
		disc(g, "e", 106, 24, 5)
		spr(g, 103, 22, CHECK_Y)
	if JS.t(JS.m_has(T, "door-untested")):
		disc(g, "R", 106, 24, 6)
		disc(g, "r", 106, 24, 5)
		spr(g, 104, 21, JS.m_map(QMARK, (func(r_2 = null): return JS.m_replace_all(r_2, "r", "w"))))
	if JS.t(JS.prop(o, "night")):
		rc(g, "y", 8, 8, 12, 10)
		rc(g, "e", 9, 9, 10, 8)
		rc(g, "k", 13, 6, 2, 2)
	return g

static func plytki(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	rc(g, "4", 0, 0, W, 62)
	rc(g, "6", 0, 0, 14, 62)
	var y = 0
	while (y < 62):
		rc(g, "5", 0, (y + 9), 14, 1)
		y += 10
	rc(g, "5", 13, 0, 1, 62)
	rc(g, "5", 106, 0, 22, 62)
	var y_2 = 0
	while (y_2 < 62):
		rc(g, "6", 106, (y_2 + 9), 22, 1)
		y_2 += 10
	rc(g, "6", 106, 0, 1, 62)
	rc(g, "%", 0, 62, W, 3)
	rc(g, "+", 0, 65, W, 15)
	rc(g, "G", 58, 70, 10, 3)
	rc(g, "k", 61, 71, 4, 1)
	rc(g, "#", 0, 65, W, 1)
	var X0 = 18
	var Y0 = 8
	var WW = 82
	var HH = 54
	var hasGrid = has(T, "lay-level", "lay-eye", "lay-crooked")
	if (not JS.t(hasGrid)):
		if JS.t(has(T, "base-good")):
			rc(g, "3", X0, Y0, WW, HH)
			rc(g, "2", X0, Y0, WW, 1)
			var y_3 = (Y0 + 4)
			while (y_3 < (Y0 + HH)):
				dith(g, "1", (X0 + 2), y_3, (WW - 4), 1, y_3)
				y_3 += 9
		elif JS.t(has(T, "base-quick")):
			rc(g, "G", X0, Y0, WW, HH)
			dith(g, "g", X0, Y0, WW, HH)
			var i = 0
			while (i < 14):
				px(g, "w", ((X0 + 3) + JS.mod((i * 17), (WW - 6))), ((Y0 + 2) + JS.mod((i * 11), (HH - 4))))
				i += 1
		elif JS.t(has(T, "base-none")):
			rc(g, "&", X0, Y0, WW, HH)
			dith(g, "G", X0, Y0, WW, HH, 1)
			for _it39 in [[26, 18, 10, 6], [60, 30, 12, 8], [40, 44, 9, 5], [80, 14, 10, 6]]:
				var x = JS.at(_it39, 0)
				var y_4 = JS.at(_it39, 1)
				var w = JS.at(_it39, 2)
				var h = JS.at(_it39, 3)
				rc(g, "N", x, y_4, w, h)
				dith(g, "k", x, y_4, w, h)
		else:
			rc(g, "&", X0, Y0, WW, HH)
			dith(g, "G", X0, Y0, WW, HH, 1)
			line(g, "k", 30, 12, 44, 30)
			line(g, "k", 70, 10, 62, 28)
			var i_2 = 0
			while (i_2 < 16):
				px(g, "g", ((X0 + 2) + JS.mod((i_2 * 13), (WW - 4))), ((Y0 + 2) + JS.mod((i_2 * 7), (HH - 4))))
				i_2 += 1
			rc(g, "4", 56, 8, 16, 6)
			rc(g, "4", 18, 8, 10, 4)
		if JS.t(has(T, "hydro-none")):
			line(g, "r", ((X0 + WW) - 16), (Y0 + 4), ((X0 + WW) - 6), (Y0 + 14), 2)
			line(g, "r", ((X0 + WW) - 6), (Y0 + 4), ((X0 + WW) - 16), (Y0 + 14), 2)
		if JS.t(has(T, "hydro-good")):
			rc(g, "b", X0, Y0, WW, HH)
			dith(g, "B", X0, Y0, WW, HH, 1)
			rc(g, "w", X0, Y0, 3, HH)
			rc(g, "w", ((X0 + WW) - 3), Y0, 3, HH)
			rc(g, "w", X0, ((Y0 + HH) - 3), WW, 3)
		if JS.t(has(T, "hydro-thin")):
			dith(g, "c", X0, Y0, WW, HH)
			rc(g, "c", X0, ((Y0 + HH) - 2), WW, 2)
		var gl = (1 if JS.t(has(T, "glue-comb")) else (2 if JS.t(has(T, "glue-blob")) else (3 if JS.t(has(T, "glue-sparse")) else 0)))
		if (gl == 1):
			rc(g, "g", (X0 + 6), (Y0 + 6), (WW - 12), (HH - 12))
			var y_5 = (Y0 + 6)
			while (y_5 < ((Y0 + HH) - 6)):
				rc(g, "G", (X0 + 6), y_5, (WW - 12), 1)
				y_5 += 2
			rc(g, "#", (X0 + 6), (Y0 + 6), (WW - 12), 1)
		if (gl == 2):
			rc(g, "G", (X0 + 6), (Y0 + 6), (WW - 12), (HH - 12))
			var i_3 = 0
			while (i_3 < 20):
				var x_2 = ((X0 + 8) + JS.mod((i_3 * 19), (WW - 22)))
				var y_6 = ((Y0 + 8) + JS.mod((i_3 * 13), (HH - 22)))
				rc(g, "g", x_2, y_6, 7, 4)
				px(g, "#", (x_2 + 1), y_6)
				i_3 += 1
		if (gl == 3):
			for _it40 in [[30, 16], [56, 20], [76, 36], [38, 40], [60, 50]]:
				var x_3 = JS.at(_it40, 0)
				var y_7 = JS.at(_it40, 1)
				rc(g, "g", x_3, y_7, 7, 5)
				px(g, "#", (x_3 + 1), y_7)
	else:
		var lvl = JS.m_has(T, "lay-level")
		var eye = JS.m_has(T, "lay-eye")
		rc(g, "6", X0, Y0, WW, HH)
		var r = 0
		while (r < 6):
			var c = 0
			while (c < 9):
				var x_4 = ((X0 + 1) + (c * 9))
				var y_8 = ((Y0 + 1) + (r * 9))
				var w_2 = 8
				var h_2 = 8
				if JS.t(eye):
					y_8 += ((1 if (JS.mod((c + r), 3) == 0) else 0) - (1 if (c == 4) else 0))
				if ((not JS.t(lvl)) and (not JS.t(eye))):
					x_4 += ((2 if JS.t(JS.mod(r, 2)) else (-1)) + JS.mod(((c * 3) + r), 2))
					y_8 += (JS.mod(c, 3) - 1)
					w_2 = (7 + JS.mod((c + r), 2))
					h_2 = (7 + JS.mod(((c * 2) + r), 2))
				rc(g, "+", x_4, y_8, w_2, h_2)
				rc(g, "#", x_4, y_8, w_2, 1)
				rc(g, "=", x_4, ((y_8 + h_2) - 1), w_2, 1)
				px(g, "w", (x_4 + 1), (y_8 + 1))
				c += 1
			r += 1
		var gr = ("g" if JS.t(has(T, "grout-good")) else ("g" if JS.t(has(T, "grout-fast")) else ("k" if JS.t(has(T, "grout-none")) else null)))
		if JS.t(gr):
			var c_2 = 0
			while (c_2 <= 9):
				rc(g, ("d" if (gr == "k") else "%"), (X0 + (c_2 * 9)), Y0, 1, HH)
				c_2 += 1
			var r_2 = 0
			while (r_2 <= 6):
				rc(g, ("d" if (gr == "k") else "%"), X0, (Y0 + (r_2 * 9)), WW, 1)
				r_2 += 1
			if JS.t(has(T, "grout-good")):
				dith(g, "#", X0, (Y0 + 27), WW, 1, 1)
			if JS.t(has(T, "grout-fast")):
				for _it41 in [[27, 17], [45, 35], [63, 26], [81, 44], [36, 8]]:
					var x_5 = JS.at(_it41, 0)
					var y_9 = JS.at(_it41, 1)
					line(g, "k", ((X0 + x_5) - 18), y_9, ((X0 + x_5) - 15), (y_9 + 3))
					px(g, "k", ((X0 + x_5) - 14), (y_9 + 4))
		else:
			var c_3 = 0
			while (c_3 <= 9):
				rc(g, "6", (X0 + (c_3 * 9)), Y0, 1, HH)
				c_3 += 1
	if JS.t(JS.m_has(T, "sil-good")):
		rc(g, "w", (X0 - 2), Y0, 2, HH)
		rc(g, "w", X0, (Y0 + HH), WW, 2)
		rc(g, "#", (X0 - 2), Y0, 1, HH)
		disc(g, "N", 110, 20, 5)
		disc(g, "n", 110, 20, 4)
		spr(g, 107, 18, CHECK)
		var i_4 = 0
		while (i_4 < 4):
			px(g, "a", (24 + (i_4 * 16)), (66 + JS.mod(f, 2)))
			i_4 += 1
	if JS.t(JS.m_has(T, "sil-quick")):
		rc(g, "w", (X0 - 2), Y0, 2, HH)
		rc(g, "w", X0, (Y0 + HH), WW, 2)
		disc(g, "Y", 110, 20, 5)
		disc(g, "e", 110, 20, 4)
		spr(g, 107, 18, CHECK_Y)
	if JS.t(JS.m_has(T, "sil-none")):
		rc(g, "k", (X0 - 2), Y0, 2, HH)
		rc(g, "k", X0, (Y0 + HH), WW, 2)
		disc(g, "R", 110, 20, 5)
		disc(g, "r", 110, 20, 4)
		spr(g, 108, 17, JS.m_map(QMARK, (func(r_3 = null): return JS.m_replace_all(r_3, "r", "w"))))
	rc(g, "k", 104, 56, 14, 14)
	rc(g, "b", 105, 57, 12, 12)
	rc(g, "B", 105, 67, 12, 2)
	rc(g, "g", 106, 58, 10, 3)
	rc(g, "G", 108, 52, 3, 5)
	if JS.t(JS.prop(o, "night")):
		rc(g, "y", 8, 70, 8, 6)
	return g

static func grzejnik(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	wallpaper(g, 64, ["2", "3", "1"])
	skirting(g, 64, "3")
	woodFloor(g, 68)
	rc(g, "&", 8, 6, 34, 40)
	rc(g, "+", 9, 7, 32, 38)
	rc(g, "^", 11, 9, 28, 34)
	dith(g, "~", 11, 9, 28, 14)
	rc(g, "+", 24, 9, 2, 34)
	rc(g, "+", 11, 24, 28, 2)
	rc(g, "#", 7, 46, 36, 3)
	for _it42 in [[14, 12], [30, 16], [18, 30], [33, 34], [13, 38]]:
		var x = JS.at(_it42, 0)
		var y = JS.at(_it42, 1)
		px(g, "w", x, y)
		px(g, "w", (x + 1), y)
		px(g, "w", x, (y + 1))
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 11, 9, 28, 34, f)
		rc(g, "+", 24, 9, 2, 34)
		rc(g, "+", 11, 24, 28, 2)
	var warm = has(T, "heat-ok", "heat-quick")
	rc(g, "G", 22, 52, 62, 2)
	rc(g, "G", 22, 70, 62, 1)
	var i = 0
	while (i < 12):
		var x_2 = (24 + (i * 5))
		rc(g, "k", x_2, 30, 5, 36)
		rc(g, ("o" if JS.t(warm) else "+"), (x_2 + 1), 31, 3, 34)
		rc(g, ("O" if JS.t(warm) else "="), (x_2 + 3), 31, 1, 34)
		rc(g, "#", (x_2 + 1), 31, 1, 34)
		i += 1
	rc(g, "k", 22, 29, 62, 2)
	rc(g, "=", 22, 30, 62, 1)
	rc(g, "k", 22, 65, 62, 2)
	if JS.t(warm):
		var i_2 = 0
		while (i_2 < 6):
			var x_3 = (28 + (i_2 * 9))
			var y_2 = 0
			while (y_2 < 8):
				px(g, ("o" if JS.t(JS.mod(y_2, 2)) else "e"), (x_3 + JS.mod(((y_2 + f) + i_2), 3)), ((22 - (y_2 * 3)) + 8))
				y_2 += 1
			i_2 += 1
	else:
		var i_3 = 0
		while (i_3 < 12):
			px(g, "c", (25 + (i_3 * 5)), 32)
			px(g, "c", (27 + (i_3 * 5)), 34)
			i_3 += 1
		rc(g, "c", 24, 30, 60, 1)
		for _it43 in [[40, 22], [60, 20], [74, 24]]:
			var x_4 = JS.at(_it43, 0)
			var y_3 = JS.at(_it43, 1)
			px(g, "c", x_4, y_3)
			px(g, "c", (x_4 - 1), (y_3 + 1))
			px(g, "c", (x_4 + 1), (y_3 + 1))
			px(g, "c", x_4, (y_3 + 2))
			if JS.t(JS.mod(f, 2)):
				px(g, "w", x_4, (y_3 + 1))
	rc(g, "G", 86, 56, 10, 10)
	rc(g, "g", 87, 57, 8, 8)
	rc(g, "G", 90, 66, 4, 8)
	rc(g, "r", 89, 44, 8, 12)
	rc(g, "R", 89, 54, 8, 2)
	rc(g, "w", 90, 46, 1, 6)
	rc(g, "k", 104, 12, 8, 22)
	rc(g, "+", 105, 13, 6, 20)
	rc(g, ("r" if JS.t(warm) else "b"), 107, (16 if JS.t(warm) else 26), 2, (16 if JS.t(warm) else 6))
	disc(g, ("r" if JS.t(warm) else "b"), 108, 32, 2)
	rc(g, "b", 98, 70, 14, 8)
	rc(g, "B", 98, 76, 14, 2)
	rc(g, "c", 99, 70, 12, 1)
	if JS.t(JS.m_has(T, "heat-diag")):
		disc(g, "k", 100, 50, 7)
		disc(g, "+", 100, 50, 6)
		line(g, "r", 100, 50, 104, 46)
		rc(g, "n", 95, 52, 3, 1)
		rc(g, "n", 103, 52, 3, 1)
		rc(g, "k", 99, 57, 3, 4)
	if JS.t(JS.m_has(T, "heat-touch")):
		rc(g, "s", 50, 48, 7, 5)
		rc(g, "S", 50, 52, 7, 1)
		var i_4 = 0
		while (i_4 < 4):
			rc(g, "s", (50 + (i_4 * 2)), 45, 1, 3)
			i_4 += 1
		px(g, "w", 60, 44)
		px(g, "c", 62, 46)
	if JS.t(JS.m_has(T, "heat-max")):
		rc(g, "R", 86, 36, 20, 6)
		rc(g, "r", 87, 37, 18, 4)
		var i_5 = 0
		while (i_5 < 5):
			rc(g, "y", (89 + (i_5 * 3)), 38, 2, 2)
			i_5 += 1
		rc(g, "k", 89, 44, 8, 1)
	if JS.t(JS.m_has(T, "valves-off")):
		disc(g, "N", 91, 61, 4)
		disc(g, "n", 91, 61, 3)
		rc(g, "n", 89, 61, 1, 1)
		disc(g, "N", 22, 62, 4)
		disc(g, "n", 22, 62, 3)
		spr(g, 19, 59, CHECK)
	if JS.t(JS.m_has(T, "valve-one")):
		disc(g, "N", 91, 61, 4)
		disc(g, "n", 91, 61, 3)
		disc(g, "Y", 22, 62, 4)
		disc(g, "e", 22, 62, 3)
		rc(g, "a", 21, (66 + (JS.mod(f, 3) * 3)), 2, 3)
	if JS.t(JS.m_has(T, "valve-none")):
		rc(g, "a", 8, 72, 100, 6)
		dith(g, "A", 10, 74, 96, 3, f)
		var x_5 = JS.mod((f * 5), 12)
		while (x_5 < 100):
			rc(g, "#", (10 + x_5), 73, 4, 1)
			x_5 += 12
		rc(g, "a", 90, 66, 2, 6)
	if JS.t(JS.m_has(T, "valve-new")):
		rc(g, "o", 86, 56, 10, 10)
		rc(g, "e", 87, 57, 8, 3)
		rc(g, "O", 87, 64, 8, 1)
		rc(g, "n", 96, 58, 2, 2)
	if JS.t(JS.m_has(T, "valve-clean")):
		rc(g, "G", 85, 55, 12, 3)
		rc(g, "d", 85, 56, 12, 1)
		var i_6 = 0
		while (i_6 < 12):
			px(g, "=", (85 + i_6), (55 + JS.mod((i_6 * 2), 3)))
			i_6 += 1
	if JS.t(JS.m_has(T, "valve-hit")):
		rc(g, "k", 98, 52, 4, 10)
		rc(g, "G", 94, 50, 10, 4)
		line(g, "k", 88, 57, 92, 64)
		line(g, "k", 92, 58, 94, 62)
		px(g, "y", 97, 56)
		px(g, "y", 99, (64 + JS.mod(f, 2)))
	if JS.t(JS.m_has(T, "fill-slow")):
		disc(g, "k", 76, 18, 8)
		disc(g, "+", 76, 18, 7)
		line(g, "n", 76, 18, 80, 14)
		rc(g, "n", 70, 22, 12, 1)
	if JS.t(JS.m_has(T, "fill-fast")):
		disc(g, "k", 76, 18, 8)
		disc(g, "+", 76, 18, 7)
		line(g, "y", 76, 18, 82, 18)
		rc(g, "y", 70, 22, 12, 1)
		var i_7 = 0
		while (i_7 < 3):
			px(g, "w", (92 + (i_7 * 2)), (54 - JS.mod(((f * 2) + i_7), 5)))
			i_7 += 1
	if JS.t(JS.m_has(T, "fill-wild")):
		disc(g, "k", 76, 18, 8)
		disc(g, "w", 76, 18, 7)
		line(g, "r", 76, 18, 82, 12)
		rc(g, "r", 70, 22, 12, 1)
		var i_8 = 0
		while (i_8 < 5):
			rc(g, "a", (96 + i_8), (62 - (i_8 * 2)), 1, (2 + JS.mod(f, 2)))
			i_8 += 1
		rc(g, "a", 96, 70, 6, 8)
	if JS.t(JS.m_has(T, "heat-ok")):
		disc(g, "N", 108, 52, 6)
		disc(g, "n", 108, 52, 5)
		spr(g, 105, 50, CHECK)
	if JS.t(JS.m_has(T, "heat-quick")):
		disc(g, "Y", 108, 52, 6)
		disc(g, "e", 108, 52, 5)
		spr(g, 105, 50, CHECK_Y)
	if JS.t(JS.m_has(T, "heat-none")):
		disc(g, "R", 108, 52, 6)
		disc(g, "r", 108, 52, 5)
		spr(g, 106, 49, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "w"))))
	return g

static func okno(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	wallpaper(g, 66, ["1", "2", "3"])
	skirting(g, 66, "3")
	woodFloor(g, 70)
	var drafty = ((not JS.t(has(T, "wseal-new", "wseal-patch", "wseal-foam", "adjust-good"))) if JS.t(JS.m_has(T, "broken")) else JS.m_has(T, "broken"))
	rc(g, "&", 34, 4, 60, 54)
	rc(g, "+", 35, 5, 58, 52)
	rc(g, "^", 38, 8, 25, 46)
	rc(g, "^", 66, 8, 25, 46)
	dith(g, "~", 38, 8, 25, 18)
	dith(g, "~", 66, 8, 25, 18)
	for _it44 in [[42, 14], [54, 30], [72, 20], [84, 38], [46, 46]]:
		var x = JS.at(_it44, 0)
		var y = JS.at(_it44, 1)
		px(g, "w", x, y)
		px(g, "w", (x + 1), y)
		px(g, "w", x, (y + 1))
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 38, 8, 25, 46, f)
		nightGlass(g, 66, 8, 25, 46, f)
	rc(g, "+", 63, 5, 3, 52)
	rc(g, "G", 61, 28, 2, 6)
	rc(g, "g", 66, 28, 2, 6)
	rc(g, "#", 30, 58, 68, 4)
	rc(g, "=", 30, 61, 68, 1)
	rc(g, "%", 32, 62, 64, 1)
	var sway = (JS.at([0, 1, 2, 1], JS.mod(f, 4)) if JS.t(drafty) else 0)
	for _it45 in [[26, (-1)], [92, 1]]:
		var x0 = JS.at(_it45, 0)
		var dir = JS.at(_it45, 1)
		var y_2 = 2
		while (y_2 < 64):
			var w = (7 + (1 if (JS.mod(y_2, 4) == 0) else 0))
			var off = (JS.round((sin((JS.div(y_2, 9) + ((f * 0.9) if JS.t(drafty) else 0))) * (1.5 if JS.t(drafty) else 0.4))) + (sway * ((dir * (-1)) if (y_2 > 30) else 0)))
			rc(g, ("p" if JS.t(JS.mod(y_2, 3)) else "m"), (x0 + off), y_2, w, 1)
			y_2 += 1
		rc(g, "P", x0, 2, 8, 1)
	rc(g, "P", 20, 0, 90, 2)
	if JS.t(drafty):
		var i = 0
		while (i < 4):
			var x_2 = ((40 + (i * 14)) + JS.mod((f * 3), 8))
			var y_3 = (50 - JS.mod(((f * 5) + (i * 6)), 24))
			rc(g, "c", x_2, y_3, 3, 1)
			rc(g, "w", (x_2 + 3), y_3, 1, 1)
			i += 1
	if JS.t(JS.m_has(T, "wdiag-good")):
		rc(g, "w", 40, 54, 3, 6)
		rc(g, "y", 41, (51 + JS.mod(f, 2)), 1, 3)
		px(g, "e", 42, 51)
		rc(g, "o", 42, 52, (1 + JS.mod(f, 2)), 1)
		rc(g, "k", 38, 60, 8, 2)
	if JS.t(JS.m_has(T, "wdiag-hand")):
		rc(g, "s", 80, 44, 7, 5)
		rc(g, "S", 80, 48, 7, 1)
		var i_2 = 0
		while (i_2 < 4):
			rc(g, "s", (80 + (i_2 * 2)), 41, 1, 3)
			i_2 += 1
		spr(g, 90, 38, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "y"))))
	if JS.t(JS.m_has(T, "wdiag-tape")):
		for _it46 in [[34, 28, 60, 2], [63, 4, 3, 54], [34, 54, 60, 2]]:
			var x_3 = JS.at(_it46, 0)
			var y_4 = JS.at(_it46, 1)
			var w_2 = JS.at(_it46, 2)
			var h = JS.at(_it46, 3)
			rc(g, "g", x_3, y_4, w_2, h)
			dith(g, "=", x_3, y_4, w_2, h)
	if JS.t(JS.m_has(T, "adjust-good")):
		for y_5 in [14, 44]:
			disc(g, "N", 34, y_5, 3)
			disc(g, "n", 34, y_5, 2)
		disc(g, "N", 64, 31, 3)
		disc(g, "n", 64, 31, 2)
		spr(g, 100, 8, CHECK)
	if JS.t(JS.m_has(T, "adjust-quick")):
		for y_6 in [14, 44]:
			disc(g, "Y", 34, y_6, 3)
			disc(g, "e", 34, y_6, 2)
		spr(g, 100, 8, CHECK_Y)
	if JS.t(JS.m_has(T, "adjust-none")):
		for y_7 in [14, 44]:
			disc(g, "R", 34, y_7, 3)
			disc(g, "r", 34, y_7, 2)
		spr(g, 99, 6, JS.m_map(QMARK, (func(r_2 = null): return JS.m_replace_all(r_2, "r", "w"))))
	if JS.t(JS.m_has(T, "wseal-new")):
		for _it47 in [[37, 7, 27, 1], [37, 54, 27, 1], [37, 7, 1, 47], [65, 7, 27, 1], [65, 54, 27, 1], [91, 7, 1, 47]]:
			var x_4 = JS.at(_it47, 0)
			var y_8 = JS.at(_it47, 1)
			var w_3 = JS.at(_it47, 2)
			var h_2 = JS.at(_it47, 3)
			rc(g, "k", x_4, y_8, w_3, h_2)
		rc(g, "G", 38, 55, 25, 1)
	if JS.t(JS.m_has(T, "wseal-patch")):
		for _it48 in [[37, 7, 12, 1], [58, 54, 6, 1], [37, 30, 1, 12], [91, 12, 1, 16], [70, 7, 10, 1]]:
			var x_5 = JS.at(_it48, 0)
			var y_9 = JS.at(_it48, 1)
			var w_4 = JS.at(_it48, 2)
			var h_3 = JS.at(_it48, 3)
			rc(g, "k", x_5, y_9, w_4, h_3)
		for _it49 in [[50, 8], [60, 30], [88, 54]]:
			var x_6 = JS.at(_it49, 0)
			var y_10 = JS.at(_it49, 1)
			rc(g, "G", x_6, y_10, 4, 2)
		rc(g, "g", 52, 7, 5, 1)
	if JS.t(JS.m_has(T, "wseal-foam")):
		for _it50 in [[36, 6, 22, 3], [60, 52, 18, 4], [90, 10, 3, 24], [37, 30, 3, 16], [74, 6, 14, 3]]:
			var x_7 = JS.at(_it50, 0)
			var y_11 = JS.at(_it50, 1)
			var w_5 = JS.at(_it50, 2)
			var h_4 = JS.at(_it50, 3)
			rc(g, "e", x_7, y_11, w_5, h_4)
			dith(g, "y", x_7, y_11, w_5, h_4)
			px(g, "w", x_7, y_11)
	if JS.t(JS.m_has(T, "sill-good")):
		rc(g, "w", 30, 57, 68, 2)
		rc(g, "#", 30, 56, 68, 1)
		rc(g, "=", 30, 62, 68, 1)
		rc(g, "N", 100, 54, 6, 6)
		rc(g, "n", 101, 55, 4, 4)
	if JS.t(JS.m_has(T, "sill-silicone")):
		rc(g, "w", 32, 57, 64, 2)
		rc(g, "a", 44, 58, 30, 3)
		dith(g, "#", (46 + (JS.mod(f, 2) * 2)), 58, 12, 1)
		rc(g, "A", 56, 61, 14, 1)
	if JS.t(JS.m_has(T, "sill-none")):
		rc(g, "k", 31, 59, 66, 2)
		dith(g, "d", 31, 58, 66, 3)
		for x_8 in [40, 62, 84]:
			px(g, "c", (x_8 + JS.mod(f, 2)), 61)
	if JS.t(JS.m_has(T, "wtest-ok")):
		rc(g, "w", 100, 40, 3, 6)
		rc(g, "y", 101, 36, 1, 4)
		px(g, "e", 101, 35)
		rc(g, "o", 101, 37, 1, 1)
		disc(g, "N", 110, 20, 5)
		disc(g, "n", 110, 20, 4)
		spr(g, 107, 18, CHECK)
	if JS.t(JS.m_has(T, "wtest-quick")):
		disc(g, "Y", 110, 20, 5)
		disc(g, "e", 110, 20, 4)
		spr(g, 107, 18, CHECK_Y)
	if JS.t(JS.m_has(T, "wtest-none")):
		disc(g, "R", 110, 20, 5)
		disc(g, "r", 110, 20, 4)
		spr(g, 108, 17, JS.m_map(QMARK, (func(r_3 = null): return JS.m_replace_all(r_3, "r", "w"))))
	return g

static func malowanie(T = null, f = null, o = null):
	o = (o if JS.t(o) else {})
	var g = G()
	var c1 = has(T, "coat1-even", "coat1-streak", "coat1-thin")
	var c2 = has(T, "coat2-good", "coat2-spots", "coat2-skip")
	var paint = (c1 if JS.t(c1) else c2)
	var base = ("+" if JS.t(has(T, "primer-good")) else "2")
	rc(g, base, 0, 0, W, 64)
	if JS.t(JS.m_has(T, "primer-quick")):
		rc(g, "2", 0, 0, W, 64)
		var i = 0
		while (i < 18):
			rc(g, "+", JS.mod((i * 29), 110), (4 + JS.mod((i * 17), 50)), (12 + (JS.mod(i, 4) * 3)), (6 + (JS.mod(i, 3) * 3)))
			i += 1
	if JS.t(JS.m_has(T, "primer-none")):
		rc(g, "2", 0, 0, W, 64)
		for _it51 in [[14, 10], [40, 30], [76, 14], [96, 44], [58, 48]]:
			var x = JS.at(_it51, 0)
			var y = JS.at(_it51, 1)
			rc(g, "3", x, y, 9, 6)
			line(g, "k", x, (y + 6), (x + 9), (y + 6))
			px(g, "1", (x + 2), ((y + 6) + JS.mod(f, 2)))
	if JS.t(paint):
		var col = ("b" if (JS.t(c2) and (not JS.t(has(T, "coat2-skip")))) else "c")
		rc(g, col, 0, 0, W, 64)
		if (JS.t(JS.m_has(T, "coat1-even")) or JS.t(JS.m_has(T, "coat2-good"))):
			dith(g, "~", 0, 0, W, 64)
			rc(g, "c", 0, 0, W, 3)
		if JS.t(JS.m_has(T, "coat1-streak")):
			var x_2 = 6
			while (x_2 < W):
				rc(g, "b", x_2, 0, 2, 64)
				rc(g, "2", (x_2 + 5), (6 + JS.mod(x_2, 20)), 1, 12)
				px(g, "a", (x_2 + 5), ((20 + JS.mod(x_2, 20)) + JS.mod(f, 2)))
				x_2 += 11
		if JS.t(JS.m_has(T, "coat1-thin")):
			dith(g, "2", 0, 0, W, 64)
			dith(g, "3", 0, 0, W, 64, 1)
		if JS.t(JS.m_has(T, "coat2-spots")):
			for _it52 in [[10, 8, 18, 10], [50, 26, 16, 12], [88, 10, 20, 9], [30, 44, 14, 9]]:
				var x_3 = JS.at(_it52, 0)
				var y_2 = JS.at(_it52, 1)
				var w = JS.at(_it52, 2)
				var h = JS.at(_it52, 3)
				rc(g, "B", x_3, y_2, w, h)
		if JS.t(JS.m_has(T, "coat2-skip")):
			for _it53 in [[10, 12, 18, 14], [64, 20, 22, 16], [96, 40, 18, 12]]:
				var x_4 = JS.at(_it53, 0)
				var y_3 = JS.at(_it53, 1)
				var w_2 = JS.at(_it53, 2)
				var h_2 = JS.at(_it53, 3)
				rc(g, "2", x_4, y_3, w_2, h_2)
				dith(g, "3", x_4, y_3, w_2, h_2)
	if ((not JS.t(paint)) and (not JS.t(JS.m_has(T, "primer-good")))):
		var x_5 = 3
		while (x_5 < W):
			rc(g, "3", x_5, 0, 1, 64)
			x_5 += 8
		line(g, "k", 90, 6, 100, 22)
		line(g, "k", 100, 22, 96, 34)
		line(g, "k", 12, 40, 22, 50)
	if JS.t(JS.m_has(T, "wprep-good")):
		for _it54 in [[90, 8], [12, 40]]:
			var x_6 = JS.at(_it54, 0)
			var y_4 = JS.at(_it54, 1)
			rc(g, "w", x_6, y_4, 14, 16)
			dith(g, "1", x_6, y_4, 14, 16)
	if JS.t(JS.m_has(T, "wprep-quick")):
		for _it55 in [[90, 8]]:
			var x_7 = JS.at(_it55, 0)
			var y_5 = JS.at(_it55, 1)
			rc(g, "w", x_7, y_5, 12, 14)
		for _it56 in [[14, 40, 24, 50], [70, 20, 76, 30]]:
			var x1 = JS.at(_it56, 0)
			var y1 = JS.at(_it56, 1)
			var x2 = JS.at(_it56, 2)
			var y2 = JS.at(_it56, 3)
			line(g, "k", x1, y1, x2, y2)
	if JS.t(JS.m_has(T, "wprep-none")):
		rc(g, "3", 60, 6, 40, 36)
		dith(g, "T", 60, 6, 40, 36)
		line(g, "k", 70, 8, 80, 30)
		line(g, "k", 90, 12, 84, 36)
		for _it57 in [[66, 14], [92, 30]]:
			var x_8 = JS.at(_it57, 0)
			var y_6 = JS.at(_it57, 1)
			rc(g, "T", x_8, y_6, 6, 5)
	rc(g, "&", 4, 8, 30, 36)
	rc(g, "+", 5, 9, 28, 34)
	rc(g, "^", 7, 11, 24, 30)
	dith(g, "~", 7, 11, 24, 12)
	rc(g, "+", 18, 11, 2, 30)
	if JS.t(JS.prop(o, "night")):
		nightGlass(g, 7, 11, 24, 30, f)
		rc(g, "+", 18, 11, 2, 30)
	rc(g, "#", 3, 44, 32, 3)
	skirting(g, 64, "3")
	woodFloor(g, 68)
	if JS.t(JS.m_has(T, "mask-good")):
		rc(g, "o", 0, 63, W, 1)
		rc(g, "o", 3, 8, 32, 1)
		rc(g, "o", 3, 47, 32, 1)
		rc(g, "o", 3, 8, 1, 39)
		rc(g, "o", 35, 8, 1, 39)
		dith(g, "w", 0, 68, W, 12, JS.mod(f, 2))
		rc(g, "w", 0, 68, W, 1)
	if JS.t(JS.m_has(T, "mask-quick")):
		for _it58 in [[2, 70, 30, 8], [40, 72, 22, 6], [74, 71, 30, 7]]:
			var x_9 = JS.at(_it58, 0)
			var y_7 = JS.at(_it58, 1)
			var w_3 = JS.at(_it58, 2)
			var h_3 = JS.at(_it58, 3)
			rc(g, "=", x_9, y_7, w_3, h_3)
			rc(g, "g", x_9, y_7, w_3, 1)
			var i_2 = 2
			while (i_2 < h_3):
				dith(g, "G", (x_9 + 2), (y_7 + i_2), (w_3 - 4), 1)
				i_2 += 3
	if JS.t(JS.m_has(T, "mask-none")):
		for _it59 in [[18, 70], [50, 74], [86, 72], [100, 66], [32, 76], [70, 70]]:
			var x_10 = JS.at(_it59, 0)
			var y_8 = JS.at(_it59, 1)
			rc(g, "c", x_10, y_8, (4 + JS.mod(x_10, 4)), 2)
			px(g, "c", (x_10 + 2), (y_8 + 2))
		rc(g, "c", 3, 62, 30, 2)
	if JS.t(JS.m_has(T, "clean-good")):
		rc(g, "w", 0, 63, W, 1)
		disc(g, "N", 108, 22, 5)
		disc(g, "n", 108, 22, 4)
		spr(g, 105, 20, CHECK)
	if JS.t(JS.m_has(T, "clean-quick")):
		for x_11 in [6, 22, 40, 70, 96]:
			rc(g, "c", x_11, 63, 6, 1)
			px(g, "c", (x_11 + 2), 62)
			px(g, "b", (x_11 + 4), 61)
		disc(g, "Y", 108, 22, 5)
		disc(g, "e", 108, 22, 4)
		spr(g, 105, 20, CHECK_Y)
	if JS.t(JS.m_has(T, "clean-none")):
		rc(g, "o", 0, 63, W, 1)
		var i_3 = 0
		while (i_3 < 5):
			rc(g, "o", (3 + (i_3 * 22)), (62 - (JS.mod(i_3, 2) * 2)), 10, 2)
			i_3 += 1
		rc(g, "w", 0, 68, 40, 12)
		dith(g, "=", 0, 68, 40, 12)
		disc(g, "R", 108, 22, 5)
		disc(g, "r", 108, 22, 4)
		spr(g, 106, 19, JS.m_map(QMARK, (func(r = null): return JS.m_replace_all(r, "r", "w"))))
	rc(g, "k", 90, 68, 20, 12)
	rc(g, "b", 91, 69, 18, 10)
	rc(g, "B", 91, 77, 18, 2)
	rc(g, "c", 92, 69, 16, 2)
	rc(g, "G", 104, 56, 2, 14)
	rc(g, "T", 100, 52, 12, 5)
	rc(g, "c", 101, 53, 10, 3)
	return g

static func genericScene(id = null):
	var job_ = JS.at(JS.prop(GEN, "JOBS"), id)
	var meta = (JS.at(JS.prop(GEN, "META"), id) if JS.t(JS.at(JS.prop(GEN, "META"), id)) else {})
	var q = {}
	var _ix60 = 0
	for st in JS.prop(job_, "steps"):
		var i = _ix60
		for o in JS.prop(st, "options"):
			q[JS.prop(o, "fx")] = [i, JS.prop(o, "id")]
		_ix60 += 1
	var _fn62 = func(T = null, f = null, o_2 = null):
		o_2 = (o_2 if JS.t(o_2) else {})
		var g = G()
		var tlo = (JS.prop(meta, "tlo") if JS.t(JS.prop(meta, "tlo")) else "pokoj")
		if (tlo == "lazienka"):
			tiledWall(g, 58)
			rc(g, "6", 0, 58, W, 22)
			var y = 60
			while (y < H):
				var x = 0
				while (x < W):
					if (JS.mod(((int(x) >> int(3)) + (int((y - 60)) >> int(3))), 2) == 0):
						rc(g, "5", x, y, 8, 8)
					x += 8
				y += 8
			rc(g, "&", 0, 58, W, 2)
		elif (tlo == "kuchnia"):
			tiledWall(g, 34)
			rc(g, "1", 0, 34, W, 28)
			dith(g, "2", 0, 34, W, 28, 1)
			skirting(g, 58, "3")
			woodFloor(g, 62)
		elif (tlo == "korytarz"):
			wallpaper(g, 60, ["4", "5", "4"])
			rc(g, "6", 0, 40, W, 2)
			skirting(g, 60, "6")
			var y_2 = 62
			while (y_2 < H):
				var x_2 = 0
				while (x_2 < W):
					rc(g, ("3" if JS.t((int((JS.div(x_2, 12) + JS.div((y_2 - 62), 6))) & int(1))) else "2"), x_2, y_2, 12, 6)
					x_2 += 12
				y_2 += 6
		elif (tlo == "piwnica"):
			rc(g, "G", 0, 0, W, 62)
			var y_3 = 0
			while (y_3 < 62):
				var x_3 = ((int(JS.div(y_3, 6)) & int(1)) * 8)
				while (x_3 < W):
					rc(g, "d", x_3, y_3, 15, 5)
					dith(g, "&", x_3, (y_3 + 3), 15, 2)
					x_3 += 16
				y_3 += 6
			rc(g, "%", 0, 62, W, 18)
			dith(g, "G", 0, 62, W, 18, 1)
			rc(g, "k", 0, 62, W, 1)
		else:
			wallpaper(g, 64, ["2", "3", "1"])
			skirting(g, 64, "3")
			woodFloor(g, 68)
		if (tlo == "piwnica"):
			rc(g, "k", 6, 8, 20, 8)
			rc(g, "^", 7, 9, 18, 6)
			dith(g, "~", 7, 9, 18, 3)
			if JS.t(JS.prop(o_2, "night")):
				rc(g, "B", 7, 9, 18, 6)
			px(g, "e", 64, 2)
			rc(g, "k", 64, 0, 1, 2)
		elif (tlo == "korytarz"):
			rc(g, "&", 100, 8, 20, 24)
			rc(g, "+", 101, 9, 18, 22)
			rc(g, "e", 103, 11, 14, 8)
			rc(g, "T", 103, 21, 14, 8)
			px(g, "y", 112, 15)
		else:
			rc(g, "&", 6, 6, 22, 24)
			rc(g, "+", 7, 7, 20, 22)
			rc(g, "^", 9, 9, 16, 18)
			dith(g, "~", 9, 9, 16, 6)
			rc(g, "+", 16, 9, 2, 18)
			if JS.t(JS.prop(o_2, "night")):
				nightGlass(g, 9, 9, 16, 18, f)
				rc(g, "+", 16, 9, 2, 18)
		var marks = {}
		for t in T:
			if JS.t(JS.at(q, t)):
				marks[JS.at(JS.at(q, t), 0)] = JS.at(JS.at(q, t), 1)
		var done = JS.len(JS.obj_keys(marks))
		var good = (JS.m_every(JS.obj_values(marks), (func(x_4 = null): return (x_4 == "dobrze"))) if JS.t((done == JS.len(JS.prop(job_, "steps")))) else (done == JS.len(JS.prop(job_, "steps"))))
		var ob = (JS.prop(meta, "obiekt") if JS.t(JS.prop(meta, "obiekt")) else "panel")
		var X = 40
		var Y = 18
		if (ob == "rura"):
			rc(g, "g", (X + 8), Y, 6, 22)
			rc(g, "g", (X + 8), (Y + 18), 36, 6)
			rc(g, "g", (X + 38), (Y + 8), 6, 16)
			rc(g, "#", (X + 8), Y, 1, 22)
			rc(g, "y", (X + 6), (Y + 14), 10, 3)
			rc(g, "y", (X + 36), (Y + 4), 10, 3)
		elif (ob == "drzwi"):
			rc(g, "8", (X + 6), (Y - 8), 40, 52)
			rc(g, "t", (X + 8), (Y - 6), 36, 48)
			rc(g, "y", (X + 38), (Y + 16), 5, 4)
		elif (ob == "okno"):
			rc(g, "&", X, (Y - 4), 52, 40)
			rc(g, "+", (X + 2), (Y - 2), 48, 36)
			rc(g, "^", (X + 4), Y, 20, 32)
			rc(g, "^", (X + 28), Y, 20, 32)
		elif (ob == "muszla"):
			rc(g, "k", (X + 11), (Y - 8), 30, 16)
			rc(g, "#", (X + 12), (Y - 7), 28, 14)
			rc(g, "=", (X + 12), (Y + 5), 28, 2)
			rc(g, "y", (X + 24), (Y - 10), 4, 3)
			rc(g, "k", (X + 14), (Y + 8), 24, 12)
			rc(g, "#", (X + 15), (Y + 9), 22, 10)
			rc(g, "%", (X + 15), (Y + 17), 22, 2)
			rc(g, "k", (X + 18), (Y + 20), 16, 12)
			rc(g, "#", (X + 19), (Y + 21), 14, 10)
		elif (ob == "lodowka"):
			rc(g, "k", (X + 8), (Y - 14), 34, 56)
			rc(g, "#", (X + 9), (Y - 13), 32, 54)
			rc(g, "%", (X + 9), (Y + 12), 32, 1)
			rc(g, "G", (X + 35), (Y - 8), 2, 14)
			rc(g, "G", (X + 35), (Y + 16), 2, 18)
			rc(g, "a", (X + 14), (Y - 6), 5, 4)
			rc(g, "m", (X + 22), (Y - 2), 4, 4)
			if (JS.mod(f, 4) < 2):
				rc(g, "a", (X + 12), (Y + 14), 4, 3)
		elif (ob == "zamek"):
			rc(g, "8", (X + 6), (Y - 12), 40, 56)
			rc(g, "t", (X + 8), (Y - 10), 36, 52)
			rc(g, "T", (X + 10), (Y - 6), 14, 18)
			rc(g, "T", (X + 28), (Y - 6), 14, 18)
			rc(g, "k", (X + 30), (Y + 16), 12, 18)
			rc(g, "y", (X + 31), (Y + 17), 10, 16)
			rc(g, "Y", (X + 31), (Y + 17), 1, 16)
			rc(g, "k", (X + 35), (Y + 21), 2, 6)
			rc(g, "e", (X + 34), (Y + 20), 4, 1)
		elif (ob == "lampa"):
			rc(g, "k", (X + 25), (Y - 20), 2, 18)
			line(g, "k", (X + 14), (Y + 4), (X + 38), (Y + 4), 1)
			rc(g, "k", (X + 12), (Y + 1), 28, 4)
			rc(g, "Y", (X + 13), (Y + 2), 26, 2)
			rc(g, "y", (X + 14), (Y + 2), 24, 1)
			rc(g, "k", (X + 20), (Y + 5), 12, 6)
			if ((not JS.t(done)) or (JS.mod(f, 3) != 0)):
				rc(g, "e", (X + 21), (Y + 6), 10, 4)
				dith(g, "e", (X + 14), (Y + 11), 24, 14, f)
		elif (ob == "rolety"):
			rc(g, "&", X, (Y - 6), 52, 46)
			rc(g, "+", (X + 2), (Y - 4), 48, 42)
			rc(g, "^", (X + 4), (Y - 2), 44, 38)
			var dn = (4 if JS.t(done) else 2)
			var i_2 = 0
			while (i_2 < (5 + dn)):
				rc(g, "T", (X + 4), ((Y - 2) + (i_2 * 3)), 44, 2)
				rc(g, "t", (X + 4), ((Y - 2) + (i_2 * 3)), 44, 1)
				i_2 += 1
			rc(g, "k", (X + 2), (Y - 8), 48, 4)
			rc(g, "G", (X + 3), (Y - 7), 46, 2)
		elif (ob == "skrzynka"):
			rc(g, "k", (X + 2), (Y - 8), 48, 44)
			rc(g, "G", (X + 3), (Y - 7), 46, 42)
			rc(g, "d", (X + 6), (Y - 4), 40, 36)
			var r = 0
			while (r < 3):
				var c = 0
				while (c < 6):
					rc(g, "k", ((X + 8) + (c * 6)), ((Y - 1) + (r * 11)), 5, 8)
					rc(g, ("r" if ((JS.mod(((r + c) + f), 5) == 0) and (not JS.t(done))) else "w"), ((X + 9) + (c * 6)), ((Y + (r * 11)) + JS.mod((c + r), 2)), 3, 3)
					c += 1
				r += 1
			if (not JS.t(done)):
				px(g, "e", (X + 22), ((Y - 6) + JS.mod(f, 2)))
				px(g, "y", (X + 30), (Y - 5))
		elif (ob == "bojler"):
			rc(g, "k", (X + 12), (Y - 14), 28, 52)
			rc(g, "g", (X + 13), (Y - 13), 26, 50)
			rc(g, "#", (X + 14), (Y - 12), 4, 48)
			rc(g, "k", (X + 22), (Y - 6), 10, 8)
			rc(g, "n", (X + 23), (Y - 5), 8, 6)
			rc(g, "g", (X + 16), (Y - 18), 6, 4)
			rc(g, "g", (X + 30), (Y - 18), 6, 4)
			line(g, "k", (X + 19), (Y - 18), (X + 19), (Y - 30), 2)
			line(g, "k", (X + 33), (Y - 18), (X + 33), (Y - 30), 2)
			if ((not JS.t(done)) and JS.t(JS.mod(f, 2))):
				px(g, "w", (X + 24), (Y - 24))
				px(g, "w", (X + 26), (Y - 28))
		elif (ob == "pralka"):
			rc(g, "k", (X + 6), (Y - 10), 40, 48)
			rc(g, "#", (X + 7), (Y - 9), 38, 46)
			rc(g, "k", (X + 10), (Y - 6), 8, 3)
			rc(g, "a", (X + 20), (Y - 6), 4, 3)
			disc(g, "k", (X + 26), (Y + 14), 14)
			disc(g, "&", (X + 26), (Y + 14), 12)
			disc(g, "^", (X + 26), (Y + 14), 9)
			dith(g, "~", (X + 17), (Y + 5), 18, 8, f)
			if (not JS.t(done)):
				rc(g, "a", (X + 12), (Y + 38), 28, 2)
				rc(g, "^", (X + 14), (Y + 40), 24, 1)
		elif (ob == "kratka"):
			rc(g, "G", X, Y, 52, 34)
			var i_3 = 0
			while (i_3 < 6):
				rc(g, "k", ((X + 4) + (i_3 * 8)), (Y + 3), 3, 28)
				i_3 += 1
		else:
			rc(g, "k", X, Y, 52, 34)
			rc(g, "+", (X + 1), (Y + 1), 50, 32)
			var i_4 = 0
			while (i_4 < 9):
				rc(g, "=", ((X + 4) + (i_4 * 5)), (Y + 4), 1, 26)
				i_4 += 1
		if (not JS.t(done)):
			for _it64 in [[(X + 10), (Y + 22)], [(X + 30), (Y + 12)]]:
				var x_5 = JS.at(_it64, 0)
				var y_4 = JS.at(_it64, 1)
				rc(g, "r", x_5, y_4, 6, 2)
				px(g, "R", (x_5 + 2), (y_4 + 2))
			rc(g, "a", (X + 20), ((Y + 36) + (JS.mod(f, 3) * 2)), 2, 3)
		elif JS.t(good):
			for _it65 in [[(X - 4), (Y - 4)], [(X + 54), (Y + 4)], [(X + 20), (Y - 6)]]:
				var x_6 = JS.at(_it65, 0)
				var y_5 = JS.at(_it65, 1)
				if ((int((x_6 + f)) & int(1)) == 0):
					px(g, "w", x_6, y_5)
					px(g, "e", (x_6 + 1), y_5)
					px(g, "e", x_6, (y_5 + 1))
		var n = JS.len(JS.prop(job_, "steps"))
		var w = min(14, (JS.floor(JS.div(110, n)) - 2))
		var x0 = JS.floor(JS.div((W - (n * (w + 2))), 2))
		var _ix66 = 0
		for st_2 in JS.prop(job_, "steps"):
			var i_5 = _ix66
			var x_7 = (x0 + (i_5 * (w + 2)))
			var y_6 = 62
			var m = JS.at(marks, i_5)
			rc(g, "k", (x_7 - 1), (y_6 - 1), (w + 2), 14)
			rc(g, ("=" if (not JS.t(m)) else ("n" if (m == "dobrze") else ("e" if (m == "skrot") else "r"))), x_7, y_6, w, 12)
			if (not JS.t(m)):
				var d = 0
				while (d <= JS.mod(i_5, 3)):
					px(g, "G", ((x_7 + 3) + (d * 3)), (y_6 + 5))
					d += 1
			elif (m == "dobrze"):
				spr(g, (x_7 + 2), (y_6 + 3), CHECK)
			elif (m == "skrot"):
				spr(g, (x_7 + 2), (y_6 + 3), CHECK_Y)
			else:
				px(g, "w", (int((x_7 + JS.div(w, 2))) | int(0)), (y_6 + 3))
				px(g, "w", (int((x_7 + JS.div(w, 2))) | int(0)), (y_6 + 5))
				px(g, "w", (int((x_7 + JS.div(w, 2))) | int(0)), (y_6 + 8))
			_ix66 += 1
		return g
	return _fn62

static var ACTIONS = {"kran": ["wrench", "wrench", "wrench", "tester"], "sciana": ["trowel", "trowel", "sander", "roller"], "gniazdko": ["tester", "pliers", "screwdriver", "tester"], "polka": ["pencil", "drill", "screwdriver", "hammer"], "syfon": ["pliers", "wrench", "pliers", "wrench", "tester"], "drzwi": ["tester", "screwdriver", "screwdriver", "sander", "tester"], "plytki": ["trowel", "roller", "trowel", "pencil", "trowel", "tester"], "grzejnik": ["tester", "wrench", "wrench", "wrench", "tester"], "okno": ["tester", "screwdriver", "pliers", "trowel", "tester"], "malowanie": ["roller", "trowel", "roller", "roller", "roller", "pliers"]}
static var TARGETS = {"kran": [[11, 44], [65, 29], [65, 40], [86, 33]], "sciana": [[66, 36], [66, 36], [66, 36], [66, 36]], "gniazdko": [[12, 40], [100, 18], [64, 36], [64, 36]], "polka": [[64, 32], [34, 34], [64, 32], [64, 30]], "syfon": [[70, 58], [64, 44], [64, 46], [72, 44], [66, 28]], "drzwi": [[56, 20], [31, 40], [74, 42], [80, 40], [60, 44]], "plytki": [[58, 36], [58, 36], [58, 36], [58, 36], [58, 36], [58, 36]], "grzejnik": [[50, 40], [91, 61], [91, 60], [76, 20], [50, 40]], "okno": [[40, 50], [34, 30], [64, 30], [60, 57], [48, 40]], "malowanie": [[56, 30], [56, 30], [56, 30], [56, 30], [56, 30], [56, 62]]}
static func actionFor(jobId = null, step = null):
	return {"kind": JS.at(JS.at(ACTIONS, jobId), step), "at": JS.at(JS.at(TARGETS, jobId), step)}

static func star(g = null, x = null, y = null):
	for _it67 in [[0, 0, "w"], [(-2), 0, "y"], [2, 0, "y"], [0, (-2), "y"], [0, 2, "y"], [(-1), (-1), "o"], [1, 1, "o"], [(-1), 1, "o"], [1, (-1), "o"]]:
		var dx = JS.at(_it67, 0)
		var dy = JS.at(_it67, 1)
		var c = JS.at(_it67, 2)
		px(g, c, (x + dx), (y + dy))

static func _init_TOOLS():
	var _fn68 = func(g = null, x = null, y = null, ph = null):
		var a = JS.at([(-3), 0, 3, 0], ph)
		line(g, "k", x, (y + 1), (x + 12), ((y - 6) + a), 3)
		line(g, "G", x, y, (x + 12), ((y - 6) + a), 2)
		line(g, "g", x, (y - 1), (x + 12), ((y - 7) + a), 1)
		rc(g, "k", (x - 4), (y - 4), 8, 8)
		rc(g, "g", (x - 3), (y - 3), 6, 6)
		rc(g, "d", (x - 1), (y - 1), 3, 3)
	var _fn69 = func(g_2 = null, x_2 = null, y_2 = null, ph_2 = null):
		if (JS.mod(ph_2, 2) == 0):
			line(g_2, "k", (x_2 + 4), (y_2 - 1), (x_2 + 8), (y_2 - 13), 3)
			line(g_2, "T", (x_2 + 5), (y_2 - 2), (x_2 + 8), (y_2 - 13), 1)
			rc(g_2, "k", (x_2 + 4), (y_2 - 18), 10, 6)
			rc(g_2, "G", (x_2 + 5), (y_2 - 17), 8, 4)
			rc(g_2, "g", (x_2 + 5), (y_2 - 17), 8, 1)
		else:
			line(g_2, "k", (x_2 + 2), (y_2 - 3), (x_2 + 15), (y_2 - 3), 3)
			line(g_2, "T", (x_2 + 2), (y_2 - 3), (x_2 + 15), (y_2 - 3), 1)
			rc(g_2, "k", (x_2 - 5), (y_2 - 8), 8, 10)
			rc(g_2, "G", (x_2 - 4), (y_2 - 7), 6, 8)
			rc(g_2, "g", (x_2 - 4), (y_2 - 7), 6, 1)
			star(g_2, (x_2 - 6), (y_2 - 2))
	var _fn70 = func(g_3 = null, x_3 = null, y_3 = null, ph_3 = null):
		var v = JS.mod(ph_3, 2)
		rc(g_3, "k", (x_3 + 3), ((y_3 - 6) + v), 14, 9)
		rc(g_3, "y", (x_3 + 4), ((y_3 - 5) + v), 12, 7)
		rc(g_3, "Y", (x_3 + 4), (y_3 + v), 12, 1)
		rc(g_3, "k", (x_3 + 9), ((y_3 + 3) + v), 5, 9)
		rc(g_3, "d", (x_3 + 10), ((y_3 + 4) + v), 3, 7)
		line(g_3, "g", (x_3 + 3), ((y_3 - 2) + v), (x_3 - 3), (y_3 - 2), 1)
		var i = 0
		while (i < 4):
			px(g_3, "w", ((x_3 - 4) - JS.mod(((ph_3 * 2) + (i * 3)), 7)), ((y_3 - 4) + JS.mod(((i * 5) + ph_3), 7)))
			i += 1
	var _fn71 = func(g_4 = null, x_4 = null, y_4 = null, ph_4 = null):
		var dx = JS.at([(-12), (-4), 4, 12], ph_4)
		rc(g_4, "k", ((x_4 + dx) - 7), (y_4 - 6), 15, 6)
		rc(g_4, "e", ((x_4 + dx) - 6), (y_4 - 5), 13, 4)
		rc(g_4, "Y", ((x_4 + dx) - 6), (y_4 - 2), 13, 1)
		line(g_4, "G", (x_4 + dx), y_4, ((x_4 + dx) + 3), (y_4 + 5), 1)
		rc(g_4, "T", ((x_4 + dx) + 2), (y_4 + 5), 3, 7)
	var _fn72 = func(g_5 = null, x_5 = null, y_5 = null, ph_5 = null):
		var dx_2 = JS.at([(-8), (-2), 4, (-2)], ph_5)
		rc(g_5, "k", ((x_5 + dx_2) - 7), (y_5 - 3), 16, 5)
		rc(g_5, "g", ((x_5 + dx_2) - 6), (y_5 - 2), 14, 3)
		rc(g_5, "#", ((x_5 + dx_2) - 6), (y_5 - 2), 14, 1)
		rc(g_5, "T", ((x_5 + dx_2) + 8), (y_5 - 2), 6, 3)
		rc(g_5, "+", (((x_5 + dx_2) - 8) + JS.mod(ph_5, 2)), (y_5 + 2), 6, 2)
	var _fn73 = func(g_6 = null, x_6 = null, y_6 = null, ph_6 = null):
		var dx_3 = JS.at([(-6), 0, 6, 0], ph_6)
		rc(g_6, "k", ((x_6 + dx_3) - 6), (y_6 - 7), 13, 9)
		rc(g_6, "o", ((x_6 + dx_3) - 5), (y_6 - 6), 11, 4)
		rc(g_6, "T", ((x_6 + dx_3) - 5), (y_6 - 2), 11, 3)
		var i_2 = 0
		while (i_2 < 5):
			px(g_6, "w", (((x_6 + dx_3) - 8) + JS.mod(((i_2 * 5) + (ph_6 * 3)), 18)), ((y_6 + 3) + JS.mod(i_2, 3)))
			i_2 += 1
	var _fn74 = func(g_7 = null, x_7 = null, y_7 = null, ph_7 = null):
		line(g_7, "k", (x_7 + 2), (y_7 - 2), (x_7 + 12), (y_7 - 14), 3)
		line(g_7, "d", (x_7 + 3), (y_7 - 3), (x_7 + 12), (y_7 - 14), 1)
		rc(g_7, "k", (x_7 + 10), (y_7 - 20), 8, 8)
		rc(g_7, "c", (x_7 + 11), (y_7 - 19), 6, 6)
		rc(g_7, ("n" if JS.t(JS.mod(ph_7, 2)) else "N"), (x_7 + 13), (y_7 - 17), 2, 2)
		px(g_7, "y", x_7, (y_7 - 1))
		px(g_7, "w", (x_7 + JS.mod(ph_7, 2)), y_7)
	var _fn75 = func(g_8 = null, x_8 = null, y_8 = null, ph_8 = null):
		var o = (3 if JS.t(JS.mod(ph_8, 2)) else 0)
		line(g_8, "k", x_8, y_8, (x_8 + 10), ((y_8 - 10) - o), 3)
		line(g_8, "k", x_8, y_8, (x_8 + 10), ((y_8 - 4) + o), 3)
		line(g_8, "r", (x_8 + 1), y_8, (x_8 + 10), ((y_8 - 10) - o), 1)
		line(g_8, "r", (x_8 + 1), y_8, (x_8 + 10), ((y_8 - 4) + o), 1)
		rc(g_8, "g", (x_8 - 3), (y_8 - 2), 5, 4)
	var _fn76 = func(g_9 = null, x_9 = null, y_9 = null, ph_9 = null):
		line(g_9, "k", x_9, y_9, (x_9 + 8), (y_9 - 8), 3)
		line(g_9, "g", x_9, y_9, (x_9 + 6), (y_9 - 6), 1)
		rc(g_9, "k", (x_9 + 6), (y_9 - 16), 7, 9)
		rc(g_9, "r", (x_9 + 7), (y_9 - 15), 5, 7)
		rc(g_9, ("R" if JS.t(JS.mod(ph_9, 2)) else "o"), (x_9 + 9), (y_9 - 15), 1, 7)
	var _fn77 = func(g_10 = null, x_10 = null, y_10 = null, ph_10 = null):
		line(g_10, "k", x_10, y_10, (x_10 + 14), (y_10 - 9), 3)
		line(g_10, "y", (x_10 + 1), y_10, (x_10 + 14), (y_10 - 9), 1)
		px(g_10, "k", x_10, y_10)
		rc(g_10, "m", (x_10 + 14), (y_10 - 11), 3, 3)
		var i_3 = 0
		while (i_3 < (3 + ph_10)):
			px(g_10, "k", ((x_10 - 3) - i_3), (y_10 + 1))
			i_3 += 1
	return {"wrench": _fn68, "hammer": _fn69, "drill": _fn70, "roller": _fn71, "trowel": _fn72, "sander": _fn73, "tester": _fn74, "pliers": _fn75, "screwdriver": _fn76, "pencil": _fn77}
static var TOOLS = _init_TOOLS()
static func action(grid = null, kind = null, t = null, at = null):
	var g = JS.m_map(grid, (func(r = null): return JS.m_slice(r)))
	var _d78 = at
	var x = JS.at(_d78, 0)
	var y = JS.at(_d78, 1)
	var ph = JS.floor((JS.mod((JS.mod((t * 6), 1) + 1), 1) * 4))
	(JS.at(TOOLS, kind) if JS.t(JS.at(TOOLS, kind)) else JS.prop(TOOLS, "wrench")).call(g, x, y, ph)
	if (t > 0.78):
		var r_2 = JS.round(((t - 0.78) * 46))
		var i = 0
		while (i < 8):
			var a = ((JS.div(i, 8) * PI) * 2)
			px(g, ("y" if JS.t(JS.mod(i, 2)) else "w"), JS.round((x + (cos(a) * r_2))), JS.round((y + (sin(a) * r_2))))
			i += 1
	return g

static func clampN(v = null, a = null, b = null):
	return max(a, min(b, v))

static var LOOK = {"wlasne": {"shirt": "w", "pants": "B"}, "dres": {"shirt": "P", "pants": "P", "accent": "w"}, "robocze": {"shirt": "o", "pants": "B", "accent": "y"}, "koszula": {"shirt": "w", "pants": "d", "accent": "G"}, "garnitur": {"shirt": "d", "pants": "d", "accent": "r"}, "lux": {"shirt": "k", "pants": "k", "accent": "y"}}
static func hashId(str_ = null):
	var h = 7
	for c in str(str_):
		h = ((int(((h * 31) + JS.m_charCodeAt(c, 0))) & 0xFFFFFFFF) >> int(0))
	return h

static func clientLook(id = null):
	var h = hashId(id)
	return {"skin": JS.at(["s", "S"], JS.mod(h, 2)), "hair": JS.at(["h", "H", "w", "G"], JS.mod((int(h) >> int(3)), 4)), "shirt": JS.at(["b", "m", "n", "p", "r", "e"], JS.mod((int(h) >> int(5)), 6)), "pants": JS.at(["d", "B", "T"], JS.mod((int(h) >> int(8)), 3)), "stache": (JS.mod((int(h) >> int(11)), 3) == 0)}

static func figure(g = null, x = null, y = null, o = null):
	var F = (not (not JS.t(JS.prop(o, "flip"))))
	var X = (func(i = null): return (((x + 10) - i) if JS.t(F) else (x + i)))
	var f = (JS.prop(o, "frame") if JS.t(JS.prop(o, "frame")) else 0)
	var pose = (JS.prop(o, "pose") if JS.t(JS.prop(o, "pose")) else "idle")
	var _fn79 = func(c = null, i_2 = null, j = null, w = null, h = null):
		var a = 0
		while (a < w):
			var b = 0
			while (b < h):
				px(g, c, X.call((i_2 + a)), ((y + j) + b))
				b += 1
			a += 1
	var R = _fn79
	var b_2 = (JS.mod(f, 2) if (pose == "work") else (1 if (JS.mod(f, 4) >= 2) else 0))
	var shirt = (JS.prop(o, "shirt") if JS.t(JS.prop(o, "shirt")) else "w")
	var pants = (JS.prop(o, "pants") if JS.t(JS.prop(o, "pants")) else "B")
	var skin = (JS.prop(o, "skin") if JS.t(JS.prop(o, "skin")) else "s")
	R.call(pants, 3, 15, 2, 5)
	R.call(pants, 6, 15, 2, 5)
	R.call("k", 2, 20, 3, 1)
	R.call("k", 6, 20, 3, 1)
	R.call("k", 2, (7 + b_2), 7, 8)
	R.call(shirt, 3, (8 + b_2), 5, 6)
	R.call(pants, 3, 14, 5, 1)
	if JS.t(JS.prop(o, "accent")):
		R.call(JS.prop(o, "accent"), 5, (8 + b_2), 1, 5)
	R.call("k", 3, b_2, 5, 7)
	R.call(skin, 4, (1 + b_2), 3, 5)
	R.call((JS.prop(o, "hair") if JS.t(JS.prop(o, "hair")) else "H"), 4, (1 + b_2), 3, 1)
	R.call((JS.prop(o, "hair") if JS.t(JS.prop(o, "hair")) else "H"), 3, b_2, 5, 1)
	if JS.t(JS.prop(o, "hat")):
		R.call("k", 2, ((-1) + b_2), 7, 1)
		R.call("y", 3, ((-1) + b_2), 5, 2)
	if (JS.mod(f, 8) != 7):
		px(g, "k", X.call(4), ((y + 3) + b_2))
		px(g, "k", X.call(6), ((y + 3) + b_2))
	if JS.t(JS.prop(o, "stache")):
		R.call(("g" if ((JS.prop(o, "hair") == "w") or (JS.prop(o, "hair") == "G")) else (JS.prop(o, "hair") if JS.t(JS.prop(o, "hair")) else "H")), 4, (4 + b_2), 3, 1)
	if (pose == "cheer"):
		px(g, "r", X.call(5), ((y + 5) + b_2))
	elif (pose == "angry"):
		px(g, "r", X.call(4), ((y + 2) + b_2))
		px(g, "r", X.call(6), ((y + 2) + b_2))
	else:
		px(g, "R", X.call(5), ((y + 5) + b_2))
	R.call(shirt, 1, (8 + b_2), 1, 5)
	px(g, skin, X.call(1), ((y + 13) + b_2))
	if ((pose == "work") and JS.t(JS.prop(o, "hand"))):
		var sx = X.call(9)
		var sy = ((y + 9) + b_2)
		var _d80 = JS.prop(o, "hand")
		var hx = JS.at(_d80, 0)
		var hy = JS.at(_d80, 1)
		line(g, "k", sx, sy, hx, hy, 3)
		line(g, shirt, sx, sy, hx, hy, 1)
		px(g, skin, hx, hy)
	elif (pose == "cheer"):
		R.call(shirt, 9, (3 + b_2), 1, 6)
		px(g, skin, X.call(9), ((y + 2) + b_2))
		px(g, "w", X.call(10), ((y + 2) + b_2))
		star(g, (X.call(10) + ((-2) if JS.t(F) else 2)), (y - 1))
	elif (pose == "worry"):
		R.call(shirt, 8, (6 + b_2), 1, 3)
		px(g, skin, X.call(8), ((y + 5) + b_2))
		if (JS.mod(f, 4) < 2):
			px(g, "a", X.call(9), ((y + 1) + b_2))
			px(g, "a", X.call(9), ((y + 2) + b_2))
		else:
			px(g, "a", X.call(9), ((y + 3) + b_2))
		if (y >= 9):
			spr(g, X.call(3), (y - 8), QMARK)
	elif (pose == "angry"):
		R.call(shirt, 9, (4 + b_2), 1, 5)
		px(g, "o", X.call(9), ((y + 3) + b_2))
		if (y >= 9):
			spr(g, X.call(3), (y - 8), BANG)
	elif (pose == "cross"):
		R.call(shirt, 2, (10 + b_2), 7, 2)
		px(g, skin, X.call(2), ((y + 10) + b_2))
		px(g, skin, X.call(8), ((y + 10) + b_2))
	else:
		R.call(shirt, 9, (8 + b_2), 1, 5)
		px(g, skin, X.call(9), ((y + 13) + b_2))

static func people(grid = null, o = null):
	o = (o if JS.t(o) else {})
	var g = JS.m_map(grid, (func(r = null): return JS.m_slice(r)))
	var at = (JS.prop(o, "at") if JS.t(JS.prop(o, "at")) else [64, 36])
	var f = (JS.prop(o, "frame") if JS.t(JS.prop(o, "frame")) else 0)
	var right = (JS.num(JS.at(at, 0)) < 34)
	var jx = (min((W - 12), (JS.at(at, 0) + 8)) if JS.t(right) else clampN((JS.at(at, 0) - 20), 1, (W - 30)))
	var jy = clampN((JS.at(at, 1) - 8), 5, (H - 22))
	var cx = ((W - 13) if (jx < JS.div(W, 2)) else 2)
	var cy = (H - 22)
	var mood = (JS.prop(o, "mood") if JS.t(JS.prop(o, "mood")) else "meh")
	var pose = (JS.at({"happy": "cheer", "worry": "worry", "angry": "angry"}, mood) if JS.t(JS.at({"happy": "cheer", "worry": "worry", "angry": "angry"}, mood)) else "cross")
	var lk = (JS.at(LOOK, JS.prop(o, "outfit")) if JS.t(JS.at(LOOK, JS.prop(o, "outfit"))) else JS.prop(LOOK, "wlasne"))
	figure(g, cx, cy, JS.obj_assign({"flip": (cx > JS.div(W, 2)), "frame": (f + 3), "pose": pose}, clientLook((JS.prop(o, "client") if JS.t(JS.prop(o, "client")) else "x"))))
	if JS.t(JS.prop(o, "helper")):
		figure(g, clampN(((jx + 14) if (jx < JS.div(W, 2)) else (jx - 14)), 1, (W - 12)), jy, {"flip": right, "frame": (f + 1), "pose": ("work" if JS.t(JS.prop(o, "working")) else "idle"), "hand": [JS.at(at, 0), (JS.at(at, 1) + 3)], "skin": "s", "hair": "h", "shirt": "o", "pants": "d", "accent": "y", "hat": true})
	figure(g, jx, jy, {"flip": right, "frame": f, "pose": ("work" if JS.t(JS.prop(o, "working")) else ("cheer" if (mood == "happy") else ("worry" if (mood == "worry") else ("angry" if (mood == "angry") else "idle")))), "hand": at, "skin": "s", "hair": "H", "stache": true, "shirt": JS.prop(lk, "shirt"), "pants": JS.prop(lk, "pants"), "accent": JS.prop(lk, "accent")})
	return g

static var JOB_SCENES = {"kran": kran, "sciana": sciana, "gniazdko": gniazdko, "polka": polka, "syfon": syfon, "drzwi": drzwi, "plytki": plytki, "grzejnik": grzejnik, "okno": okno, "malowanie": malowanie}
static var _setup_done := false
static func setup():
	if _setup_done:
		return
	_setup_done = true
	for _it81 in JS.obj_entries(JS.prop(GEN, "META")):
		var id = JS.at(_it81, 0)
		var m = JS.at(_it81, 1)
		if (not JS.t(JS.at(JOB_SCENES, id))):
			JOB_SCENES[id] = genericScene(id)
			var n = JS.len(JS.prop(JS.at(JS.prop(GEN, "JOBS"), id), "steps"))
			var an = (JS.prop(m, "anim") if JS.t(JS.prop(m, "anim")) else ["wrench", "screwdriver", "pliers", "tester", "trowel"])
			ACTIONS[id] = JS.arr_from({"length": n}, (func(unused = null, i = null): return JS.at(an, JS.mod(i, JS.len(an)))))
			TARGETS[id] = JS.arr_from({"length": n}, (func(): return [64, 36]))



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
