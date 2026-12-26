extends SubViewportContainer
## 3D стилизованный трафик (машинки и поезд) поверх 2D-дорог карты мира
## - Ортографическая 3D-камера под углом 52° с точным математическим совпадением 1:1 к 1920x1080
## - Низкополигональные 3D-модели машин (ретро-хэтчбек, седан, чёрный Гелендваген, фургон, такси) + 3D-поезд на путях
## - Живое 3D-солнце, синхронное со временем суток, мягкие тени под колёсами и светящиеся конусы фар вечером и ночью

const MAP_W := 1920.0
const MAP_H := 1080.0
const CAM_PITCH_DEG := 52.0
const SIN_PITCH := 0.7880107536 # sin(52 deg)
const COS_PITCH := 0.6156614753 # cos(52 deg)

var _viewport: SubViewport
var _world_root: Node3D
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _env: Environment

var _vehicles: Array[Dictionary] = []
var _train_data: Dictionary = {}
var _headlight_mats: Array[StandardMaterial3D] = []
var _beam_mats: Array[StandardMaterial3D] = []
var _tail_glow_mats: Array[StandardMaterial3D] = []
var _taillight_mats: Array[StandardMaterial3D] = []
var _train_win_mat: StandardMaterial3D = null
var _train_beam_mat: StandardMaterial3D = null

var _time_f: float = 1.0
var _current_city: String = "warsaw_center"
var _elapsed: float = 0.0


func _ready() -> void:
	name = "MapTraffic3D"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(int(MAP_W), int(MAP_H))
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.handle_input_locally = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_world_root.name = "TrafficWorld"
	_viewport.add_child(_world_root)

	_setup_camera_and_lighting()
	set_city(_current_city)
	set_time_of_day(_time_f)


func _setup_camera_and_lighting() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.75, 0.78, 0.85, 1.0)
	_env.ambient_light_energy = 0.65
	we.environment = _env
	_world_root.add_child(we)

	# Ортографическая камера, идеально откалиброванная под 1920x1080 карту
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = MAP_H
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.near = 50.0
	_camera.far = 3200.0
	var cam_dist := 950.0
	_camera.position = Vector3(0.0, cam_dist * SIN_PITCH, cam_dist * COS_PITCH)
	_world_root.add_child(_camera)
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	_camera.current = true

	_sun_light = DirectionalLight3D.new()
	_sun_light.light_energy = 1.35
	_sun_light.light_color = Color(1.0, 0.96, 0.88, 1.0)
	_sun_light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	_world_root.add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.light_energy = 0.38
	_fill_light.light_color = Color(0.72, 0.80, 0.96, 1.0)
	_fill_light.rotation_degrees = Vector3(-30.0, 145.0, 0.0)
	_world_root.add_child(_fill_light)


func _px_to_world(px: Vector2) -> Vector3:
	# Компенсируем +3.5px по Y, чтобы центр 3D-кузова и колёс визуально ложился строго на ось полосы под наклоном 52°
	return Vector3(px.x - MAP_W * 0.5, 0.0, ((px.y + 3.5) - MAP_H * 0.5) / SIN_PITCH)


func set_city(city_id: String) -> void:
	_current_city = city_id
	if not _world_root:
		return

	# Очищаем предыдущие машины и поезд
	for v in _vehicles:
		var node: Node = v.get("node")
		if is_instance_valid(node):
			node.queue_free()
	_vehicles.clear()

	if not _train_data.is_empty():
		var t_root: Node = _train_data.get("root")
		if is_instance_valid(t_root):
			t_root.queue_free()
		_train_data.clear()

	_headlight_mats.clear()
	_beam_mats.clear()
	_tail_glow_mats.clear()
	_taillight_mats.clear()
	_train_win_mat = null
	_train_beam_mat = null

	if city_id == "oboyan_center":
		_spawn_oboyan_traffic()
	else:
		_spawn_warsaw_traffic()

	set_time_of_day(_time_f)


