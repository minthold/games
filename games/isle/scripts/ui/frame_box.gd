class_name FrameBox
extends StyleBox
## 판타지 테두리 판: 모서리를 깎은 바탕 위에 Kenney 장식 테두리(흰색)를 원하는 색으로 얹는다.

var fill: StyleBoxFlat
var border: Texture2D
var edge := Color.WHITE
## 테두리 그림의 모서리 크기(px). 이만큼은 늘리지 않는다.
var corner := 24.0


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if fill:
		fill.draw(to_canvas_item, rect.grow(-corner * 0.2))
	if border and edge.a > 0.0:
		var c := Vector2(corner, corner)
		RenderingServer.canvas_item_add_nine_patch(to_canvas_item, rect, Rect2(Vector2.ZERO, border.get_size()), border.get_rid(), c, c,
			RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, false, edge)
