extends TextureRect
## Płótno pixel art 128x80: pokazuje siatkę ze scenes.gd (job, people, hq) jako ImageTexture bez filtrowania,
## opcjonalnie z nocnym cieniowaniem. Animacja: wołaj show_grid co klatkę (w grze 4 kl./s).

const Scenes = preload("res://render/scenes.gd")
const Pix = preload("res://render/pix.gd")


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE


func show_grid(grid: Array, night := false, light = null) -> void:
	var im: Dictionary = Scenes.nightRGBA(grid, light) if night else Pix.rgba(grid, 1)
	var img := Image.create_from_data(int(im.w), int(im.h), false, Image.FORMAT_RGBA8, im.data)
	texture = ImageTexture.create_from_image(img)


func show_job(id: String, tokens, frame := 0, night := false) -> void:
	show_grid(Scenes.job(id, tokens, frame), night)
