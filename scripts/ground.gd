class_name Ground
extends Node2D
## 地面层：按 ASCII 地图一次性绘制所有地砖（见 tools/gen_maps.py 的图例）。

const T := 16

var rows: Array = []
var floors: Texture2D
var veg: Texture2D
var walls: Texture2D


static func hsh(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663)) % 100


func _draw() -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row.substr(x, 1)
			var hv := hsh(x, y)
			var dst := Rect2(x * T, y * T, T, T)
			if ch == "W":
				draw_texture_rect_region(walls, dst, Rect2(12 * T, 13 * T, T, T))
				continue
			var c := 2
			var r := 10
			if ch == "=":
				c = 7 if hv < 70 else (6 if hv < 85 else 8)
			elif ch == "-":
				c = 12 if hv < 70 else (11 if hv < 85 else 13)
			elif ch == "F":
				if hv < 60:
					c = 16
					r = 1
				elif hv < 85:
					c = 17
					r = 2
				else:
					c = 16
					r = 2
			elif ch == "\"":
				c = 3
				r = 11
			else:
				if hv < 70:
					c = 2
				elif hv < 82:
					c = 1
				elif hv < 92:
					c = 3
				else:
					c = 1
					r = 11
			draw_texture_rect_region(floors, dst, Rect2(c * T, r * T, T, T))
			if ch == "\"":
				draw_texture_rect_region(veg, dst, Rect2((5 if hv < 50 else 6) * T, 11 * T, T, T))
			elif ch == "*" and hv % 3 != 0:
				draw_texture_rect_region(veg, dst, Rect2(3 * T, (23 + hv % 4) * T, T, T))
