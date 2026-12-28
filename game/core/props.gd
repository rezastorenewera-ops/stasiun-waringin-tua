extends RefCounted
## Small fittings share a surface and the light probes of the parent prop.
const EBONY := Color(0.026,0.020,0.017,0.33)
const BRASS := Color(0.47,0.28,0.115,0.17)
const PAPER := Color(0.64,0.51,0.33,0.7)
const HOLE := Color(0.003,0.002,0.001,0.95)
var surface := SurfaceTool.new()

func start() -> void:
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)

func part(mesh: PrimitiveMesh, at: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var data := mesh.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	for k in data[Mesh.ARRAY_INDEX]:
		surface.set_normal(basis*normals[k])
		surface.set_color(Color(0.87,0.67,0.90))
		surface.set_custom(0,tint)
		surface.add_vertex(at+basis*points[k])

func disc(at: Vector3, radius: float, height: float, tint: Color, basis := Basis.IDENTITY, segments := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = segments
	mesh.rings = 0
	mesh.height = height
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	part(mesh,at,tint,basis)

func box(at: Vector3, dims: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dims
	part(mesh,at,tint,basis)

func finish(parent: Node3D, mat: Material) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	surface.index()
	surface.set_material(mat)
	prop.mesh = surface.commit()
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(prop)
	return prop

func fit(station: Node3D) -> void:
	var phone := station.get_node_or_null("Props/gagang") as Node3D
	if not phone or phone.get_child_count() == 0: return
	var handle := phone.get_child(0) as MeshInstance3D
	if not handle: return
	var mat := handle.mesh.surface_get_material(0)
	if not mat is ShaderMaterial or not mat.shader.code.contains("character.gdshaderinc"): return
	# Metal ferrules and the grooved bakelite earpieces move with the hand.
	start()
	for side in [-1,1]:
		var x: float = 0.09*side
		disc(Vector3(x,-0.019,0),0.032,0.007,BRASS)
		disc(Vector3(x,-0.026,0),0.034,0.008,EBONY)
		disc(Vector3(x,-0.031,0),0.027,0.003,HOLE)
		disc(Vector3(x,-0.033,0),0.020,0.002,EBONY)
		disc(Vector3(side*0.058,0.022,0),0.0155,0.006,BRASS,Basis(Vector3.BACK,PI/2))
	finish(phone,mat)
	# The desk set stays on the table when the handset is lifted.
	if not station.has_node("Props/sekring"): return
	start()
	var tilt := Basis(Vector3.RIGHT,0.52)
	var center := Vector3(0,-0.052,0.098)
	var axle := tilt.y
	disc(center,0.065,0.022,EBONY,tilt,36)
	disc(center+axle*0.012,0.060,0.004,BRASS,tilt,36)
	disc(center+axle*0.015,0.054,0.003,EBONY,tilt,36)
	disc(center+axle*0.017,0.025,0.003,BRASS,tilt,28)
	disc(center+axle*0.019,0.021,0.002,PAPER,tilt,28)
	for i in 10:
		var a := -0.48+float(i)*0.54
		var at := center+tilt*Vector3(cos(a)*0.042,0.017,sin(a)*0.042)
		disc(at,0.0098,0.0018,BRASS,tilt,12)
		disc(at+axle*0.0012,0.0082,0.0012,HOLE,tilt,12)
	box(center+tilt*Vector3(0.046,0.024,-0.03),Vector3(0.026,0.008,0.007),BRASS,tilt)
	for side in [-1,1]:
		for z in [-0.018,0.018]:
			box(Vector3(0.054*side,-0.011,z),Vector3(0.009,0.056,0.009),EBONY)
			disc(Vector3(0.054*side,0.017,z),0.006,0.004,BRASS)
	var base := finish(phone.get_parent(),mat)
	base.transform = phone.transform
	var fuse := station.get_node("Props/sekring") as Node3D
	start()
	for side in [-1,1]:
		disc(Vector3(0,side*0.073,0),0.026,0.013,BRASS)
		disc(Vector3(0,side*0.056,0),0.025,0.004,EBONY)
	disc(Vector3.ZERO,0.0246,0.054,PAPER)
	for y in [-0.022,0.022]: disc(Vector3(0,y,0),0.025,0.003,Color(0.36,0.045,0.015,0.62))
	finish(fuse,mat)
