extends Node2D
# Declarar todos los tiposTODOS
@onready var anim_player := $AnimationPlayer

var tracks := {}

#audio
var audio_players := {}
var audio_tracks := {}

# #new: node sequencer (arreglar runtime nodes)
var spawned: Array[Node] = []
var idx := 0

# current doc cache
var _full_animation: Array = []
var _current_doc: Dictionary = {}
var _current_animations: Array = []
var _run_idx: String

#fixed paths
const ASSETS_DIR := "res://../runner/runner/output/assets/"
const PROMPT_DIR := "res://scripts/llm_builder.gd"
const Actor = preload("res://scripts/character.gd")


# Acá está  lo que antes estaba hc en el tscn solo para person.gd. 
# Ahora se arma cuando corre el script, y convive con el sistema dinámico
# claramente van a volar, pero por ahora dejarlas..
const DEFAULT_WALK_ATLAS_KEY := "person_walk"
const DEFAULT_WALK_FRAME_SIZE := Vector2i(304, 389)
const DEFAULT_WALK_REGIONS := [76, 380, 684, 988, 1292]
const DEFAULT_WALK_OFFSET := Vector2(32, 115)
const DEFAULT_WALK_SPEED := 5.0
const DEFAULT_RUNTIME_SPEED := 300.0

# Nuevas constantes para atlas genérico *_atlas.png
# Atlas genérico 1024x1024, grilla 4x2, celdas 256x512
const ATLAS_FRAME_WIDTH := 256
const ATLAS_FRAME_HEIGHT := 512
const ATLAS_COLS := 4
const ATLAS_ROWS := 2

# Offset visual del sprite dentro del actor
# Ajustable más adelante si hiciera falta
const ATLAS_SPRITE_OFFSET := Vector2(32, 115)

# FPS común para todas las animaciones del atlas
const ATLAS_ANIM_FPS := 12.0

# Mapeo fijo de la grilla updatear el schema:
# fila 0: 0 1 2 3
# fila 1: 4 5 6 7
const ATLAS_ANIM_DEFS := {
	"walk": {
		"indices": [0, 1, 2, 3],
		"loop": true
	},
	"idle": {
		"indices": [4],
		"loop": true
	},
	"sad": {
		"indices": [5],
		"loop": true
	},
	"surprised": {
		"indices": [6],
		"loop": true
	},
	"happy": {
		"indices": [7],
		"loop": true
	}
}
func _ready() -> void:
	_choose_player_mode()

#Director // player: falta normalizar la string capaz regexearla  ´\_(u.u)_/`
func _choose_player_mode() -> void:
	anim_player.animation_finished.connect(_on_anim_finished)
	_play_json(OS.get_cmdline_args()[1])


func _play_json(json_path: String) -> void:
	print("Processing JSON:", json_path)
	var asset_dir = json_path.get_base_dir()
	asset_dir = asset_dir.replace("\\", "/")
	var parts = asset_dir.split("/")


	for p in parts:
		if p.begins_with("run_"):
			_run_idx = p
			break
			
	var json = _load_doc(json_path) as Array
	if json == null:
		return
		
	idx = 0
	_full_animation = json
	create_animation(json[idx])

func _on_anim_finished(_name: StringName) -> void:
	_clear_previous()
	idx += 1
	if idx >= len(_full_animation):
		get_tree().quit()
		return
	create_animation(_full_animation[idx])

func _clear_previous() -> void:
	if anim_player != null:
		anim_player.stop()

	if anim_player != null and anim_player.has_animation_library("default"):
		anim_player.remove_animation_library("default")

	for n in spawned:
		if is_instance_valid(n) and n.get_parent() == self:
			n.free()
	spawned.clear()

	for ap in audio_players.values():
		if is_instance_valid(ap) and ap.get_parent() == self:
			ap.stop()
			ap.free()
	audio_players.clear()
	audio_tracks.clear()

	tracks.clear()
	_current_doc.clear()
	_current_animations.clear()
	
