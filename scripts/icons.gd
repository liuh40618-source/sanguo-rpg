class_name Icons
extends RefCounted
## Nikoichu 1-bit Pixel Icons (CC0 1.0) 图标加载与缓存。
## 素材来源：https://nikoichu.itch.io/pixel-icons
## 通过 simplepixelart.com 镜像取回的 16x16 原图，存放于 assets/nikoichu/<slug>.png。
## 授权：CC0 1.0，可商用、可修改、无需署名（本项目仍在 README 中致谢）。

const DIR := "res://assets/nikoichu/"
static var _cache: Dictionary = {}


static func has(slug: String) -> bool:
	return slug != "" and ResourceLoader.exists(DIR + slug + ".png")


static func get_tex(slug: String) -> Texture2D:
	## 缺失图标返回 null，调用方需自行判空（避免新增素材未导入时崩溃）。
	if slug == "":
		return null
	if _cache.has(slug):
		return _cache[slug]
	var path := DIR + slug + ".png"
	if not ResourceLoader.exists(path):
		_cache[slug] = null
		return null
	var tex: Texture2D = load(path)
	_cache[slug] = tex
	return tex


static func skill_tex(skill_id: String) -> Texture2D:
	return get_tex(String(DB.SKILL_ICONS.get(skill_id, "")))


static func make_icon(slug: String, size_px: int = 16, tint: Color = Color(0.96, 0.95, 0.9)) -> TextureRect:
	## 生成一个按最近邻放大的图标控件；无素材时返回空控件（不报错）。
	var tr := TextureRect.new()
	tr.texture = get_tex(slug)
	tr.custom_minimum_size = Vector2(size_px, size_px)
	tr.size = Vector2(size_px, size_px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
