class_name WalkableMap
extends Node3D
## "The walkable area is the single source of truth."
## Register walkable rectangles (x, z in meters) per region; bake() turns every other 1 m cell
## inside the region bounds into box colliders (merged per row). Use the same rectangles for the
## minimap, for clamping enemies, and for keeping tall props from hiding the player.

var regions := {}      # name -> Rect2 bounds (x, z)
var walkable := {}     # name -> Array[Rect2]


func add_region(region_name: String, bounds: Rect2) -> void:
	regions[region_name] = bounds
	walkable[region_name] = []


func region_of(p: Vector3) -> String:
	for r in regions:
		if (regions[r] as Rect2).has_point(Vector2(p.x, p.z)):
			return r
	return ""


func walk(rect: Rect2) -> void:
	var r := region_of(Vector3(rect.get_center().x, 0, rect.get_center().y))
	if r != "":
		walkable[r].append(rect)


func is_walkable(p: Vector3, margin := 0.0) -> bool:
	for rr in walkable.get(region_of(p), []):
		if (rr as Rect2).grow(margin).has_point(Vector2(p.x, p.z)):
			return true
	return false


## Fixed camera looking north: a tall object hides the player if walkable ground lies just north of it.
func would_occlude(p: Vector3, depth := 11.0) -> bool:
	var d := 1.0
	while d <= depth:
		for dx in [-1.2, 0.0, 1.2]:
			if is_walkable(Vector3(p.x + dx, 0, p.z - d)):
				return true
		d += 1.0
	return false


func bake(height := 3.0) -> void:
	for r in regions:
		var b: Rect2 = regions[r]
		var w := int(b.size.x)
		for zi in int(b.size.y):
			var z := b.position.y + zi + 0.5
			var run_start := -1
			for xi in w + 1:
				var blocked := xi < w and not is_walkable(Vector3(b.position.x + xi + 0.5, 0, z))
				if blocked and run_start < 0:
					run_start = xi
				elif not blocked and run_start >= 0:
					var x0 := b.position.x + run_start
					var x1 := b.position.x + xi
					_box(Vector3((x0 + x1) / 2.0, height / 2.0, z), Vector3(x1 - x0, height, 1.0))
					run_start = -1


func _box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = center
	add_child(body)


## Call after moving a position-driven enemy: undo the axis that left the walkable area / its region.
func clamp_mover(node: Node3D, before: Vector3, home: Vector3) -> void:
	var p := node.position
	if is_walkable(p, -0.3) and region_of(p) == region_of(home):
		return
	if is_walkable(Vector3(p.x, 0, before.z), -0.3):
		node.position.z = before.z
	elif is_walkable(Vector3(before.x, 0, p.z), -0.3):
		node.position.x = before.x
	else:
		node.position = before