func _load_doc(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		push_error("Could not open JSON: %s" % path)
		return {}
	var txt := f.get_as_text()
	f.close()

	var json := JSON.new()
	var err := json.parse(txt)
	if err != OK:
		push_error("JSON parse error line %s: %s" % [json.get_error_line(), json.get_error_message()])
		return {}

	#return null 
	return json.data

#animation constructor
func create_animation(doc: Dictionary) -> void:
	if doc == null or doc.is_empty():
		return

	_current_doc = doc
	_current_animations = doc.get("animations", []) as Array

	var max_time := 0.0
	var metadata: Dictionary = doc.get("metadata", {})
	if metadata.has("duration"):
		max_time = float(metadata["duration"])

	var entities: Array = doc.get("entities", [])
	#to is_background
	var backgrounds: Array = []
	var foregrounds: Array = []

	for e in entities:
		if e is Dictionary and (e as Dictionary).has("id"):
			var ed := e as Dictionary
			if str(ed.get("type", "")) == "background":
				backgrounds.append(ed)
			else:
				foregrounds.append(ed)

	for i in range(backgrounds.size() - 1, -1, -1):
		_instantiate_entity_node(backgrounds[i])

	for e in foregrounds:
		_instantiate_entity_node(e)
	#core key animator
	var anim := Animation.new()
	tracks.clear()

	var timeline: Array = doc.get("timeline", [])
	for elem in timeline:
		if not (elem is Dictionary):
			continue
		var ed: Dictionary = elem
		if not ed.has("time"):
			continue
		var t := float(ed["time"])
		if t > max_time:
			max_time = t

		var actions: Array = ed.get("actions", [])
		for a in actions:
			if not (a is Dictionary):
				continue
			var action: Dictionary = a
			var ent0 := str(action.get("entity", ""))
			if ent0 != "":
				ensure_entity_tracks(ent0, anim)

			var kind := str(action.get("kind", ""))
			if kind == "set_state":
				_set_state(action, t, anim)
			elif kind == "audio":
				_audio(action, t, anim)
	# 2D animation player
	anim.length = max_time if max_time > 0.0 else 0.1
	var library := AnimationLibrary.new()
	library.add_animation("scene", anim)
	anim_player.add_animation_library("default", library)
	anim_player.play("default/scene")


func _set_state(action: Dictionary, t: float, anim: Animation) -> void:
	var state: Dictionary = action.state if action.has("state") else {}
	var ent := str(action.entity)
	var background_meta_key := "is_fixed_background"
	var node := get_node_or_null(ent)
	var is_background := _is_fixed_background_node(node, background_meta_key)

	_named_animation(action, ent, t, anim)

	_visibility(state, ent, t, anim)
	_opacity(state, ent, t, anim)
	_flip_h(state, ent, t, anim)

	if is_background:
		return

	var pxpy := _resolve_position_norm(state)
	var px: float = pxpy.x
	var py: float = pxpy.y

	var sxy := _resolve_scale(state, ent)
	var sx: float = sxy.x
	var sy: float = sxy.y

	var rotation_deg: float = _resolve_rotation(state, ent)

	var movement := str(action.movement) if action.has("movement") else ""
	if movement == "walk":
		_walk(action, state, ent, t, anim, sx, sy, rotation_deg)
	else:
		_default_transform(action, state, ent, t, anim, px, py, sx, sy, rotation_deg)


func _named_animation(action: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if not action.has("animation"):
		return
	if not tracks.has(ent) or not tracks[ent].has("method"):
		return

	var anim_name := str(action.get("animation", ""))
	if anim_name == "":
		return

	var should_play := bool(action.get("play", true))
	var key := {"method": "set_animation", "args": [anim_name, should_play]}
	anim.track_insert_key(tracks[ent]["method"], t, key)

#Spatial Transformations
func _resolve_position_norm(state: Dictionary) -> Vector2:
	var px := 0.0
	var py := 0.0
	if state.has("position"):
		px = float(state.position.x)
		py = float(state.position.y)
	return Vector2(px, py)


func _resolve_scale(state: Dictionary, _ent: String) -> Vector2:
	var sx: float = float(state.get("scale", 1.0))
	var sy: float = sx
	if state.has("scale_x"):
		sx = float(state.scale_x)
	if state.has("scale_y"):
		sy = float(state.scale_y)
	if state.has("scale") and state.get("scale") is Dictionary:
		var sd: Dictionary = state.get("scale") as Dictionary
		if sd.has("x"):
			sx = float(sd["x"])
		if sd.has("y"):
			sy = float(sd["y"])
	return Vector2(sx, sy)
func _resolve_rotation(state: Dictionary, _ent: String) -> float:
	var rotation_deg: float = 0.0
	if state.has("rotation"):
		rotation_deg = float(state.get("rotation", 0.0))
	return rotation_deg


func _visibility(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("visible") and tracks.has(ent) and tracks[ent].has("visible"):
		anim.track_insert_key(tracks[ent]["visible"], t, bool(state.visible))


func _opacity(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("opacity") and tracks.has(ent) and tracks[ent].has("opacity"):
		var op: float = clampf(float(state.opacity), 0.0, 1.0)
		var op_idx := anim.track_insert_key(tracks[ent]["opacity"], t, op)
		var op_ease := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["opacity"], op_idx, op_ease)


func _flip_h(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("flip_h") and tracks.has(ent) and tracks[ent].has("flip_h"):
		anim.track_insert_key(tracks[ent]["flip_h"], t, bool(state.flip_h))


func _walk(action: Dictionary, state: Dictionary, ent: String, t: float, anim: Animation, sx: float, sy: float, rotation_deg: float) -> void:
	if not state.has("position"):
		push_warning("Walk action without position for entity: %s" % ent)
		return

	var pos_dict: Dictionary = state.get("position") as Dictionary
	if not pos_dict.has("x") or not pos_dict.has("y"):
		push_warning("Walk position missing x or y for entity: %s" % ent)
		return

	var px_walk: float = float(pos_dict["x"])
	var py_walk: float = float(pos_dict["y"])

	var dur: float = float(action.get("duration", -1.0))
	var _ease: String = str(action.get("easing", str(state.get("easing", "linear"))))

	if tracks.has(ent) and tracks[ent].has("method"):
		var maybe_anim := str(action.get("animation", "walk"))

		# Ejecuta el cambio de animación un instante antes
		var t_anim : float = max(t - 0.001, 0.0)
		var key_anim := {"method": "set_animation", "args": [maybe_anim, true]}
		anim.track_insert_key(tracks[ent]["method"], t_anim, key_anim)

		var key := {"method": "walk_to", "args": [Vector2(px_walk, py_walk), dur, _ease]}
		anim.track_insert_key(tracks[ent]["method"], t, key)

	if tracks.has(ent) and tracks[ent].has("scale"):
		var scale_v_walk := Vector2(sx, sy)
		var scw_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v_walk)
		var _ease_mapw := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["scale"], scw_idx, _ease_mapw)

	if tracks.has(ent) and tracks[ent].has("rotation"):
		var rotw_idx := anim.track_insert_key(tracks[ent]["rotation"], t, rotation_deg)
		var _ease_maprw := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["rotation"], rotw_idx, _ease_maprw)


func _default_transform(action: Dictionary, state: Dictionary, ent: String, t: float, anim: Animation, px: float, py: float, sx: float, sy: float, rotation_deg: float) -> void:
	if tracks.has(ent) and tracks[ent].has("pos"):
		var viewport := get_viewport_rect().size
		var pos_px := Vector2(px * viewport.x, py * viewport.y)
		var pos_idx := anim.track_insert_key(tracks[ent]["pos"], t, pos_px)
		var ease_map := easing_to_curve(str(state.get("easing", action.get("easing", "linear"))))
		anim.track_set_key_transition(tracks[ent]["pos"], pos_idx, ease_map)

	if tracks.has(ent) and tracks[ent].has("scale"):
		var scale_v := Vector2(sx, sy)
		var sc_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v)
		var ease_map2 := easing_to_curve(str(state.get("easing", action.get("easing", "linear"))))
		anim.track_set_key_transition(tracks[ent]["scale"], sc_idx, ease_map2)

	if tracks.has(ent) and tracks[ent].has("rotation"):
		var rot_idx := anim.track_insert_key(tracks[ent]["rotation"], t, rotation_deg)
		var ease_map3 := easing_to_curve(str(state.get("easing", action.get("easing", "linear"))))
		anim.track_set_key_transition(tracks[ent]["rotation"], rot_idx, ease_map3)

	if action.has("animation") and tracks.has(ent) and tracks[ent].has("method"):
		var anim_name := str(action.get("animation", ""))
		if anim_name != "":
			var should_play := bool(action.get("play", true))
			var key := {"method": "set_animation", "args": [anim_name, should_play]}
			anim.track_insert_key(tracks[ent]["method"], t, key)