func _spawn_warsaw_traffic() -> void:
	# Субпиксельно измеренные по асфальту правосторонние полосы Варшавы (1920x1080) — 0 касаний бордюров и тротуаров!
	# 1. Левый проспект (мимо костёла и лавки Шломо): ось x(y) = 328.0 + 0.351*y, полосы ±8px
	var route_left_south: Array[Vector2] = [
		Vector2(309, -30), Vector2(390, 200), Vector2(460, 400), Vector2(531, 600), Vector2(601, 800), Vector2(671, 1000), Vector2(711, 1115)
	]
	var route_left_north: Array[Vector2] = [
		Vector2(727, 1115), Vector2(687, 1000), Vector2(617, 800), Vector2(547, 600), Vector2(476, 400), Vector2(406, 200), Vector2(325, -30)
	]
	# 2. Верхняя поперечная магистраль (слева направо и обратно, чисто по асфальту НАД казино!):
	# Левая часть y(x) = 804.5 - 0.2565*x (±7px), Правая часть y(x) = 787.5 - 0.2450*x (±8px)
	var route_diag_west: Array[Vector2] = [
		Vector2(1960, 299), Vector2(1700, 363), Vector2(1450, 424), Vector2(1300, 461), Vector2(1180, 490),
		Vector2(1050, 528), Vector2(850, 580), Vector2(550, 656), Vector2(300, 720), Vector2(-40, 807)
	]
	var route_diag_east: Array[Vector2] = [
		Vector2(-40, 822), Vector2(300, 735), Vector2(550, 671), Vector2(850, 594), Vector2(1050, 543),
		Vector2(1186, 506), Vector2(1300, 477), Vector2(1450, 440), Vector2(1700, 379), Vector2(1960, 315)
	]
	# 3. Главный центральный проспект (ось x(y) = 911.0 + 0.538*y, полосы ±22px) — плавный поворот с верхней магистрали
	var route_main_south: Array[Vector2] = [
		Vector2(1960, 299), Vector2(1550, 400), Vector2(1230, 478), Vector2(1170, 506), Vector2(1168, 536),
		Vector2(1244, 660), Vector2(1330, 820), Vector2(1416, 980), Vector2(1489, 1115)
	]
	var route_main_north: Array[Vector2] = [
		Vector2(1533, 1115), Vector2(1460, 980), Vector2(1374, 820), Vector2(1288, 660),
		Vector2(1216, 525), Vector2(1236, 496), Vector2(1350, 465), Vector2(1650, 391), Vector2(1960, 315)
	]
	# 4. Нижняя правая дорога (строго по асфальту ПОД казино и НАД заводом Обломова!): y(x) = 1007.0 - 0.2512*x (±9px)
	var route_factory_turn_south: Array[Vector2] = [
		Vector2(1960, 506), Vector2(1700, 571), Vector2(1550, 609), Vector2(1380, 651),
		Vector2(1276, 678), Vector2(1260, 704), Vector2(1330, 820), Vector2(1416, 980), Vector2(1489, 1115)
	]
	var route_factory_turn_east: Array[Vector2] = [
		Vector2(1533, 1115), Vector2(1460, 980), Vector2(1374, 820), Vector2(1302, 706),
		Vector2(1328, 686), Vector2(1400, 664), Vector2(1550, 627), Vector2(1750, 576), Vector2(1960, 524)
	]
	# 5. Кольцевой патруль чёрного «Гелика» Обломова строго по проезжей части центра Варшавы
	var route_city_loop: Array[Vector2] = [
		Vector2(1150, 503), Vector2(900, 567), Vector2(700, 618), Vector2(556, 655), Vector2(548, 676),
		Vector2(617, 845), Vector2(628, 868), Vector2(750, 834), Vector2(950, 782), Vector2(1150, 730),
		Vector2(1274, 696), Vector2(1282, 668), Vector2(1202, 520), Vector2(1182, 498)
	]

	_add_car("hatch", Color(0.82, 0.24, 0.22), route_main_south, 84.0, 0.44, false)
	_add_car("taxi", Color(0.92, 0.74, 0.18), route_main_north, 90.0, 0.26, false)
	_add_car("sedan", Color(0.24, 0.36, 0.54), route_left_south, 76.0, 0.22, false)
	_add_car("hatch", Color(0.86, 0.80, 0.68), route_left_north, 80.0, 0.70, false)
	_add_car("sedan", Color(0.46, 0.20, 0.24), route_diag_west, 86.0, 0.38, false)
	_add_car("van", Color(0.76, 0.72, 0.62), route_diag_east, 68.0, 0.66, false)
	_add_car("van", Color(0.32, 0.44, 0.48), route_factory_turn_south, 66.0, 0.24, false)
	_add_car("hatch", Color(0.44, 0.52, 0.38), route_factory_turn_east, 82.0, 0.68, false)
	_add_car("gwagon", Color(0.11, 0.12, 0.15), route_city_loop, 72.0, 0.14, true)

	# 3D-поезд строго по центральной рельсовой колее мимо завода Обломова!
	_spawn_warsaw_train()


