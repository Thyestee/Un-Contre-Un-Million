class_name Gestures
## Melee gestures of the first-person view. A swing is a path: a few moments with the place of the
## hand and the direction of the weapon, joined by smooth curves. The cutting edge is not written
## down but worked out from the path, so that it always leads the blow.

const HIT := 0.4 # the instant every blow lands
const HEAD := 0.6 # from the hand to the part that strikes, in metres

# tilt: slope of the trail left in the air. side: 1 from right to left, -1 back.
# keys: [moment 0..1, hand, direction of the weapon]
const SWINGS := {
	# A sword in one hand. Each cut ends where the next one starts.
	slash = [
		{side = 1.0, tilt = 0.55, keys = [ # from the right shoulder down to the left hip
			[0.2, Vector3(0.4, -0.03, -0.38), Vector3(0.5, 0.82, 0.28)],
			[0.33, Vector3(0.28, -0.07, -0.56), Vector3(0.55, 0.52, -0.66)],
			[0.42, Vector3(0.09, -0.16, -0.66), Vector3(0.05, 0.08, -1)],
			[0.52, Vector3(-0.13, -0.27, -0.58), Vector3(-0.68, -0.34, -0.65)],
			[0.66, Vector3(-0.22, -0.31, -0.48), Vector3(-0.9, -0.4, -0.12)]]},
		{side = -1.0, tilt = 0.2, keys = [ # back, rising to the right
			[0.18, Vector3(-0.24, -0.27, -0.42), Vector3(-0.92, -0.18, 0.12)],
			[0.32, Vector3(-0.12, -0.24, -0.57), Vector3(-0.72, -0.12, -0.68)],
			[0.42, Vector3(0.07, -0.2, -0.66), Vector3(0.0, 0.04, -1)],
			[0.52, Vector3(0.28, -0.17, -0.57), Vector3(0.74, 0.22, -0.63)],
			[0.66, Vector3(0.38, -0.14, -0.46), Vector3(0.92, 0.38, -0.08)]]},
		{side = 1.0, tilt = 0.05, keys = [ # flat, from the right
			[0.18, Vector3(0.42, -0.14, -0.36), Vector3(0.88, 0.32, 0.25)],
			[0.32, Vector3(0.3, -0.16, -0.55), Vector3(0.76, 0.14, -0.62)],
			[0.42, Vector3(0.09, -0.19, -0.67), Vector3(0.03, 0.05, -1)],
			[0.52, Vector3(-0.15, -0.21, -0.58), Vector3(-0.76, 0.04, -0.64)],
			[0.66, Vector3(-0.26, -0.17, -0.45), Vector3(-0.92, 0.2, -0.05)]]},
		{side = -1.0, tilt = -0.5, keys = [ # from the left shoulder down to the right
			[0.18, Vector3(-0.15, -0.15, -0.5), Vector3(-0.72, 0.68, 0.1)],
			[0.32, Vector3(-0.08, -0.14, -0.59), Vector3(-0.58, 0.46, -0.68)],
			[0.42, Vector3(0.06, -0.17, -0.66), Vector3(-0.02, 0.06, -1)],
			[0.52, Vector3(0.26, -0.28, -0.56), Vector3(0.68, -0.36, -0.62)],
			[0.66, Vector3(0.35, -0.32, -0.46), Vector3(0.88, -0.42, -0.1)]]},
	],
	# A long axe in both hands: hauled over one shoulder, thrown through, carried by its weight.
	chop = [
		{side = 1.0, tilt = 0.6, keys = [
			[0.2, Vector3(0.24, -0.1, -0.47), Vector3(0.62, 0.76, 0.2)],
			[0.33, Vector3(0.18, -0.08, -0.56), Vector3(0.54, 0.62, -0.57)],
			[0.41, Vector3(0.07, -0.15, -0.6), Vector3(0.08, 0.02, -1)],
			[0.5, Vector3(-0.09, -0.26, -0.53), Vector3(-0.6, -0.46, -0.66)],
			[0.64, Vector3(-0.15, -0.3, -0.44), Vector3(-0.82, -0.54, -0.18)]]},
		{side = -1.0, tilt = -0.45, keys = [
			[0.2, Vector3(-0.05, -0.17, -0.5), Vector3(-0.72, 0.68, 0.12)],
			[0.33, Vector3(-0.03, -0.14, -0.57), Vector3(-0.6, 0.5, -0.62)],
			[0.41, Vector3(0.05, -0.17, -0.6), Vector3(-0.04, 0.0, -1)],
			[0.5, Vector3(0.18, -0.27, -0.52), Vector3(0.64, -0.38, -0.66)],
			[0.64, Vector3(0.24, -0.3, -0.44), Vector3(0.86, -0.46, -0.2)]]},
		{side = 1.0, tilt = 0.12, keys = [ # wide, at the waist
			[0.2, Vector3(0.26, -0.19, -0.44), Vector3(0.88, 0.44, 0.1)],
			[0.33, Vector3(0.2, -0.18, -0.54), Vector3(0.78, 0.24, -0.58)],
			[0.41, Vector3(0.07, -0.19, -0.6), Vector3(0.08, 0.02, -1)],
			[0.5, Vector3(-0.09, -0.22, -0.52), Vector3(-0.72, -0.08, -0.68)],
			[0.64, Vector3(-0.16, -0.22, -0.43), Vector3(-0.95, -0.02, -0.18)]]},
	],
	# A hammer in both hands: lifted high, then dropped on them.
	smash = [
		{side = 1.0, tilt = 1.3, keys = [ # over the right shoulder
			[0.2, Vector3(0.18, -0.05, -0.48), Vector3(0.34, 0.9, 0.25)],
			[0.31, Vector3(0.14, -0.03, -0.55), Vector3(0.24, 0.85, -0.47)],
			[0.4, Vector3(0.06, -0.17, -0.6), Vector3(0.03, -0.12, -0.99)],
			[0.47, Vector3(0.03, -0.28, -0.57), Vector3(-0.04, -0.5, -0.86)],
			[0.62, Vector3(0.03, -0.26, -0.55), Vector3(-0.04, -0.44, -0.9)]]},
		{side = -1.0, tilt = -1.3, keys = [ # over the left one
			[0.2, Vector3(0.0, -0.09, -0.5), Vector3(-0.38, 0.9, 0.2)],
			[0.31, Vector3(0.02, -0.06, -0.56), Vector3(-0.28, 0.84, -0.47)],
			[0.4, Vector3(0.05, -0.17, -0.6), Vector3(-0.02, -0.12, -0.99)],
			[0.47, Vector3(0.07, -0.28, -0.57), Vector3(0.06, -0.5, -0.86)],
			[0.62, Vector3(0.07, -0.26, -0.55), Vector3(0.06, -0.44, -0.9)]]},
	],
	# A spear: drawn back to the hip, driven forward by the rear hand.
	thrust = [
		{side = 1.0, tilt = 0.0, keys = [
			[0.2, Vector3(0.29, -0.23, -0.16), Vector3(-0.17, 0.04, -0.98)],
			[0.36, Vector3(0.16, -0.2, -0.56), Vector3(-0.08, 0.06, -1)],
			[0.44, Vector3(0.11, -0.19, -0.71), Vector3(-0.05, 0.06, -1)],
			[0.54, Vector3(0.12, -0.2, -0.68), Vector3(-0.05, 0.05, -1)],
			[0.76, Vector3(0.24, -0.26, -0.29), Vector3(-0.14, 0.07, -0.98)]]},
		{side = -1.0, tilt = 0.0, keys = [ # higher, slightly downwards
			[0.2, Vector3(0.3, -0.12, -0.17), Vector3(-0.19, -0.06, -0.98)],
			[0.36, Vector3(0.17, -0.12, -0.56), Vector3(-0.09, -0.03, -1)],
			[0.44, Vector3(0.12, -0.13, -0.71), Vector3(-0.06, -0.02, -1)],
			[0.54, Vector3(0.13, -0.15, -0.68), Vector3(-0.06, 0.0, -1)],
			[0.76, Vector3(0.25, -0.25, -0.29), Vector3(-0.14, 0.06, -0.98)]]},
	],
	# One weapon out of two. Seen by the right hand; the left one does the same in a mirror. The
	# hand stays on its own side and comes back at once: the other one is already coming.
	twin = [
		{side = 1.0, tilt = 0.6, keys = [ # down and across
			[0.18, Vector3(0.38, -0.02, -0.38), Vector3(0.38, 0.86, 0.32)],
			[0.32, Vector3(0.3, -0.07, -0.55), Vector3(0.44, 0.6, -0.67)],
			[0.41, Vector3(0.17, -0.18, -0.65), Vector3(0.05, 0.04, -1)],
			[0.5, Vector3(0.04, -0.28, -0.57), Vector3(-0.52, -0.46, -0.72)],
			[0.62, Vector3(0.03, -0.28, -0.5), Vector3(-0.86, -0.32, -0.4)]]},
		{side = 1.0, tilt = 0.1, keys = [ # flat
			[0.18, Vector3(0.42, -0.16, -0.36), Vector3(0.86, 0.38, 0.22)],
			[0.32, Vector3(0.33, -0.17, -0.54), Vector3(0.74, 0.18, -0.64)],
			[0.41, Vector3(0.18, -0.2, -0.65), Vector3(0.08, 0.04, -1)],
			[0.5, Vector3(0.03, -0.23, -0.57), Vector3(-0.66, -0.04, -0.75)],
			[0.62, Vector3(-0.02, -0.25, -0.46), Vector3(-0.9, 0.02, -0.36)]]},
		{side = -1.0, tilt = -0.45, keys = [ # backhand, from the other hip
			[0.18, Vector3(0.0, -0.3, -0.42), Vector3(-0.86, -0.36, -0.2)],
			[0.32, Vector3(0.06, -0.26, -0.55), Vector3(-0.64, -0.3, -0.7)],
			[0.41, Vector3(0.19, -0.18, -0.65), Vector3(0.02, 0.04, -1)],
			[0.5, Vector3(0.34, -0.1, -0.56), Vector3(0.6, 0.42, -0.68)],
			[0.62, Vector3(0.4, -0.06, -0.45), Vector3(0.7, 0.68, -0.16)]]},
	],
	# One hammer out of two
	twin_smash = [
		{side = 1.0, tilt = 1.1, keys = [
			[0.2, Vector3(0.33, 0.04, -0.34), Vector3(0.24, 0.78, 0.58)],
			[0.32, Vector3(0.29, 0.03, -0.49), Vector3(0.24, 0.88, -0.4)],
			[0.4, Vector3(0.2, -0.16, -0.63), Vector3(0.05, -0.08, -1)],
			[0.47, Vector3(0.15, -0.27, -0.58), Vector3(-0.1, -0.52, -0.85)],
			[0.6, Vector3(0.15, -0.26, -0.54), Vector3(-0.12, -0.5, -0.86)]]},
	],
}

