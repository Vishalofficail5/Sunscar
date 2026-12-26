extends RefCounted
## A spear anchored by the pose's fist. The far half passes behind the torso.
var grip: Vector2
var angle: float
var length: float
var back: float
var height: float

func place(hand: Vector2, tip: Vector2, span: float) -> void:
	grip = hand
	var axis := tip - hand
	angle = axis.angle()
	var reach := maxf(axis.length(),span*0.29)
	length = maxf(span,reach+span*0.13)
	back = length-reach
	height = span*0.12

func draw_part(c: Node2D, first: float, last: float, tint: Color) -> void:
	var tex: Texture2D = c.art.spear
	c.draw_set_transform(grip,angle)
	var src := Rect2(first*tex.get_width(),0,(last-first)*tex.get_width(),tex.get_height())
	c.draw_texture_rect_region(tex,Rect2(length*first-back,-height/2,length*(last-first),height),src,tint)
	c.draw_set_transform(Vector2.ZERO)

func behind(c: Node2D, tint: Color) -> void:
	if absf(sin(angle)) > 0.24:
		draw_part(c,0,1,tint)

func front(c: Node2D, tint: Color) -> void:
	var slope := sin(angle)
	if slope < -0.24:
		draw_part(c,0,back/length,tint)
	elif slope > 0.24:
		draw_part(c,back/length,1,tint)
	else:
		draw_part(c,0,1,tint)

# Restore the fingers from the exact pose, including tilt and left-handed mirroring.
func fingers(c: Node2D, point: Vector2, row: int, col: int, hand: Array,
		size: float, tilt: float, flip: bool, tint: Color) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var center := Vector2(col,row)*314 + Vector2(hand[0],hand[1])
	for i in 14:
		var offset := Vector2.from_angle(TAU*i/14.0)*Vector2(12,10)
		uv.append((center+offset)/c.art.cast.get_size())
		if flip:
			offset.x *= -1
		vertices.append(point+offset.rotated(tilt)*size/313.0)
	c.draw_colored_polygon(vertices,tint,uv,c.art.cast)

func showcase(c: Node2D, actor: Vector2, size: float) -> void:
	var cast: Dictionary = c.cfg.cast
	var hand: Array = cast.grips[1][0]
	var second: Array = cast.forward_hand
	var origin := Vector2(156.5,cast.anchors[1][0])
	var a := actor + (Vector2(hand[0],hand[1])-origin)*size/313.0
	var b := actor + (Vector2(second[0],second[1])-origin)*size/313.0
	place(a,a+a.direction_to(b)*373,508)
	front(c,Color.WHITE)
	fingers(c,a,1,0,hand,size,0,false,Color.WHITE)
	fingers(c,b,1,0,second,size,0,false,Color.WHITE)
