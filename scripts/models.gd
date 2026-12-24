## Tymczasowe modele z prostych brył, w palecie gry. Docelowo zastąpią je modele .glb.
class_name Models

const GREEN := Color("4f5a3c")
const CONCRETE := Color("7d7c76")
const RUST := Color("7a4a32")
const YELLOW := Color("b59a4a")
const SKIN := Color("b98f70")
const CREAM := Color("d9cfb8")
const DARK := Color("2e2c29")

static var _materials := {}


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.95
		var noise := FastNoiseLite.new()
		noise.frequency = 0.04
		noise.fractal_octaves = 5
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.62, 0.62, 0.62))
		ramp.set_color(1, Color.WHITE)
		var texture := NoiseTexture2D.new()
		texture.width = 256
		texture.height = 256
		texture.seamless = true
		texture.noise = noise
		texture.color_ramp = ramp
		m.albedo_texture = texture
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 0.45
		_materials[color] = m
	return _materials[color]


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


static func pivot(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = pos
	parent.add_child(node)
	return node


## Macha kończynami; amount 0 oznacza postój.
static func animate(model: Node3D, phase: float, amount: float) -> void:
	for i in 4:
		var leg := model.get_node_or_null("Leg%d" % i) as Node3D
		if leg:
			leg.rotation.x = sin(phase + (PI if i == 1 or i == 2 else 0.0)) * 0.6 * amount
	for i in 2:
		var arm := model.get_node_or_null("Arm%d" % i) as Node3D
		if arm:
			arm.rotation.x = sin(phase + (PI if i == 0 else 0.0)) * 0.5 * amount


## Kurier patrzy w stronę -Z.
static func courier() -> Node3D:
	var n := Node3D.new()
	for x in [-0.14, 0.14]:
		var leg := pivot(n, "Leg%d" % (0 if x < 0 else 1), Vector3(x, 0.82, 0))
		box(leg, Vector3(0.2, 0.75, 0.22), Vector3(0, -0.37, 0), CONCRETE)
		box(leg, Vector3(0.22, 0.18, 0.32), Vector3(0, -0.73, -0.04), RUST)
	box(n, Vector3(0.55, 0.65, 0.3), Vector3(0, 1.15, 0), YELLOW)
	for x in [-0.37, 0.37]:
		var arm := pivot(n, "Arm%d" % (0 if x < 0 else 1), Vector3(x, 1.42, 0))
		box(arm, Vector3(0.15, 0.65, 0.18), Vector3(0, -0.3, 0), YELLOW)
		box(arm, Vector3(0.11, 0.13, 0.13), Vector3(0, -0.68, 0), SKIN)
		if x > 0:
			box(arm, Vector3(0.06, 0.06, 0.75), Vector3(0, -0.68, -0.3), RUST)
	box(n, Vector3(0.26, 0.26, 0.26), Vector3(0, 1.63, 0), SKIN)
	box(n, Vector3(0.34, 0.3, 0.3), Vector3(0, 1.68, 0.06), YELLOW)
	box(n, Vector3(0.46, 0.66, 0.24), Vector3(0, 1.18, 0.28), GREEN)
	box(n, Vector3(0.6, 0.18, 0.2), Vector3(0, 1.6, 0.3), GREEN)
	box(n, Vector3(0.3, 0.26, 0.1), Vector3(0, 1.08, 0.44), CONCRETE)
	return n


static func dog(fur: Color, harness: bool) -> Node3D:
	var n := Node3D.new()
	box(n, Vector3(0.28, 0.28, 0.65), Vector3(0, 0.48, 0), fur)
	var i := 0
	for x in [-0.1, 0.1]:
		for z in [-0.24, 0.24]:
			var leg := pivot(n, "Leg%d" % i, Vector3(x, 0.38, z))
			box(leg, Vector3(0.08, 0.36, 0.09), Vector3(0, -0.2, 0), fur)
			i += 1
	box(n, Vector3(0.24, 0.24, 0.25), Vector3(0, 0.7, -0.38), fur)
	box(n, Vector3(0.12, 0.1, 0.16), Vector3(0, 0.66, -0.56), fur)
	box(n, Vector3(0.07, 0.17, 0.04), Vector3(0.09, 0.88, -0.36), fur)
	box(n, Vector3(0.1, 0.05, 0.08), Vector3(-0.12, 0.81, -0.38), fur)
	box(n, Vector3(0.07, 0.24, 0.07), Vector3(0, 0.68, 0.36), fur, Vector3(0.6, 0, 0))
	if harness:
		box(n, Vector3(0.3, 0.3, 0.28), Vector3(0, 0.49, -0.08), GREEN)
		box(n, Vector3(0.07, 0.17, 0.18), Vector3(-0.18, 0.48, -0.08), YELLOW)
	return n
