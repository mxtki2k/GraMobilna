extends RefCounted
## Paleta i podstawowe operacje na siatce znaków (port pixel.js): siatka to Array wierszy (Array znaków), "." to przezroczystość.

const Mathx = preload("res://core/mathx.gd")
const PAL := {
	"1": "#efe6da",
	"2": "#d9cbb9",
	"3": "#bfae9a",
	"4": "#e8f0f3",
	"5": "#c4d3da",
	"6": "#93a7b3",
	"7": "#a9774a",
	"8": "#7a5232",
	"9": "#d1a06a",
	"k": "#14171a",
	"d": "#31363d",
	"G": "#5a6068",
	"g": "#a8afb8",
	"w": "#f4f1e8",
	"y": "#ffc300",
	"Y": "#b98f00",
	"o": "#f4a259",
	"O": "#a8561b",
	"r": "#e63946",
	"R": "#8a1f2b",
	"m": "#ff8fa3",
	"b": "#4f9de0",
	"B": "#1d4f8a",
	"c": "#8ecae6",
	"n": "#6ccf7f",
	"N": "#2e7d32",
	"s": "#f1c27d",
	"S": "#c68642",
	"h": "#8a5a2b",
	"H": "#4a2f17",
	"e": "#f6d55c",
	"p": "#b39ddb",
	"P": "#5e35b1",
	"t": "#c98a4b",
	"T": "#6e4520",
	"a": "#4fc3f7",
	"A": "#1e88c8",
	"#": "#eef3f6",
	"%": "#b4c2cb",
	"&": "#6f8391",
	"+": "#faf7f2",
	"=": "#ddd5c9",
	"-": "#3b2a22",
	"_": "#241812",
	"~": "#bfe3f5",
	"^": "#8cc4e6",
	"$": "#7fb069",
	"?": "#a9c9a0",
	"!": "#6e9a5c",
}


static func hex(c: String) -> Array:
	return [c.substr(1, 2).hex_to_int(), c.substr(3, 2).hex_to_int(), c.substr(5, 2).hex_to_int()]


static func grid(w, h) -> Array:
	var g: Array = []
	for y in int(h):
		var row: Array = []
		row.resize(int(w))
		row.fill(".")
		g.append(row)
	return g


## Jak Pix.rect w JS: współrzędne ułamkowe niczego nie rysują (w JS trafiałyby we właściwości tablicy).
static func rect(g, c, x, y, w, h):
	var j = y
	var ylim = y + h
	while j < ylim:
		if j == floor(j) and int(j) >= 0 and int(j) < g.size():
			var row: Array = g[int(j)]
			var i = x
			var xlim = x + w
			while i < xlim:
				if i == floor(i) and i >= 0 and int(i) < row.size():
					row[int(i)] = c
				i += 1
		j += 1


## Siatka -> RGBA (PackedByteArray) przy skali 1; przezroczyste piksele zostają zerami.
static func rgba(g: Array, scale = 1) -> Dictionary:
	var sc := int(scale) if scale != null and int(scale) != 0 else 1
	var h: int = g.size()
	var w: int = g[0].size()
	var ww := w * sc
	var hh := h * sc
	var data := PackedByteArray()
	data.resize(ww * hh * 4)
	for y in hh:
		for x in ww:
			var c: String = g[y / sc][x / sc]
			var i := (y * ww + x) * 4
			if c != "." and PAL.has(c):
				var v := hex(PAL[c])
				data[i] = v[0]
				data[i + 1] = v[1]
				data[i + 2] = v[2]
				data[i + 3] = 255
	return {"w": ww, "h": hh, "data": data}
