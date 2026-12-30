extends SceneTree
## Puts the owner's two models (rewrite sonic/scene.gltf, miles.fbx) on the game's bones and into its size. Needs no Blender.
## Put both into an empty Godot project as sonic/scene.gltf and miles/miles.fbx, import it once, then:
##   godot --headless --path <that project> -s <this file> -- <folder for the two .glb files>
## Hands and feet hang on bones of their own in the originals (they were moved by IK): here they go on the arms and legs. Meshes that share a
## material become one. The sources aren't changed.

const FINGERS := {"Thumb": "thumb", "Index": "f_index", "Middle": "f_middle", "Ring": "f_ring", "Little": "f_pinky"}
## AltColors goes by these: eyes, mouth and skin stay as they are.
const NAMES := {"Mat.5": "Gloves", "Mat.1": "Skin", "Mat.001": "Fur", "Mat.009": "EyeWhite", "Mat.2": "Buckle", "Mat.6": "Shoes", "Mat.010": "Eyes", "Mat.3": "Nose", "Mat.4": "Mouth"}


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	_fit("res://sonic/scene.gltf", out + "/rewrite_sonic.glb", 1.75, "DEF-spine.003", "Arm5", "Leg4",
		func(m: MeshInstance3D, mat: BaseMaterial3D) -> bool: return m.name.begins_with("Object_") and mat.resource_name.begins_with("Material.")) # Pictures of a blink nobody plays.
	_fit("res://miles/miles.fbx", out + "/goner.glb", 1.5, "DEF-spine.003", "Arm4", "Leg3", func(m: MeshInstance3D, _mat: BaseMaterial3D) -> bool: return m.name == "Cube")
	quit()


## "Left Arm3_12" -> "Left Arm3": the converter numbered them.
static func _plain(n: String) -> String:
	var i := n.rfind("_")
	return n.left(i) if i > 0 and n.substr(i + 1).is_valid_int() else n


static func _named(n: String, chest: String, elbow: String, knee: String) -> String:
	if n in ["Hips", "Head"]:
		return "DEF-" + n.to_lower()
	if n == "Body":
		return chest
	for side: String in ["Left", "Right"]:
		if not n.begins_with(side + " "):
			continue
		var s := "." + side[0]
		var p := n.trim_prefix(side + " ")
		if p in ["Arm", "Arm1"]: return "DEF-upper_arm" + s
		if p == elbow: return "DEF-forearm" + s
		if p == "Hand": return "DEF-hand" + s
		if p == "Leg": return "DEF-thigh" + s
		if p == knee: return "DEF-shin" + s
		if p == "Shoe": return "DEF-foot" + s
		for f: String in FINGERS:
			if p.begins_with(f + " Finger") and p.right(1).is_valid_int():
				return "DEF-%s.0%s%s" % [FINGERS[f], p.right(1), s]
		return p.replace(" ", "_") + s
	return n.replace(" ", "_")