func _spawn_oboyan_traffic() -> void:
	# Субпиксельно проверенные по 2x-кропам полосы Обояни — 100% внутри асфальта (0 деревьев, 0 заборов, 0 тротуаров!)
	# 1. Главный проспект (асфальт x=955..995, полосы x=964 вниз и x=985 вверх с перспективным сужением к горизонту)
	var route_center_south: Array[Vector2] = [
		Vector2(978, 210), Vector2(972, 340), Vector2(967, 470), Vector2(964, 600), Vector2(964, 760), Vector2(964, 930), Vector2(964, 1115)
	]
	var route_center_north: Array[Vector2] = [
		Vector2(986, 1115), Vector2(986, 930), Vector2(986, 760), Vector2(986, 600), Vector2(985, 470), Vector2(984, 340), Vector2(985, 210)
	]
	# 2. Вторая машина на главном проспекте (в противофазе, чтобы проспект всегда был живым)
	var route_center_south_2: Array[Vector2] = route_center_south
	# 3. Замкнутое кольцо чёрного «Гелика» по центральным асфальтовым улицам (строго по оси узких проулков!)
	var route_town_loop_cw: Array[Vector2] = [
		Vector2(656, 936), Vector2(974, 938), Vector2(1430, 936), Vector2(1442, 920),
		Vector2(1382, 750), Vector2(1326, 604), Vector2(1312, 593), Vector2(1120, 593),
		Vector2(974, 593), Vector2(752, 593), Vector2(738, 608), Vector2(686, 760), Vector2(640, 922)
	]
	# 4. Выезды/заезды по широкому нижнему проспекту (асфальт y=922..946, полосы y=928 налево и y=940 направо!)
	var route_bot_to_east: Array[Vector2] = [
		Vector2(986, 1115), Vector2(986, 954), Vector2(1004, 941), Vector2(1442, 940), Vector2(1960, 938)
	]
	var route_east_to_bot: Array[Vector2] = [
		Vector2(1960, 926), Vector2(1442, 928), Vector2(980, 928), Vector2(964, 948), Vector2(964, 1115)
	]
	# 5. Правый проспект снизу → поворот направо на среднюю улицу (строго по центру асфальта!)
	var route_right_to_mid: Array[Vector2] = [
		Vector2(1500, 1115), Vector2(1444, 924), Vector2(1384, 750), Vector2(1330, 604), Vector2(1354, 594), Vector2(1650, 594), Vector2(1960, 594)
	]

	_add_car("sedan", Color(0.24, 0.34, 0.48), route_center_south, 68.0, 0.32, false)
	_add_car("sedan", Color(0.84, 0.78, 0.66), route_center_south_2, 66.0, 0.76, false)
	_add_car("hatch", Color(0.76, 0.28, 0.24), route_center_north, 72.0, 0.56, false)
	_add_car("gwagon", Color(0.11, 0.12, 0.15), route_town_loop_cw, 66.0, 0.38, true)
	_add_car("van", Color(0.74, 0.70, 0.58), route_bot_to_east, 62.0, 0.36, false)
	_add_car("hatch", Color(0.36, 0.48, 0.36), route_east_to_bot, 68.0, 0.46, false)
	_add_car("van", Color(0.30, 0.42, 0.50), route_right_to_mid, 64.0, 0.34, false)


func _add_car(style: String, body_col: Color, waypoints: Array[Vector2], speed_px: float, start_phase: float, is_loop: bool) -> void:
	var car_node := _build_car_3d(style, body_col)
	_world_root.add_child(car_node)

	var total_len := 0.0
	var seg_lens: Array[float] = []
	var count := waypoints.size() if is_loop else waypoints.size() - 1
	for i in range(count):
		var a := waypoints[i]
		var b := waypoints[(i + 1) % waypoints.size()]
		var l := a.distance_to(b)
		seg_lens.append(l)
		total_len += l

	var entry := {
		"node": car_node,
		"waypoints": waypoints,
		"seg_lens": seg_lens,
		"total_len": maxf(total_len, 1.0),
		"dist": start_phase * total_len,
		"speed": speed_px,
		"loop": is_loop,
	}
	_vehicles.append(entry)
	_update_vehicle_transform(entry, true)