func easing_to_curve(easing: String) -> float:
	match easing:
		"linear":
			return 1.0
		"easeIn":
			return 3.0
		"easeOut":
			return 0.3
		"easeInOut":
			return -3.0
		"easeOutIn":
			return -0.3
		"easeInQuad":
			return 3.0
		"easeOutQuad":
			return 0.3
		"easeInOutQuad":
			return -4.0
		_:
			return 1.0


func _is_background(entity: Dictionary) -> bool:
	if entity.is_empty():
		return false
	if not entity.has("type"):
		return false
	var t := str(entity.get("type", ""))
	return t == "background"


func _canvasitem_opacity(ci: CanvasItem, a_in: float) -> void:#más bien flojardo
	var a: float = clampf(a_in, 0.0, 1.0)
	var m := ci.modulate
	m.a = a
	ci.modulate = m


#Scene Tree constructor("mom")
func _instantiate_entity_node(entity: Dictionary) -> void:
	var eid: String = str(entity.get("id", ""))
	if eid == "":
		return

	var init: Dictionary = entity.get("initial", {}) as Dictionary
	var is_background := str(entity.get("type", "")) == "background"
	var background_meta_key := "is_fixed_background"
	var background_z_index := -100

	# No reutilizar nodos entre clips.
	# Si quedó alguno con el mismo nombre, lo eliminamos antes de crear el nuevo.
	var existing := get_node_or_null(eid)
	if existing != null:
		if is_instance_valid(existing):
			existing.free()

	var runtime_entity := _build_runtime_entity(entity)
	if runtime_entity != null:
		runtime_entity.name = eid
		runtime_entity.set_meta(background_meta_key, is_background)
		add_child(runtime_entity)
		_initial_to_node(runtime_entity, init, is_background)
		if runtime_entity is CanvasItem:
			(runtime_entity as CanvasItem).z_index = background_z_index if is_background else 0
		if is_background:
			_apply_fixed_background_layout(runtime_entity)
		spawned.append(runtime_entity)
		return

	var sprite := Sprite2D.new()
	sprite.name = eid
	sprite.set_meta(background_meta_key, is_background)
	_asset(sprite, entity)
	_init_sprite(sprite, init, is_background, background_z_index)