static var _paths := {}


## Joins a direction and an edge into the pose of a weapon: y along it, x towards its edge.
static func aim(dir: Vector3, edge: Vector3) -> Basis:
	var y := dir.normalized()
	var x := (edge - y * edge.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## The keys of a swing as [moment, hand, rotation]. The edge follows the head of the weapon.
static func path(style: String, index: int) -> Array:
	var id := "%s%d" % [style, index]
	if not _paths.has(id):
		var keys: Array = SWINGS[style][index].keys
		var out := []
		for i in keys.size():
			var a: Array = keys[maxi(i - 1, 0)]
			var b: Array = keys[mini(i + 1, keys.size() - 1)]
			var way := _head(b) - _head(a)
			if style == "thrust":
				way = Vector3.DOWN
			out.append([keys[i][0], keys[i][1], aim(keys[i][2], way).get_rotation_quaternion()])
		_paths[id] = out
	return _paths[id]


static func _head(key: Array) -> Vector3:
	return key[1] + key[2].normalized() * HEAD


## Pose at the moment `k` of a swing that starts from one pose and ends in another. A weapon with
## two like edges never needs to be turned round in the hand.
static func at(keys: Array, k: float, from: Transform3D, home: Transform3D, alike := false) -> Transform3D:
	if keys.is_empty() or k >= 1.0:
		return home
	var list := [[0.0, from.origin, from.basis.get_rotation_quaternion()]] + keys + [[1.0, home.origin, home.basis.get_rotation_quaternion()]]
	if alike:
		for j in range(1, list.size()):
			var turned: Quaternion = list[j][2] * Quaternion(Vector3.UP, PI)
			if absf(list[j - 1][2].dot(turned)) > absf(list[j - 1][2].dot(list[j][2])):
				list[j] = [list[j][0], list[j][1], turned]
	var i := 0
	while i < list.size() - 2 and k >= list[i + 1][0]:
		i += 1
	var a: Array = list[i]
	var b: Array = list[i + 1]
	var pre: Array = list[i - 1] if i > 0 else b
	var post: Array = list[i + 2] if i < list.size() - 2 else a
	var span: float = b[0] - a[0]
	var f := clampf((k - a[0]) / span, 0.0, 1.0)
	# At both ends of the path, the weapon starts and stops gently.
	var t0: float = pre[0] - a[0] if i > 0 else -span
	var t1: float = post[0] - a[0] if i < list.size() - 2 else span * 2.0
	var hand: Vector3 = a[1].cubic_interpolate_in_time(b[1], pre[1], post[1], f, span, t0, t1)
	var turn: Quaternion = a[2].spherical_cubic_interpolate_in_time(b[2], pre[2], post[2], f, span, t0, t1)
	return Transform3D(Basis(turn), hand)