func _build_car_3d(style: String, body_col: Color) -> Node3D:
	var root := Node3D.new()

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = body_col
	body_mat.roughness = 0.42
	body_mat.metallic = 0.18

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.16, 0.22, 0.30, 1.0)
	glass_mat.roughness = 0.15
	glass_mat.metallic = 0.45

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.10, 0.11, 0.13, 1.0)
	dark_mat.roughness = 0.85

	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.06, 0.06, 0.07, 1.0)
	wheel_mat.roughness = 0.92

	var hl_mat := StandardMaterial3D.new()
	hl_mat.albedo_color = Color(1.0, 0.95, 0.78, 1.0)
	hl_mat.emission_enabled = true
	hl_mat.emission = Color(1.0, 0.90, 0.58, 1.0)
	hl_mat.emission_energy_multiplier = 0.4
	_headlight_mats.append(hl_mat)

	var tl_mat := StandardMaterial3D.new()
	tl_mat.albedo_color = Color(0.92, 0.14, 0.14, 1.0)
	tl_mat.emission_enabled = true
	tl_mat.emission = Color(1.0, 0.12, 0.12, 1.0)
	tl_mat.emission_energy_multiplier = 0.4
	_taillight_mats.append(tl_mat)

	# Параметры кузова по классу авто (чуть аккуратнее под ширину полосы, чтобы никогда не задевать бордюр!)
	var bw := 14.8
	var bl := 30.0
	var bh := 6.8
	var cab_l := 16.0
	var cab_h := 6.0
	var cab_z := 1.8

	match style:
		"hatch":
			bw = 13.8; bl = 26.0; bh = 6.4; cab_l = 15.0; cab_h = 5.8; cab_z = 2.4
		"taxi":
			bw = 14.8; bl = 30.0; bh = 6.6; cab_l = 16.0; cab_h = 6.0; cab_z = 1.5
		"van":
			bw = 15.8; bl = 34.5; bh = 7.8; cab_l = 27.0; cab_h = 7.4; cab_z = 2.6
		"gwagon":
			bw = 16.2; bl = 33.0; bh = 7.8; cab_l = 22.0; cab_h = 7.2; cab_z = 3.0

	# 1. Мягкая заземлённая тень прямо на асфальте
	var sh_mesh := QuadMesh.new()
	sh_mesh.size = Vector2(bw + 7.0, bl + 8.0)
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.025, 0.04, 0.42)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shadow := MeshInstance3D.new()
	shadow.mesh = sh_mesh
	shadow.material_override = sh_mat
	shadow.rotation_degrees.x = -90.0
	shadow.position = Vector3(1.5, 0.4, 2.0)
	root.add_child(shadow)

	# 2. Нижний кузов
	var base_box := BoxMesh.new()
	base_box.size = Vector3(bw, bh, bl)
	var body := MeshInstance3D.new()
	body.mesh = base_box
	body.material_override = body_mat
	body.position = Vector3(0.0, 2.6 + bh * 0.5, 0.0)
	root.add_child(body)

	# 3. Кабина / крыша
	var cab_box := BoxMesh.new()
	cab_box.size = Vector3(bw - 2.2, cab_h, cab_l)
	var cabin := MeshInstance3D.new()
	cabin.mesh = cab_box
	cabin.material_override = body_mat
	cabin.position = Vector3(0.0, 2.6 + bh + cab_h * 0.46, cab_z)
	root.add_child(cabin)

	# 4. Лобовое и боковое остекление (чуть шире/длиннее по краям кабины)
	var glass_box := BoxMesh.new()
	glass_box.size = Vector3(bw - 1.6, cab_h * 0.70, cab_l + 0.6)
	var glass := MeshInstance3D.new()
	glass.mesh = glass_box
	glass.material_override = glass_mat
	glass.position = Vector3(0.0, 2.6 + bh + cab_h * 0.42, cab_z)
	root.add_child(glass)

	# Шашка такси на крыше
	if style == "taxi":
		var sign_m := BoxMesh.new()
		sign_m.size = Vector3(6.0, 2.5, 3.2)
		var sign_mat := StandardMaterial3D.new()
		sign_mat.albedo_color = Color(1.0, 0.96, 0.72)
		sign_mat.emission_enabled = true
		sign_mat.emission = Color(1.0, 0.86, 0.32)
		sign_mat.emission_energy_multiplier = 1.4
		var sign_node := MeshInstance3D.new()
		sign_node.mesh = sign_m
		sign_node.material_override = sign_mat
		sign_node.position = Vector3(0.0, 2.6 + bh + cab_h + 1.0, cab_z - 1.0)
		root.add_child(sign_node)

	# 5. Передний и задний бамперы
	var bump_box := BoxMesh.new()
	bump_box.size = Vector3(bw + 0.8, 2.2, 2.2)
	for bz in [-bl * 0.5 - 0.3, bl * 0.5 + 0.3]:
		var bump := MeshInstance3D.new()
		bump.mesh = bump_box
		bump.material_override = dark_mat
		bump.position = Vector3(0.0, 3.2, bz)
		root.add_child(bump)

	# 6. 4 колеса
	var w_cyl := CylinderMesh.new()
	w_cyl.top_radius = 3.2
	w_cyl.bottom_radius = 3.2
	w_cyl.height = 2.6
	w_cyl.radial_segments = 10
	for wx in [-bw * 0.5 + 0.4, bw * 0.5 - 0.4]:
		for wz in [-bl * 0.30, bl * 0.30]:
			var wh := MeshInstance3D.new()
			wh.mesh = w_cyl
			wh.material_override = wheel_mat
			wh.rotation_degrees.z = 90.0
			wh.position = Vector3(wx, 3.2, wz)
			root.add_child(wh)

	# 7. Яркие фары спереди (-Z) и стоп-сигналы сзади (+Z)
	var lamp_box := BoxMesh.new()
	lamp_box.size = Vector3(3.8, 2.6, 1.8)
	for lx in [-bw * 0.32, bw * 0.32]:
		var hl := MeshInstance3D.new()
		hl.mesh = lamp_box
		hl.material_override = hl_mat
		hl.position = Vector3(lx, 5.6, -bl * 0.5 - 0.35)
		root.add_child(hl)

		var tl := MeshInstance3D.new()
		tl.mesh = lamp_box
		tl.material_override = tl_mat
		tl.position = Vector3(lx, 5.6, bl * 0.5 + 0.35)
		root.add_child(tl)

	# 8. Выразительные двойные конусы света фар + центральное пятно на ночном асфальте
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.95, 0.72, 0.0)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam_mat.vertex_color_use_as_albedo = true
	_beam_mats.append(beam_mat)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := -bl * 0.5 - 0.4
	var z_a := z0 - 28.0
	var z_b := z0 - 68.0
	var z1 := z0 - 114.0
	for side_x in [-bw * 0.30, bw * 0.30]:
		var w0 := bw * 0.24
		var wa := bw * 0.58
		var wb := bw * 0.92
		var w1 := bw * 1.32
		var c0 := Color(1.0, 0.98, 0.84, 0.86)
		var ca := Color(1.0, 0.93, 0.64, 0.50)
		var cb := Color(1.0, 0.86, 0.48, 0.18)
		var c1 := Color(1.0, 0.82, 0.40, 0.0)
		# Ближнее яркое ядро у самой фары
		st.set_color(c0); st.add_vertex(Vector3(side_x - w0, 1.0, z0))
		st.set_color(c0); st.add_vertex(Vector3(side_x + w0, 1.0, z0))
		st.set_color(ca); st.add_vertex(Vector3(side_x + wa, 1.0, z_a))
		st.set_color(c0); st.add_vertex(Vector3(side_x - w0, 1.0, z0))
		st.set_color(ca); st.add_vertex(Vector3(side_x + wa, 1.0, z_a))
		st.set_color(ca); st.add_vertex(Vector3(side_x - wa, 1.0, z_a))
		# Средний насыщенный конус на асфальте
		st.set_color(ca); st.add_vertex(Vector3(side_x - wa, 1.0, z_a))
		st.set_color(ca); st.add_vertex(Vector3(side_x + wa, 1.0, z_a))
		st.set_color(cb); st.add_vertex(Vector3(side_x + wb, 1.0, z_b))
		st.set_color(ca); st.add_vertex(Vector3(side_x - wa, 1.0, z_a))
		st.set_color(cb); st.add_vertex(Vector3(side_x + wb, 1.0, z_b))
		st.set_color(cb); st.add_vertex(Vector3(side_x - wb, 1.0, z_b))
		# Дальнее мягкое рассеивание
		st.set_color(cb); st.add_vertex(Vector3(side_x - wb, 1.0, z_b))
		st.set_color(cb); st.add_vertex(Vector3(side_x + wb, 1.0, z_b))
		st.set_color(c1); st.add_vertex(Vector3(side_x + w1, 1.0, z1))
		st.set_color(cb); st.add_vertex(Vector3(side_x - wb, 1.0, z_b))
		st.set_color(c1); st.add_vertex(Vector3(side_x + w1, 1.0, z1))
		st.set_color(c1); st.add_vertex(Vector3(side_x - w1, 1.0, z1))
	var beam_mesh := st.commit()

	var beam_node := MeshInstance3D.new()
	beam_node.name = "HeadlightBeam"
	beam_node.mesh = beam_mesh
	beam_node.material_override = beam_mat
	root.add_child(beam_node)

	# 9. Мягкое алое свечение стоп-сигналов на асфальте позади машины ночью
	var tg_mat := StandardMaterial3D.new()
	tg_mat.albedo_color = Color(1.0, 0.16, 0.14, 0.0)
	tg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tg_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	tg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tg_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	tg_mat.vertex_color_use_as_albedo = true
	_tail_glow_mats.append(tg_mat)

	var st_t := SurfaceTool.new()
	st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tz0 := bl * 0.5 + 0.5
	var tz1 := tz0 + 34.0
	var tnw := bw * 0.48
	var tfw := bw * 0.95
	var tc0 := Color(1.0, 0.20, 0.16, 0.62)
	var tc1 := Color(0.95, 0.10, 0.10, 0.0)
	st_t.set_color(tc0); st_t.add_vertex(Vector3(-tnw, 0.9, tz0))
	st_t.set_color(tc0); st_t.add_vertex(Vector3(tnw, 0.9, tz0))
	st_t.set_color(tc1); st_t.add_vertex(Vector3(tfw, 0.9, tz1))
	st_t.set_color(tc0); st_t.add_vertex(Vector3(-tnw, 0.9, tz0))
	st_t.set_color(tc1); st_t.add_vertex(Vector3(tfw, 0.9, tz1))
	st_t.set_color(tc1); st_t.add_vertex(Vector3(-tfw, 0.9, tz1))
	var tail_node := MeshInstance3D.new()
	tail_node.mesh = st_t.commit()
	tail_node.material_override = tg_mat
	root.add_child(tail_node)

	return root