#animation by sprites support
func _init_sprite(sprite: Sprite2D, init: Dictionary, is_background: bool, background_z_index: int) -> void:
	add_child(sprite)
	_initial_to_node(sprite, init, is_background)
	sprite.z_index = background_z_index if is_background else 0
	if is_background:
		_apply_fixed_background_layout(sprite)
	spawned.append(sprite)
#<-- this _@Ï 
func _build_runtime_entity(entity: Dictionary) -> Node:
	var script_dict: Dictionary = entity.get("script", {}) as Dictionary
	var script_id := str(script_dict.get("id", ""))
	var asset_name := str(entity.get("asset", "")).strip_edges()
	var asset_lower := asset_name.to_lower()

	# Compatibilidad transitoria con walk_loop
	if script_id == "walk_loop":
		return _build_walk_actor(entity)

	# Acepta cualquier *_atlas o *_atlas.png
	if asset_lower != "" and (
		asset_lower.ends_with("_atlas") or
		asset_lower.ends_with("_atlas.png")
	):
		return _build_walk_actor(entity)

	# Backend existente para animaciones por archivos separados
	if _entity_uses_animations(entity):
		return _build_animation_actor(entity)

	return null


func _entity_uses_animations(entity: Dictionary) -> bool:#Esta función es crucial hay que hacer bien el schema _@Ï
	if _current_animations.is_empty():
		return false

	var entity_type := str(entity.get("type", ""))# this _@Ï
	if entity_type == "background":
		return false

	return true


