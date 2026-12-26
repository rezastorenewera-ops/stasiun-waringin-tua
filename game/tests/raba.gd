extends "res://tests/tamat2.gd"
## What stands in the way at a place.   -- raba x z
func run() -> void:
	await ready_(); state({"bangun": true, "surat": true, "daftar": true, "karcis": true, "lubang": true, "pintu_tiga": true, "makan": true, "pintu_makan": true, "satu": true}, "s2", "x"); var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame
	var q := Vector3(float(a[1]), 0, float(a[2])); print("bentuk ", p.get_node("CollisionShape3D").shape if p.has_node("CollisionShape3D") else p.find_children("*", "CollisionShape3D", true, false).map(func(x): return [x.shape, x.position, x.shape.get("radius")]))
	for d in [Vector3(0.05, 0, 0), Vector3(-0.05, 0, 0), Vector3(0, 0, 0.05), Vector3(0, 0, -0.05), Vector3(0, -0.02, 0)]: p.global_position = q; var k = p.move_and_collide(d, true); print(d, " ", k.get_collider().get_parent().name + "/" + k.get_collider().name + "/" + str(k.get_collider_shape().name) + str(k.get_position()) + str(k.get_normal()) if k else "bebas")
	c.forget(); get_tree().quit()