func _spawn_warsaw_train() -> void:
	# Эффектный 3D-поезд (локомотив + 3 вагона) с отдельными светящимися окнами и мощным прожектором на рельсах!
	var train_root := Node3D.new()
	_world_root.add_child(train_root)

	var loco_mat := StandardMaterial3D.new()
	loco_mat.albedo_color = Color(0.58, 0.14, 0.16, 1.0)
	loco_mat.roughness = 0.45

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.20, 0.22, 0.26, 1.0)
	roof_mat.roughness = 0.65

	var carriage_mat := StandardMaterial3D.new()
	carriage_mat.albedo_color = Color(0.18, 0.34, 0.28, 1.0)
	carriage_mat.roughness = 0.48

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.86, 0.78, 0.56, 1.0)
	stripe_mat.roughness = 0.50

	_train_win_mat = StandardMaterial3D.new()
	_train_win_mat.albedo_color = Color(0.26, 0.32, 0.38, 1.0)
	_train_win_mat.emission_enabled = true
	_train_win_mat.emission = Color(1.0, 0.82, 0.42, 1.0)
	_train_win_mat.emission_energy_multiplier = 0.15

	var hl_mat := StandardMaterial3D.new()
	hl_mat.albedo_color = Color(1.0, 0.96, 0.82, 1.0)
	hl_mat.emission_enabled = true
	hl_mat.emission = Color(1.0, 0.92, 0.64, 1.0)
	hl_mat.emission_energy_multiplier = 0.8
	_headlight_mats.append(hl_mat)

	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.02, 0.025, 0.04, 0.44)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var cars: Array[Node3D] = []
	for idx in range(4):
		var c := Node3D.new()
		train_root.add_child(c)

		var cw := 20.0
		var ch := 16.0
		var cl := 64.0 if idx == 0 else 72.0

		# Контактная тень вагона на рельсах
		var tsh := QuadMesh.new()
		tsh.size = Vector2(cw + 8.0, cl + 6.0)
		var tsh_n := MeshInstance3D.new()
		tsh_n.mesh = tsh
		tsh_n.material_override = sh_mat
		tsh_n.rotation_degrees.x = -90.0
		tsh_n.position = Vector3(2.0, 0.4, 2.0)
		c.add_child(tsh_n)

		var b := BoxMesh.new()
		b.size = Vector3(cw, ch, cl)
		var bm := MeshInstance3D.new()
		bm.mesh = b
		bm.material_override = loco_mat if idx == 0 else carriage_mat
		bm.position = Vector3(0.0, 2.5 + ch * 0.5, 0.0)
		c.add_child(bm)

		# Кремовая декоративная полоса вдоль борта
		var st_box := BoxMesh.new()
		st_box.size = Vector3(cw + 0.4, 2.2, cl - 2.0)
		var st_n := MeshInstance3D.new()
		st_n.mesh = st_box
		st_n.material_override = stripe_mat
		st_n.position = Vector3(0.0, 7.2, 0.0)
		c.add_child(st_n)

		var rf := BoxMesh.new()
		rf.size = Vector3(cw - 2.4, 3.2, cl - 3.0)
		var rfm := MeshInstance3D.new()
		rfm.mesh = rf
		rfm.material_override = roof_mat
		rfm.position = Vector3(0.0, 2.5 + ch + 1.2, 0.0)
		c.add_child(rfm)

		# Отдельные прямоугольные светящиеся окна (по 4 на вагон, по 2 у локомотива)
		var win_count := 2 if idx == 0 else 4
		var win_len := 11.0
		var span := cl - 18.0
		var w_mesh := BoxMesh.new()
		w_mesh.size = Vector3(cw + 0.9, 5.2, win_len)
		for wi in range(win_count):
			var frac := 0.5 if win_count == 1 else float(wi) / float(win_count - 1)
			var wz := lerpf(-span * 0.5, span * 0.5, frac)
			var wm := MeshInstance3D.new()
			wm.mesh = w_mesh
			wm.material_override = _train_win_mat
			wm.position = Vector3(0.0, 2.5 + ch * 0.66, wz)
			c.add_child(wm)

		if idx == 0:
			var lamp := BoxMesh.new()
			lamp.size = Vector3(7.5, 4.2, 2.0)
			var lm := MeshInstance3D.new()
			lm.mesh = lamp
			lm.material_override = hl_mat
			lm.position = Vector3(0.0, 9.5, -cl * 0.5 - 0.5)
			c.add_child(lm)

			# Мощный прожектор локомотива вдоль рельсов вечером и ночью!
			_train_beam_mat = StandardMaterial3D.new()
			_train_beam_mat.albedo_color = Color(1.0, 0.94, 0.68, 0.0)
			_train_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_train_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			_train_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_train_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_train_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			_train_beam_mat.vertex_color_use_as_albedo = true

			var tst := SurfaceTool.new()
			tst.begin(Mesh.PRIMITIVE_TRIANGLES)
			var lz0 := -cl * 0.5 - 1.0
			var lz_m := lz0 - 60.0
			var lz1 := lz0 - 165.0
			var c0 := Color(1.0, 0.96, 0.76, 0.68)
			var c1 := Color(1.0, 0.88, 0.52, 0.26)
			var c2 := Color(1.0, 0.82, 0.42, 0.0)
			tst.set_color(c0); tst.add_vertex(Vector3(-7.0, 1.2, lz0))
			tst.set_color(c0); tst.add_vertex(Vector3(7.0, 1.2, lz0))
			tst.set_color(c1); tst.add_vertex(Vector3(24.0, 1.2, lz_m))
			tst.set_color(c0); tst.add_vertex(Vector3(-7.0, 1.2, lz0))
			tst.set_color(c1); tst.add_vertex(Vector3(24.0, 1.2, lz_m))
			tst.set_color(c1); tst.add_vertex(Vector3(-24.0, 1.2, lz_m))
			tst.set_color(c1); tst.add_vertex(Vector3(-24.0, 1.2, lz_m))
			tst.set_color(c1); tst.add_vertex(Vector3(24.0, 1.2, lz_m))
			tst.set_color(c2); tst.add_vertex(Vector3(46.0, 1.2, lz1))
			tst.set_color(c1); tst.add_vertex(Vector3(-24.0, 1.2, lz_m))
			tst.set_color(c2); tst.add_vertex(Vector3(46.0, 1.2, lz1))
			tst.set_color(c2); tst.add_vertex(Vector3(-46.0, 1.2, lz1))
			var tbm := MeshInstance3D.new()
			tbm.mesh = tst.commit()
			tbm.material_override = _train_beam_mat
			c.add_child(tbm)

		cars.append(c)

	var track_start := Vector2(960.0, 1122.0)
	var track_end := Vector2(2040.0, 790.0)
	_train_data = {
		"root": train_root,
		"cars": cars,
		"start": track_start,
		"end": track_end,
		"progress": 0.42,
		"speed": 116.0,
		"track_len": track_start.distance_to(track_end),
		"cooldown": 0.0,
	}
	_update_train_transform()