func _build_walk_actor(entity: Dictionary) -> Node:
	var actor := Actor.new()
	actor.speed = DEFAULT_RUNTIME_SPEED

	var asset_key := str(entity.get("asset", "")).strip_edges()
	var frames: SpriteFrames = null

	if asset_key != "":
		var atlas_path := get_atlas_path(asset_key)
		frames = _build_walk_frames(atlas_path)

	# Fallback temporal para person_walk
	if frames == null:
		var fallback_path := get_asset_path(DEFAULT_WALK_ATLAS_KEY)
		frames = _build_walk_frames(fallback_path)

	if frames == null:
		push_warning("Could not build visual frames for entity: %s" % str(entity.get("id", "")))
		return actor

	var initial_anim := "idle"
	if frames.has_animation("idle"):
		initial_anim = "idle"
	elif frames.has_animation("walk"):
		initial_anim = "walk"

	actor.configure_from_frames(frames, initial_anim, ATLAS_SPRITE_OFFSET)
	return actor

#here _@Ï
func _build_walk_frames(tex_path: String) -> SpriteFrames:
	if tex_path == "":
		return null
	if not ResourceLoader.exists(tex_path):
		return null

	var atlas_tex := load(tex_path)
	if atlas_tex == null:
		return null

	var frames := SpriteFrames.new()

	for anim_name in ATLAS_ANIM_DEFS.keys():
		var def: Dictionary = ATLAS_ANIM_DEFS[anim_name]
		var indices: Array = def.get("indices", [])
		var loop: bool = bool(def.get("loop", true))

		if indices.is_empty():
			continue

		frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, loop)
		frames.set_animation_speed(anim_name, ATLAS_ANIM_FPS)

		for idx_frame in indices:
			var i := int(idx_frame)
			var col : int = i / ATLAS_COLS
			var row : int = i / ATLAS_COLS #no decimal

			if row >= ATLAS_ROWS:
				push_warning("Atlas frame index out of bounds: %s" % i)
				continue

			var frame_tex := AtlasTexture.new()
			frame_tex.atlas = atlas_tex
			frame_tex.region = Rect2(
				col * ATLAS_FRAME_WIDTH,
				row * ATLAS_FRAME_HEIGHT,
				ATLAS_FRAME_WIDTH,
				ATLAS_FRAME_HEIGHT
			)
			frames.add_frame(anim_name, frame_tex, 1.0)

	return frames


func get_atlas_path(asset: String) -> String:
	var clean_asset := asset.strip_edges()
	if clean_asset == "":
		return ""

	# controlar en rules
	if clean_asset.ends_with(".png"):
		var direct_png := "res://assets/atlas/%s" % clean_asset
		if ResourceLoader.exists(direct_png):
			return direct_png

	# no debería ser siempre asi
	var atlas_png := "res://assets/atlas/%s.png" % clean_asset
	if ResourceLoader.exists(atlas_png):
		return atlas_png

	# Ruta directa
	var direct_res := "res://%s" % clean_asset
	if ResourceLoader.exists(direct_res):
		return direct_res
	if ResourceLoader.exists(clean_asset):
		return clean_asset

	# sistema "viejo"
	return get_asset_path(clean_asset)


func _build_animation_actor(entity: Dictionary) -> Node:
	var actor := Actor.new()
	actor.speed = DEFAULT_RUNTIME_SPEED

	var frames := _build_frames_from_doc(entity)
	if frames == null:
		return actor

	var initial_anim := _resolve_initial_animation_name(entity, frames)
	actor.configure_from_frames(frames, initial_anim, Vector2.ZERO)
	return actor


func _build_frames_from_doc(_entity: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var has_any := false

	for anim_def_v in _current_animations:
		if not (anim_def_v is Dictionary):
			continue
		var anim_def: Dictionary = anim_def_v
		var anim_name := str(anim_def.get("type", ""))
		if anim_name == "":
			continue

		var frame_names: Array = anim_def.get("frames", [])
		if frame_names.is_empty():
			continue

		var interval := float(anim_def.get("interval", 1.0))
		var fps : float = 1.0 / max(interval, 0.001)

		if not frames.has_animation(anim_name):
			frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, anim_name != "idle")
		frames.set_animation_speed(anim_name, fps)

		for frame_name_v in frame_names:
			var frame_name := str(frame_name_v)
			var tex_path := get_asset_path(frame_name)
			print(tex_path)
			if tex_path == "" or not ResourceLoader.exists(tex_path):
				push_warning("Animation frame not found: %s" % frame_name)
				continue
			
			var tex := load(tex_path)
			if tex != null:
				frames.add_frame(anim_name, tex, 1.0)
				has_any = true

	if not has_any:
		return null
	return frames