func _fit(src: String, dst: String, tall: float, chest: String, elbow: String, knee: String, drop: Callable) -> void:
	var scene: Node3D = (load(src) as PackedScene).instantiate()
	root.add_child(scene)
	var old: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var to_world := Transform3D.IDENTITY
	var n3: Node = old
	while n3 is Node3D:
		to_world = (n3 as Node3D).transform * to_world
		n3 = n3.get_parent()
	var meshes: Array = scene.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.skin != null and not drop.call(m, m.mesh.surface_get_material(0)))
	# How tall it is, and where its soles are.
	var low := INF
	var high := -INF
	for m: MeshInstance3D in meshes:
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			for v in a[Mesh.ARRAY_VERTEX].size():
				var y := (to_world * _placed(old, m.skin, a, v) * (a[Mesh.ARRAY_VERTEX][v] as Vector3)).y
				low = minf(low, y)
				high = maxf(high, y)
	var k := tall / (high - low)
	print(src, " was ", high - low, " tall, soles at ", low)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(0, -low * k, 0)) * to_world
	var turned := Basis(fit.basis.orthonormalized())
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	var names := {}
	var kept := {}
	var chest_b := -1
	for b in old.get_bone_count():
		var plain := _plain(old.get_bone_name(b))
		if plain.ends_with("_end"):
			continue
		names[plain] = b
	for b in old.get_bone_count():
		var plain := _plain(old.get_bone_name(b))
		if not names.has(plain):
			continue
		var new_name := _named(plain, chest, elbow, knee)
		if plain == "Hips": # A back that bends in two places: theirs had none.
			kept[b] = sk.add_bone(new_name)
			chest_b = sk.add_bone("DEF-spine.001")
			continue
		kept[b] = sk.add_bone(new_name)
	var at := {} # New bone -> where it is.
	for b: int in kept:
		var g := old.get_bone_global_rest(b)
		at[kept[b]] = Transform3D(turned * g.basis.orthonormalized(), fit * g.origin)
	var hips: int = kept[names.Hips]
	var body: int = kept[names.Body]
	at[chest_b] = Transform3D(at[hips].basis, (at[hips].origin as Vector3).lerp(at[body].origin, 0.35))
	for b: int in kept:
		var plain := _plain(old.get_bone_name(b))
		var p: int = kept.get(old.get_bone_parent(b), -1)
		if plain == "Body": p = chest_b
		elif plain == "Head" or plain in ["Left Arm", "Left Arm1", "Right Arm", "Right Arm1"]: p = body
		elif plain.begins_with("IK ") and plain.ends_with("Wrist"): p = _last_of(kept, old, plain.split(" ")[1] + " Glove")
		elif plain.begins_with("IK ") and plain.ends_with("Ankle"): p = _last_of(kept, old, plain.split(" ")[1] + " Sock")
		sk.set_meta("p%d" % kept[b], p)
	sk.set_meta("p%d" % chest_b, hips)
	for b in sk.get_bone_count():
		sk.set_bone_parent(b, sk.get_meta("p%d" % b))
	for b in sk.get_bone_count():
		var p := sk.get_bone_parent(b)
		sk.set_bone_rest(b, (at[p] as Transform3D).affine_inverse() * at[b] if p >= 0 else at[b])
		sk.remove_meta("p%d" % b)
	sk.reset_bone_poses()
	var skin := Skin.new()
	for b in sk.get_bone_count():
		skin.add_bind(b, (at[b] as Transform3D).affine_inverse())
	# All surfaces with the same material together.
	var tools := {}
	for m: MeshInstance3D in meshes:
		for i in m.mesh.get_surface_count():
			var mat: BaseMaterial3D = m.mesh.surface_get_material(i)
			var key := mat.resource_name
			if not tools.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = [st, mat]
			var a := m.mesh.surface_get_arrays(i)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
			var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
			var st: SurfaceTool = tools[key][0]
			var mirrored := {}
			for q in idx.size():
				var v := idx[q]
				if q % 3 != 0 and mirrored.get(idx[q - q % 3], false): # That half was made by turning the other one inside out.
					v = idx[q - q % 3 + 3 - q % 3]
				elif q % 3 == 0:
					mirrored[v] = (fit * _placed(old, m.skin, a, v)).basis.determinant() < 0.0
				var there := fit * _placed(old, m.skin, a, v)
				st.set_normal((there.basis.inverse().transposed() * (a[Mesh.ARRAY_NORMAL][v] as Vector3)).normalized())
				st.set_uv(a[Mesh.ARRAY_TEX_UV][v] if a[Mesh.ARRAY_TEX_UV] else Vector2.ZERO)
				var bones := PackedInt32Array()
				var weights := PackedFloat32Array()
				for j in 4:
					var w: float = a[Mesh.ARRAY_WEIGHTS][v * per + j]
					var bind: int = a[Mesh.ARRAY_BONES][v * per + j]
					var was := m.skin.get_bind_bone(bind)
					if was < 0:
						was = old.find_bone(m.skin.get_bind_name(bind))
					bones.append(kept.get(was, hips) if w > 0.0 else 0)
					weights.append(w)
				st.set_bones(bones)
				st.set_weights(weights)
				st.add_vertex(there * (a[Mesh.ARRAY_VERTEX][v] as Vector3))
	var top := Node3D.new()
	top.name = "Rig"
	root.add_child(top)
	top.add_child(sk)
	sk.owner = top
	for key: String in tools:
		var mesh := ArrayMesh.new()
		(tools[key][0] as SurfaceTool).index()
		(tools[key][0] as SurfaceTool).commit(mesh)
		var paint: BaseMaterial3D = tools[key][1].duplicate()
		paint.resource_name = NAMES.get(key, key) if "sonic" in src else ("Eyes" if key in ["Mat.5", "Pupils1"] else key)
		mesh.surface_set_material(0, paint)
		var n := MeshInstance3D.new()
		n.name = key.replace(".", "_")
		n.mesh = mesh
		n.skin = skin
		sk.add_child(n)
		n.owner = top
		n.skeleton = NodePath("..")
		print("  ", key, " ", mesh.surface_get_array_index_len(0) / 3, " triangles ", mesh.get_aabb(), " ", tools[key][1].albedo_color)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	print("  export ", doc.append_from_scene(top, st), " ", doc.write_to_filesystem(st, dst))
	scene.queue_free()


static func _last_of(kept: Dictionary, old: Skeleton3D, plain: String) -> int:
	for b: int in kept:
		if _plain(old.get_bone_name(b)) == plain:
			return kept[b]
	return -1


## From the mesh to where the bones hold this corner at rest, seen from the skeleton.
static func _placed(old: Skeleton3D, skin: Skin, a: Array, v: int) -> Transform3D:
	var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
	var sum := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	var all := 0.0
	for j in per:
		var w: float = a[Mesh.ARRAY_WEIGHTS][v * per + j]
		if w <= 0.0:
			continue
		var bind: int = a[Mesh.ARRAY_BONES][v * per + j]
		var b := skin.get_bind_bone(bind)
		if b < 0:
			b = old.find_bone(skin.get_bind_name(bind))
		var t := old.get_bone_global_rest(b) * skin.get_bind_pose(bind)
		for c in 3:
			sum.basis[c] += t.basis[c] * w
		sum.origin += t.origin * w
		all += w
	if all <= 0.0:
		return Transform3D.IDENTITY
	for c in 3:
		sum.basis[c] /= all
	sum.origin /= all
	return sum
