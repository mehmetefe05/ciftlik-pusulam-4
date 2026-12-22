class_name Gorsel
## Model, malzeme ve küçük görsel yardımcılar.

static var _mesh := {}
static var _mat := {}
const RENK := {
	"bitki": Color(.36, .60, .30), "toprak": Color(.80, .52, .38),
	"ahsap": Color(1, .93, .84), "ahsap_koyu": Color(.62, .48, .40), "cay": Color(.62, .20, .06), "yesil": Color(.22, .42, .34), "krem": Color(.95, .92, .86), "beyaz": Color(.94, .95, .96),
	"mavi": Color(.15, .38, .64), "metal": Color(.80, .82, .83), "koyu": Color(.17, .17, .19), "kirmizi": Color(.76, .18, .14), "cuval": Color(.80, .60, .38), "mermer": Color(.93, .92, .9),
	"bitki_sap": Color(.42, .52, .26), "toprak_koyu": Color(.30, .19, .12), "karton_ic": Color(.74, .56, .36), "kagit": Color(.90, .76, .54)}
## Kendi UV'siyle dokulu çizilen eşya malzemeleri (doku adı = malzeme adı)
const DOKULU := {"karton": .85, "yaprak": .55}


static func duz(c: Color, p: float = .6, m: float = 0.0) -> StandardMaterial3D:
	var k := "%s%.2f%.2f" % [c.to_html(), p, m]
	if not _mat.has(k):
		var s := StandardMaterial3D.new()
		s.albedo_color = c
		s.roughness = p
		s.metallic = m
		_mat[k] = s
	return _mat[k]


static func resim(yol: String, p: float = .6) -> StandardMaterial3D:
	var k := yol + str(p)
	if not _mat.has(k):
		var s := StandardMaterial3D.new()
		s.albedo_texture = load(Dil.doku(yol))
		s.roughness = p
		s.metallic_specular = .4
		_mat[k] = s
	return _mat[k]


static func isiksiz(yol: String, c: Color = Color.WHITE) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if yol != "":
		s.albedo_texture = load(Dil.doku(yol))
	s.albedo_color = c
	return s


static func _ilk_mesh(n: Node) -> Mesh:
	if n is MeshInstance3D:
		return (n as MeshInstance3D).mesh
	for c in n.get_children():
		var m := _ilk_mesh(c)
		if m:
			return m
	return null


static func mesh(yol: String) -> Mesh:
	if not _mesh.has(yol):
		var s := (load("res://models/%s.glb" % yol) as PackedScene).instantiate()
		_mesh[yol] = _ilk_mesh(s)
		s.free()
	return _mesh[yol]


static func kg(u: String) -> bool:
	return Veri.URUN[u].get("kg", false)


## Manav ürünü tanesi (küre, biraz basık)
static func manav_mesh(u: String) -> Mesh:
	var k := "manav" + u
	if not _mesh.has(k) and ResourceLoader.exists("res://models/manav/%s.glb" % u):
		# birim ölçüde Blender modeli: ürünün boyuna büyütülür
		var s := (load("res://models/manav/%s.glb" % u) as PackedScene).instantiate()
		var ms := _ilk_mesh(s)
		s.free()
		var b: Vector3 = Veri.URUN[u]["b"]
		var am := ArrayMesh.new()
		for i in ms.get_surface_count():
			var ar: Array = ms.surface_get_arrays(i)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			for j in v.size():
				v[j] *= b
				if n.size() > j:
					n[j] = (n[j] / b).normalized()
			ar[Mesh.ARRAY_VERTEX] = v
			ar[Mesh.ARRAY_NORMAL] = n
			ar[Mesh.ARRAY_TANGENT] = null
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		_mesh[k] = am
	if not _mesh.has(k) and u in ["salatalik", "biber"]:
		var c := CapsuleMesh.new()
		var cb: Vector3 = Veri.URUN[u]["b"]
		c.radius = cb.x / 2
		c.height = cb.y
		c.radial_segments = 24
		c.rings = 8
		_mesh[k] = c
	if not _mesh.has(k):
		var s := SphereMesh.new()
		var b: Vector3 = Veri.URUN[u]["b"]
		s.radius = b.x / 2
		s.height = b.y
		s.radial_segments = 32
		s.rings = 16
		_mesh[k] = s
	return _mesh[k]


static func manav_mat(u: String) -> StandardMaterial3D:
	if ResourceLoader.exists("res://models/manav/%s.glb" % u):
		# renk modelin köşe renginde (çanak, sap, benek)
		var k := "manav_vc" + u
		if not _mat.has(k):
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = .42 if u in ["domates", "biber", "limon", "salatalik", "sogan"] else .8
			m.metallic_specular = .45
			_mat[k] = m
		return _mat[k]
	return duz({"domates": Color(.82, .14, .08), "patates": Color(.72, .54, .30), "sogan": Color(.70, .36, .14), "salatalik": Color(.16, .38, .10), "biber": Color(.42, .68, .16), "limon": Color(.95, .80, .12)}[u], .45 if u in ["domates", "biber", "limon"] else .8)