#Movement initialization (no rotation)
func _resolve_initial_animation_name(entity: Dictionary, frames: SpriteFrames) -> String:
	var asset_name := str(entity.get("asset", ""))
	if asset_name != "":
		for anim_name_v in frames.get_animation_names():
			var anim_name := str(anim_name_v)
			if asset_name.find(anim_name) != -1:
				return anim_name

	if frames.has_animation("idle"):#->to test
		return "idle"

	var names := frames.get_animation_names()
	return str(names[0]) if names.size() > 0 else "walk"
func _initial_to_node(node: Node, init: Dictionary, is_background: bool = false) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = bool(init.get("visible", true))

	if not is_background and init.has("position"):
		_initial_position(node, init.get("position"))

	if not is_background and init.has("scale"):
		_initial_scale(node, init.get("scale"))

	if not is_background and init.has("rotation"):
		_initial_rotation(node, init.get("rotation"))

	if init.has("opacity") and node is CanvasItem:
		_canvasitem_opacity(node as CanvasItem, float(init.get("opacity", 1.0)))

	if init.has("flip_h"):
		_flip_h_to_node(node, bool(init.get("flip_h", false)))

	if is_background:
		_apply_fixed_background_layout(node)


func _initial_position(node: Node, pos_v: Variant) -> void:
	var px := 0.0
	var py := 0.0
	if pos_v is Dictionary:
		var pd: Dictionary = pos_v
		if pd.has("x"):
			px = float(pd["x"])
		if pd.has("y"):
			py = float(pd["y"])
	else:
		px = float(pos_v.x)
		py = float(pos_v.y)

	var normalized := Vector2(px, py)

	if node.has_method("set_initial_position"):
		if node.is_inside_tree():
			node.set_initial_position(normalized)
		else:
			node.call_deferred("set_initial_position", normalized)
	elif node is Node2D:
		var viewport_size := get_viewport_rect().size
		(node as Node2D).position = Vector2(px * viewport_size.x, py * viewport_size.y)


func _initial_scale(node: Node, scale_v: Variant) -> void:
	var sx := 1.0
	var sy := 1.0

	if scale_v is Dictionary:
		var sd: Dictionary = scale_v
		sx = float(sd.get("x", 1.0))
		sy = float(sd.get("y", sx))
	else:
		sx = float(scale_v)
		sy = sx

	if node is Node2D:
		(node as Node2D).scale = Vector2(sx, sy)


func _initial_rotation(node: Node, rotation_v: Variant) -> void:
	var rotation_deg := 0.0
	rotation_deg = float(rotation_v)

	if node is Node2D:
		(node as Node2D).rotation_degrees = rotation_deg

#Set designer
func _asset(sprite: Sprite2D, entity: Dictionary) -> void:
	if not entity.has("asset"):
		return
	var asset: String = str(entity.get("asset", ""))
	if asset == "":
		return

	var tex_path: String = get_asset_path(asset)
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	elif ResourceLoader.exists(asset):
		sprite.texture = load(asset)
	else:
		push_warning("Texture not found for entity %s: %s" % [sprite.name, tex_path])


func get_asset_path(asset: String) -> String:
	var mapping_file := "res://LLM_rules/assets_path.txt"
	var path := ""

	if FileAccess.file_exists(mapping_file):
		var f := FileAccess.open(mapping_file, FileAccess.READ)
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line == "":
				continue
			var parts := line.split(":", false, 1)
			if parts.size() < 2:
				continue
			var key := parts[0].strip_edges()
			var path_val := parts[1].strip_edges()
			if key == asset:
				path = "res://%s" % path_val
				break
		f.close()

	if path == "":
		var project_path = ProjectSettings.globalize_path("res://")
		path = project_path + "runs/" + _run_idx + "/assets/" + asset + ".jpg"

	return path


func _maybe_send_to_back(node: Node, entity: Dictionary) -> void:
	if node == null:
		return

	if not (node is CanvasItem):
		return

	if not entity.has("type"):
		return

	var t := str(entity.get("type", ""))

	if t == "background":
		move_child(node, 0)