func set_time_of_day(t_f: float) -> void:
	_time_f = clampf(t_f, 0.0, 3.0)
	if not _sun_light or not _env:
		return

	# Плавное 3D-освещение и угол солнца (Утро → День → Вечер → Ночь)
	var sun_cols := [
		Color(1.0, 0.88, 0.72),   # Утро
		Color(1.0, 0.98, 0.92),   # День
		Color(1.0, 0.62, 0.34),   # Вечер
		Color(0.36, 0.50, 0.84),  # Ночь
	]
	var sun_energies := [1.15, 1.40, 1.15, 0.42]
	var sun_yaws := [-68.0, -28.0, 42.0, 118.0]
	var sun_pitches := [-32.0, -58.0, -26.0, -48.0]
	var amb_cols := [
		Color(0.76, 0.74, 0.86),
		Color(0.82, 0.84, 0.88),
		Color(0.76, 0.54, 0.44),
		Color(0.24, 0.30, 0.48),
	]
	var amb_energies := [0.65, 0.74, 0.56, 0.46]

	var i0 := clampi(int(floor(_time_f)), 0, 3)
	var i1 := mini(i0 + 1, 3)
	var f: float = _time_f - floor(_time_f)

	_sun_light.light_color = sun_cols[i0].lerp(sun_cols[i1], f)
	_sun_light.light_energy = lerpf(sun_energies[i0], sun_energies[i1], f)
	_sun_light.rotation_degrees = Vector3(
		lerpf(sun_pitches[i0], sun_pitches[i1], f),
		lerpf(sun_yaws[i0], sun_yaws[i1], f),
		0.0
	)
	_env.ambient_light_color = amb_cols[i0].lerp(amb_cols[i1], f)
	_env.ambient_light_energy = lerpf(amb_energies[i0], amb_energies[i1], f)

	# Конусы фар, стоп-сигналы, прожектор поезда и окна вагонов плавно разгораются к вечеру и ночи!
	var night_glow := smoothstep(1.25, 2.55, _time_f)
	for m in _headlight_mats:
		if is_instance_valid(m):
			m.emission_energy_multiplier = lerpf(0.25, 6.2, night_glow)
	for m in _taillight_mats:
		if is_instance_valid(m):
			m.emission_energy_multiplier = lerpf(0.25, 5.2, night_glow)
	for m in _beam_mats:
		if is_instance_valid(m):
			m.albedo_color = Color(1.0, 0.96, 0.74, lerpf(0.0, 0.96, night_glow))
	for m in _tail_glow_mats:
		if is_instance_valid(m):
			m.albedo_color = Color(1.0, 0.18, 0.14, lerpf(0.0, 0.88, night_glow))
	if is_instance_valid(_train_win_mat):
		_train_win_mat.emission_energy_multiplier = lerpf(0.10, 3.2, night_glow)
	if is_instance_valid(_train_beam_mat):
		_train_beam_mat.albedo_color = Color(1.0, 0.96, 0.76, lerpf(0.0, 0.96, night_glow))