static func urun(u: String) -> MeshInstance3D:
	if kg(u):
		# kesekâğıdında birkaç tane
		var t := MeshInstance3D.new()
		t.mesh = mesh("kesekagidi")
		t.material_override = duz(Color(.74, .58, .38), .9)
		t.position.y = .075
		var kok := MeshInstance3D.new()
		kok.mesh = BoxMesh.new()
		(kok.mesh as BoxMesh).size = Vector3(.001, .001, .001)
		kok.add_child(t)
		for i in 3:
			var q := MeshInstance3D.new()
			q.mesh = manav_mesh(u)
			q.material_override = manav_mat(u)
			q.position = Vector3(-.04 + i * .04, .16 + (i % 2) * .01, (i % 2) * .02)
			kok.add_child(q)
		return kok
	var m := MeshInstance3D.new()
	m.mesh = mesh("urun/" + u)
	m.material_override = urun_mat(u)
	return m


static func urun_mat(u: String) -> StandardMaterial3D:
	return resim("urun/" + u, .75 if Veri.URUN[u]["yer"] == "ekmek" else .42)


## Renkleri malzeme adından gelen eşya (kasa, pos, araba…)
static func esya(ad: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh(ad)
	for i in m.mesh.get_surface_count():
		var k := m.mesh.surface_get_material(i).resource_name
		if DOKULU.has(k):
			m.set_surface_override_material(i, resim(k, DOKULU[k]))
		elif k.begins_with("ahsap"):
			var w := resim("ahsap", .6 if k == "ahsap" else .61)
			w.albedo_color = RENK[k]
			m.set_surface_override_material(i, w)
		else:
			m.set_surface_override_material(i, duz(RENK.get(k, Color.WHITE), .3 if k == "metal" else .5, .5 if k == "metal" else 0.0))
	return m


## Arayüz için ürünün küçük ön yüz resmi
static func kucuk(u: String) -> Texture2D:
	var k := "kucuk" + u
	if not _mat.has(k):
		var a := AtlasTexture.new()
		a.atlas = load(Dil.doku("urun/" + u))
		var b: Vector3 = Veri.URUN[u]["b"]
		var o := b.x / b.y
		if a.atlas.get_width() > 600:
			a.region = {"gazoz": Rect2(350, 240, 324, 215), "su": Rect2(350, 225, 324, 190), "deterjan": Rect2(350, 110, 324, 292), "kola": Rect2(350, 190, 324, 180), "yag": Rect2(350, 222, 324, 210), "kolonya": Rect2(350, 232, 324, 212)}.get(u, Rect2(350, 140, 324, 290))
		elif Veri.URUN[u]["yer"] == "manav":
			a.region = Rect2(40, 80, 440, 360)
		elif Veri.URUN[u]["yer"] == "ekmek":
			a.region = Rect2(40, 120, 430, 270)
		elif o > 1.0:
			a.region = Rect2(0, 0, 512, 512 / o if u != "yumurta" else 220.0)
		else:
			a.region = Rect2(0, 0, minf(352, 512 * o), 512)
		_mat[k] = a
	return _mat[k]


static func kutu(b: Vector3, p: Vector3, m: Material, ust: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = b
	n.mesh = x
	n.material_override = m
	n.position = p
	ust.add_child(n)
	return n


static func yuzey(b: Vector2, p: Vector3, m: Material, ust: Node3D, don: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var x := QuadMesh.new()
	x.size = b
	n.mesh = x
	n.material_override = m
	n.position = p
	n.rotation_degrees = don
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(n)
	return n


static func para_mesh(v: int) -> Mesh:
	var k := "para%d" % v
	if not _mesh.has(k):
		if Dil.kagit_mi(v):
			# hafif kıvrık banknot
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var w := .30
			var h := .15
			for i in 8:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := (i + q.x) / 8.0
					st.set_uv(Vector2(a, q.y))
					st.set_smooth_group(0)
					st.add_vertex(Vector3((a - .5) * w, .006 * cos(a * TAU) + .007, (q.y - .5) * h))
			st.generate_normals()
			_mesh[k] = st.commit()
		else:
			var c := CylinderMesh.new()
			var r := Dil.madeni_r(v)
			c.top_radius = r
			c.bottom_radius = r
			c.height = .010
			c.radial_segments = 28
			c.rings = 0
			_mesh[k] = c
	return _mesh[k]


static func para(v: int) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = para_mesh(v)
	n.add_child(m)
	if Dil.kagit_mi(v):
		var s := resim(Dil.para_doku(v), .8)
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = s
	else:
		m.material_override = duz(Dil.madeni_renk(v), .35, .6)
		m.position.y = .005
		var q := MeshInstance3D.new()
		var d := CylinderMesh.new()
		d.top_radius = (m.mesh as CylinderMesh).top_radius * .995
		d.bottom_radius = d.top_radius
		d.height = .0005
		var yz := _disk(d.top_radius)
		q.mesh = yz
		q.material_override = resim(Dil.para_doku(v), .4)
		q.position.y = .0108
		n.add_child(q)
	return n


static func _disk(r: float) -> Mesh:
	var k := "disk%.4f" % r
	if not _mesh.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			var a := TAU * i / 28
			var b := TAU * (i + 1) / 28
			for p: Vector2 in [Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(b), sin(b))]:
				st.set_normal(Vector3.UP)
				st.set_uv(p * .5 + Vector2(.5, .5))
				st.add_vertex(Vector3(p.x * r, 0, p.y * r))
		_mesh[k] = st.commit()
	return _mesh[k]


static func golge(r: float) -> MeshInstance3D:
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, .42))
	gr.set_color(1, Color(0, 0, 0, 0))
	g.gradient = gr
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(.5, .5)
	g.fill_to = Vector2(1, .5)
	g.width = 64
	g.height = 64
	if not _mat.has("golge"):
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.albedo_texture = g
		_mat["golge"] = s
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(r, r) * 2.0
	m.mesh = q
	m.material_override = _mat["golge"]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
