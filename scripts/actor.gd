class_name Actor
extends Node2D
## 地图上的角色（玩家/NPC）。素材：SuperRetroWorld 角色表，每个角色 3 列 x 4 行，帧 16x20。
## 行顺序：0 向下，1 向左，2 向右，3 向上。节点位置 = 所在格子的底部中心（用于 Y 排序）。

const T := 16

var tile: Vector2i = Vector2i.ZERO
var dir: int = 0
var frame_col: int = 1
var data: Dictionary = {}
var sprite: Sprite2D
var _x0: int = 0
var _y0: int = 0


func setup(sheet_name: String, idx: int) -> void:
	_x0 = (idx % 4) * 48
	_y0 = floori(idx / 4.0) * 80
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/chars/%s.png" % sheet_name)
	sprite.region_enabled = true
	sprite.centered = false
	sprite.offset = Vector2(-8, -18)
	add_child(sprite)
	_update_region()


func _update_region() -> void:
	sprite.region_rect = Rect2(_x0 + frame_col * 16, _y0 + dir * 20, 16, 20)


func set_dir(d: int) -> void:
	dir = d
	_update_region()


func set_frame(c: int) -> void:
	frame_col = c
	_update_region()


func place(t: Vector2i) -> void:
	tile = t
	position = tile_pos(t)


static func tile_pos(t: Vector2i) -> Vector2:
	return Vector2(t.x * T + 8, t.y * T + 16)
