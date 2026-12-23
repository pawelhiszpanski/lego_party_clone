extends Node3D

static var materials = {}
static var meshes = {}

func mount(parent, pos, title="Pivot"):
	var n = Node3D.new()
	n.name = title
	parent.add_child(n)
	n.position = pos
	return n

func paint(color, glow=false, metal=0.15):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.metallic = metal
	m.roughness = 0.26
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if m.albedo_color.a < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func shape(parent, pos, size, color, kind="ball"):
	if not meshes.has(kind):
		var mesh
		match kind:
			"box": mesh = BoxMesh.new()
			"disc":
				mesh = CylinderMesh.new()
				mesh.height = 1
				mesh.radial_segments = 48
			"plane": mesh = QuadMesh.new()
			_:
				mesh = SphereMesh.new()
				mesh.radial_segments = 64 if kind=="shell" else (7 if kind=="rock" else 20)
				mesh.rings = 36 if kind=="shell" else (4 if kind=="rock" else 10)
		meshes[kind] = mesh
	var n = MeshInstance3D.new()
	n.mesh = meshes[kind]
	if color is String:
		if not materials.has(color):
			materials[color] = paint(color)
		color = materials[color]
	n.material_override = color
	parent.add_child(n)
	n.position = pos
	n.scale = size
	return n

func box(parent,p,s,c):
	return shape(parent,p,s,c,"box")

func disc(parent,y,d,h,c):
	return shape(parent,Vector3.UP*y,Vector3(d,h,d),c,"disc")

func halo(parent,y,r,w,c):
	var n = MeshInstance3D.new()
	var mesh = TorusMesh.new()
	mesh.outer_radius = r+w
	mesh.inner_radius = r-w
	mesh.rings = 64
	mesh.ring_segments = 8
	n.mesh = mesh
	n.material_override = c
	parent.add_child(n)
	n.position.y = y
	return n

func shader_mat(shader):
	var m = ShaderMaterial.new()
	m.shader = shader
	return m