func _is_fixed_background_node(node: Node, background_meta_key: String) -> bool:
	return node != null and node.has_meta(background_meta_key) and bool(node.get_meta(background_meta_key))


func _apply_fixed_background_layout(node: Node) -> void:
	if not (node is Node2D):
		return

	var n := node as Node2D
	var viewport := get_viewport_rect().size
	n.position = viewport * 0.5
	n.rotation_degrees = 0.0

	var tex: Texture2D = null

	if n is Sprite2D:
		tex = (n as Sprite2D).texture
	else:
		var animated := node.get_node_or_null("AnimatedSprite2D")
		if animated != null and animated is AnimatedSprite2D:
			var aspr := animated as AnimatedSprite2D
			if aspr.sprite_frames != null:
				var anim_name := aspr.animation
				if anim_name != "" and aspr.sprite_frames.has_animation(anim_name) and aspr.sprite_frames.get_frame_count(anim_name) > 0:
					tex = aspr.sprite_frames.get_frame_texture(anim_name, 0)
				elif aspr.sprite_frames.has_animation("idle") and aspr.sprite_frames.get_frame_count("idle") > 0:
					tex = aspr.sprite_frames.get_frame_texture("idle", 0)

	if tex == null:
		return

	var size := tex.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return

	var scale_factor :float= max(viewport.x / size.x, viewport.y / size.y)#last fix
	n.scale = Vector2.ONE * scale_factor#last fix
#Timeline constructor
func ensure_entity_tracks(entity_id: String, anim: Animation) -> void:
	if tracks.has(entity_id):
		return

	var node := get_node_or_null(entity_id)
	if node == null:
		return

	var path: NodePath = node.get_path()
	var can_visible: bool = (node is CanvasItem)
	var flip_path: String = _resolve_flip_path(node, path)

	if node.has_method("walk_to") or node.has_method("set_animation"):
		_tracks_for_method_entity(entity_id, node, anim, path, can_visible, flip_path)
	else:
		_tracks_for_value_entity(entity_id, node, anim, path, can_visible, flip_path)


func _add_value_track(anim: Animation, track_path: String) -> int:
	var tid := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tid, track_path)
	return tid


func _maybe_add_value_track(anim: Animation, enabled: bool, track_path: String) -> int:
	if not enabled:
		return -1
	return _add_value_track(anim, track_path)


func _tracks_for_method_entity(entity_id: String, node: Node, anim: Animation, path: NodePath, can_visible: bool, flip_path: String) -> void:
	var background_meta_key: String = "is_fixed_background"
	var is_background: bool = _is_fixed_background_node(node, background_meta_key)
	var method_track: int = anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(method_track, path)

	var pos_track: int = _maybe_add_value_track(anim, not is_background, "%s:position" % path)
	var scale_track: int = _maybe_add_value_track(anim, not is_background, "%s:scale" % path)
	var rotation_track: int = _maybe_add_value_track(anim, not is_background, "%s:rotation_degrees" % path)
	var vis_track: int = _maybe_add_value_track(anim, can_visible, "%s:visible" % path)
	var op_track: int = _maybe_add_value_track(anim, can_visible, "%s:modulate:a" % path)
	var flip_track: int = _maybe_add_value_track(anim, flip_path != "", flip_path)

	if not is_background and node is Node2D:
		anim.track_insert_key(pos_track, 0.0, (node as Node2D).position)
		anim.track_insert_key(scale_track, 0.0, (node as Node2D).scale)
		anim.track_insert_key(rotation_track, 0.0, (node as Node2D).rotation_degrees)

	if can_visible:
		anim.track_insert_key(vis_track, 0.0, (node as CanvasItem).visible)
		anim.track_insert_key(op_track, 0.0, (node as CanvasItem).modulate.a)

	_maybe_insert_flip_key(node, anim, flip_track)

	var d: Dictionary = {"method": method_track}
	if not is_background:
		d["pos"] = pos_track
		d["scale"] = scale_track
		d["rotation"] = rotation_track
	if can_visible:
		d["visible"] = vis_track
		d["opacity"] = op_track
	if flip_track != -1:
		d["flip_h"] = flip_track

	tracks[entity_id] = d