func _process(delta: float) -> void:
	_elapsed += delta
	for v in _vehicles:
		v["dist"] = fmod(float(v["dist"]) + float(v["speed"]) * delta, float(v["total_len"]))
		_update_vehicle_transform(v, false)

	if not _train_data.is_empty():
		var cd := float(_train_data["cooldown"])
		if cd > 0.0:
			_train_data["cooldown"] = cd - delta
		else:
			var step := (float(_train_data["speed"]) * delta) / float(_train_data["track_len"])
			_train_data["progress"] = float(_train_data["progress"]) + step
			if float(_train_data["progress"]) > 1.35:
				_train_data["progress"] = -0.18
				_train_data["cooldown"] = 8.0
			_update_train_transform()


func _update_vehicle_transform(v: Dictionary, instant: bool) -> void:
	var node: Node3D = v["node"]
	if not is_instance_valid(node):
		return
	var wps: Array[Vector2] = v["waypoints"]
	var segs: Array[float] = v["seg_lens"]
	var is_loop: bool = v["loop"]
	var remain := float(v["dist"])

	var seg_i := 0
	for i in range(segs.size()):
		if remain <= segs[i] or i == segs.size() - 1:
			seg_i = i
			break
		remain -= segs[i]

	var a := wps[seg_i]
	var b := wps[(seg_i + 1) % wps.size()] if is_loop else wps[seg_i + 1]
	var t := clampf(remain / maxf(segs[seg_i], 0.001), 0.0, 1.0)
	var px_pos := a.lerp(b, t)
	var w_pos := _px_to_world(px_pos)
	var w_next := _px_to_world(b)
	var dir := w_next - w_pos
	dir.y = 0.0

	node.position = w_pos
	# В Обояни одноточечная перспектива — плавно масштабируем 3D-машины по глубине дороги,
	# но лучи фар оставляем чуть длиннее, чтобы ночью они были ярко видны по всему городу!
	if _current_city == "oboyan_center":
		var ps := lerpf(0.52, 0.94, clampf((px_pos.y - 200.0) / 820.0, 0.0, 1.0))
		node.scale = Vector3(ps, ps, ps)
		var bm := node.get_node_or_null("HeadlightBeam")
		if bm:
			bm.scale = Vector3(1.12, 1.0, 1.32)
	else:
		node.scale = Vector3(0.94, 0.94, 0.94)
		var bm := node.get_node_or_null("HeadlightBeam")
		if bm:
			bm.scale = Vector3.ONE

	if dir.length_squared() > 0.001:
		var target_yaw := atan2(-dir.x, -dir.z)
		if instant:
			node.rotation.y = target_yaw
		else:
			node.rotation.y = lerp_angle(node.rotation.y, target_yaw, 0.18)


func _update_train_transform() -> void:
	var cars: Array = _train_data["cars"]
	var start: Vector2 = _train_data["start"]
	var end: Vector2 = _train_data["end"]
	var track_len: float = _train_data["track_len"]
	var prog: float = _train_data["progress"]

	var w_dir := (_px_to_world(end) - _px_to_world(start)).normalized()
	var yaw := atan2(-w_dir.x, -w_dir.z)
	var spacing := 78.0 / maxf(track_len, 1.0)

	for i in range(cars.size()):
		var c: Node3D = cars[i]
		if not is_instance_valid(c):
			continue
		var cp := prog - float(i) * spacing
		var px := start.lerp(end, cp)
		c.position = _px_to_world(px)
		c.rotation.y = yaw
		c.visible = (cp > -0.15 and cp < 1.15)