func _tracks_for_value_entity(entity_id: String, node: Node, anim: Animation, path: NodePath, can_visible: bool, flip_path: String) -> void:
	var background_meta_key: String = "is_fixed_background"
	var is_background: bool = _is_fixed_background_node(node, background_meta_key)

	var pos_track: int = _maybe_add_value_track(anim, not is_background, "%s:position" % path)
	var scale_track: int = _maybe_add_value_track(anim, not is_background, "%s:scale" % path)
	var rotation_track: int = _maybe_add_value_track(anim, not is_background, "%s:rotation_degrees" % path)
	var vis_track: int = _maybe_add_value_track(anim, can_visible, "%s:visible" % path)
	var op_track: int = _maybe_add_value_track(anim, can_visible, "%s:modulate:a" % path)
	var flip_track: int = _maybe_add_value_track(anim, flip_path != "", flip_path)

	if not is_background:
		var pos0: Vector2 = (node as Node2D).position if node is Node2D else Vector2.ZERO
		var sc0: Vector2 = (node as Node2D).scale if node is Node2D else Vector2.ONE
		var rot0: float = (node as Node2D).rotation_degrees if node is Node2D else 0.0
		anim.track_insert_key(pos_track, 0.0, pos0)
		anim.track_insert_key(scale_track, 0.0, sc0)
		anim.track_insert_key(rotation_track, 0.0, rot0)

	if can_visible:
		anim.track_insert_key(vis_track, 0.0, (node as CanvasItem).visible)
		anim.track_insert_key(op_track, 0.0, (node as CanvasItem).modulate.a)

	_maybe_insert_flip_key(node, anim, flip_track)

	var d: Dictionary = {}
	if not is_background:
		d["pos"] = pos_track
		d["scale"] = scale_track
		d["rotation"] = rotation_track
	if can_visible:
		d["visible"] = vis_track
		d["opacity"] = op_track
	if flip_track != -1:
		d["flip_h"] = flip_track

	tracks[entity_id] = d

#flip proposal
func _flip_h_to_node(root: Node, flip: bool) -> void:
	if root == null:
		return
	if root is Sprite2D:
		(root as Sprite2D).flip_h = flip
		return
	var aspr := root.get_node_or_null("AnimatedSprite2D")
	if aspr != null and aspr is AnimatedSprite2D:
		(aspr as AnimatedSprite2D).flip_h = flip


func _maybe_insert_flip_key(node: Node, anim: Animation, flip_track: int) -> void:
	if flip_track == -1:
		return
	if node is Sprite2D:
		anim.track_insert_key(flip_track, 0.0, (node as Sprite2D).flip_h)
		return
	var aspr := node.get_node_or_null("AnimatedSprite2D")
	if aspr != null and aspr is AnimatedSprite2D:
		anim.track_insert_key(flip_track, 0.0, (aspr as AnimatedSprite2D).flip_h)


func _resolve_flip_path(node: Node, path: NodePath) -> String:
	if node is Sprite2D:
		return "%s:flip_h" % path
	var aspr := node.get_node_or_null("AnimatedSprite2D")
	if aspr != null:
		return "%s/AnimatedSprite2D:flip_h" % path
	return ""

#sound proposal
func _audio(action: Dictionary, t: float, anim: Animation) -> void:
	if action.has("asset"):
		var at_id := _make_audio_player_for_asset(str(action.asset), anim)
		var _call := {"method":"play", "args":[]}
		anim.track_insert_key(at_id, t, _call)


func _make_audio_player_for_asset(asset_name: String, anim: Animation) -> int:
	if audio_players.has(asset_name):
		return audio_tracks[asset_name]

	var fullpath := get_asset_path(asset_name)
	var audio_player := AudioStreamPlayer.new()
	if fullpath != "" and ResourceLoader.exists(fullpath):
		audio_player.stream = load(fullpath)
	else:
		push_warning("Audio asset not found: %s" % fullpath)

	add_child(audio_player)

	var audio_track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(audio_track, NodePath(audio_player.get_path()))

	audio_players[asset_name] = audio_player
	audio_tracks[asset_name] = audio_track
	return audio_track
