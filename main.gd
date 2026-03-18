extends Node2D

#@onready var ball : Node2D = $Ball #!!
@onready var anim_player := $AnimationPlayer#!!!

# --- estado por JSON cargado(original)

var JSON_PATH: String
var tracks := {}
#audio
var audio_players := {}
var audio_tracks := {} 
#new: node sequencer (arreglar)
var spawned: Array[Node] = []  
var anim_files: Array[String] = []
var idx := 0

signal tale_decided

#prompter
var _tale_mode: int = 0
var _tale_prompt: String = ""
var _new_tale_mode: int = 0
var _story_ui: CanvasLayer = null
var _input: LineEdit = null

const ASSETS_DIR := "res://assets/"
const PERSON_DIR := "res://scripts/person.gd"
const PROMPT_DIR := "res://scripts/llm_builder.gd"



func _ready() -> void:
	_choose_player_mode()


#Director // player: falta normalizar la string se rompe fácil
func _choose_player_mode()-> void:
	anim_player.animation_finished.connect(_on_anim_finished)
	_new_tale()
	await tale_decided

	if _tale_mode == 1:
		_collect_animation_files()
		_play_current()
	elif _tale_mode == 2:
		load_prompt(_tale_prompt)
	pass

func _new_tale() -> void:
	_new_tale_mode = 0

	_story_ui = CanvasLayer.new()
	_story_ui.name = "StoryUI"
	add_child(_story_ui)

	var panel: Control = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_ui.add_child(panel)

	_input = LineEdit.new()
	_input.position = Vector2(20, 20)
	_input.size = Vector2(500, 40)
	_input.placeholder_text = "Press 1 (play latest) or 2 (new tale)"
	panel.add_child(_input)
	_input.text_submitted.connect(_on_text_submitted)
	_input.grab_focus()

func _on_text_submitted(txt: String) -> void:
	txt = txt.strip_edges()

	if _new_tale_mode == 0:
		if txt == "1":
			_tale_mode = 1
			_tale_prompt = ""
			_story_ui.queue_free()
			_story_ui = null
			_input = null
			emit_signal("tale_decided")
		elif txt == "2":
			_new_tale_mode = 1
			_input.text = ""
			_input.placeholder_text = "Enter: Generate a new tale about..."
			_input.grab_focus()
		return

	if txt.length() > 0 and txt.length() <= 256:
		_tale_mode = 2
		_tale_prompt = txt
		_story_ui.queue_free()
		_story_ui = null
		_input = null
		emit_signal("tale_decided")

func load_prompt(prompt: String) -> void:
	if prompt.strip_edges() == "" or prompt.length() > 256:
		return

	print("Entered load_prompt:", prompt)

	var _llm := LLMBuilder.new()
	add_child(_llm)

	_llm.generation_finished.connect(func():
		_collect_animation_files()
		if anim_files.size() > 0:
			idx = anim_files.size() - 1
			_play_current()
		_llm.queue_free()
	)

	print("Generating story:", prompt)
	_llm.generate(prompt)
	
#Theater: animation loader
func _collect_animation_files():
	var dir := DirAccess.open("res://runs")
	if dir == null: return
	
	var max_run := -1
	var latest_run := ""
	
	# Empiezo a leer los directorios dentro de runs/ y voy iterando
	dir.list_dir_begin()
	var f := dir.get_next()
	
	#itero sobre las carpetas y me quedo con la mas reciente
	while f != "":
		if dir.current_is_dir() and f.begins_with("run_"):
			var num := int(f.replace("run_", ""))
			if num > max_run:
				max_run = num
				latest_run = f
		f = dir.get_next()
	
	if latest_run == "":
		return
	
	var run_path := "%s/%s" % ["res://runs", latest_run]
	
	# ahora me llevo el json del ultimo run
	var run_dir := DirAccess.open(run_path)
	if run_dir == null:
		return

	run_dir.list_dir_begin()
	f = run_dir.get_next()
	
	# cargo en el array de anim_files todos los jsons que esten en el directorio
	while f != "":
		if not run_dir.current_is_dir() and f.ends_with(".json"):
			anim_files.append("%s/%s" % [run_path, f])
		f = run_dir.get_next()

	run_dir.list_dir_end()

	anim_files.sort()
	print("Found JSON files:", anim_files.size())

func _play_current():
	if anim_files.size() == 0 or idx >= anim_files.size():
		return

	_clear_previous()
	JSON_PATH = anim_files[idx]
	print("Processing JSON:", JSON_PATH)
	create_animation() # esto ya hace anim_player.play("default/scene")

func _on_anim_finished(_name: StringName):
	idx += 1
	_play_current()

func _clear_previous() -> void:#"funciona"
	if anim_player != null:
		anim_player.stop()

	if anim_player != null and anim_player.has_animation_library("default"):
		anim_player.remove_animation_library("default")

	for n in spawned:
		if is_instance_valid(n) and n.get_parent() == self:
			n.queue_free()
	spawned.clear()

	for ap in audio_players.values():
		if is_instance_valid(ap) and ap.get_parent() == self:
			ap.queue_free()
	audio_players.clear()
	audio_tracks.clear()

	tracks.clear()

func _load_doc(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		push_error("Could not open JSON: %s" % path)
		return {}
	var txt := f.get_as_text()
	f.close()

	var json := JSON.new()
	var err := json.parse(txt)
	if err != OK:
		push_error("Error parsing JSON: %s" % err)
		return {}

	if json.data is Dictionary:
		return json.data as Dictionary
	return {}

#animation constructor("father")
func create_animation():
	var doc: Dictionary = _load_doc(JSON_PATH)
	if doc.is_empty():
		return

	var max_time := 0.0
	var metadata: Dictionary = doc.get("metadata", {})
	if metadata.has("duration"):
		max_time = float(metadata["duration"])

	var entities: Array = doc.get("entities", [])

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
				_apply_set_state(action, t, anim)
			elif kind == "audio":
				_apply_audio(action, t, anim)

	anim.length = max_time if max_time > 0.0 else 0.1
	var library := AnimationLibrary.new()
	library.add_animation("scene", anim)
	anim_player.add_animation_library("default", library)
	anim_player.play("default/scene")

func _apply_set_state(action: Dictionary, t: float, anim: Animation) -> void:
	var state: Dictionary = action.state if action.has("state") else {}
	var ent := str(action.entity)

	var pxpy := _resolve_position_norm(state)
	var px: float = pxpy.x
	var py: float = pxpy.y

	var sxy := _resolve_scale(state, ent)
	var sx: float = sxy.x
	var sy: float = sxy.y

	_apply_visibility(state, ent, t, anim)
	_apply_opacity(state, ent, t, anim)
	_apply_flip_h(state, ent, t, anim)

	var movement := str(action.movement) if action.has("movement") else ""
	if movement == "walk":
		_apply_walk(action, state, ent, t, anim, sx, sy)
	else:
		_apply_default_transform(state, ent, t, anim, px, py, sx, sy)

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

func _apply_visibility(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("visible") and tracks.has(ent) and tracks[ent].has("visible"):
		anim.track_insert_key(tracks[ent]["visible"], t, bool(state.visible))

func _apply_opacity(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("opacity") and tracks.has(ent) and tracks[ent].has("opacity"):
		var op: float = clampf(float(state.opacity), 0.0, 1.0)
		var op_idx := anim.track_insert_key(tracks[ent]["opacity"], t, op)
		var op_ease := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["opacity"], op_idx, op_ease)

func _apply_flip_h(state: Dictionary, ent: String, t: float, anim: Animation) -> void:
	if state.has("flip_h") and tracks.has(ent) and tracks[ent].has("flip_h"):
		anim.track_insert_key(tracks[ent]["flip_h"], t, bool(state.flip_h))

func _apply_walk(action: Dictionary, state: Dictionary, ent: String, t: float, anim: Animation, sx: float, sy: float) -> void:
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
	var _ease: String = str(action.get("easing", "linear"))

	if tracks.has(ent) and tracks[ent].has("method"):
		var key := {"method": "walk_to", "args": [Vector2(px_walk, py_walk), dur, _ease]}
		anim.track_insert_key(tracks[ent]["method"], t, key)

	if tracks.has(ent) and tracks[ent].has("scale"):
		var scale_v_walk := Vector2(sx, sy)
		var scw_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v_walk)
		var _ease_mapw := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["scale"], scw_idx, _ease_mapw)

func _apply_default_transform(state: Dictionary, ent: String, t: float, anim: Animation, px: float, py: float, sx: float, sy: float) -> void:
	if tracks.has(ent) and tracks[ent].has("pos"):
		var viewport := get_viewport_rect().size
		var pos_px := Vector2(px * viewport.x, py * viewport.y)
		var pos_idx := anim.track_insert_key(tracks[ent]["pos"], t, pos_px)
		var ease_map := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["pos"], pos_idx, ease_map)

	if tracks.has(ent) and tracks[ent].has("scale"):
		var scale_v := Vector2(sx, sy)
		var sc_idx := anim.track_insert_key(tracks[ent]["scale"], t, scale_v)
		var ease_map2 := easing_to_curve(str(state.get("easing", "linear")))
		anim.track_set_key_transition(tracks[ent]["scale"], sc_idx, ease_map2)

#easing curve in https://raw.githubusercontent.com/godotengine/godot-docs/master/img/ease_cheatsheet.png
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

#object builder
#arreglar esto urgente, ¿como hacerlo? ok
#esto tiene que estar en una escena propia, en un nodo propio y en una capa de ese nodo background
func _is_background(entity: Dictionary) -> bool:
	if entity.is_empty():
		return false

	if not entity.has("type"):
		return false

	var t := str(entity.get("type", ""))
	return t == "background"
	
func _apply_canvasitem_opacity(ci: CanvasItem, a_in: float) -> void:
	var a: float = clampf(a_in, 0.0, 1.0)
	var m := ci.modulate
	m.a = a
	ci.modulate = m

func _apply_flip_h_to_node(root: Node, flip: bool) -> void:
	if root == null:
		return
	if root is Sprite2D:
		(root as Sprite2D).flip_h = flip
		return
	# Nodes: intenta AnimatedSprite2D child
	var aspr := root.get_node_or_null("AnimatedSprite2D")
	if aspr != null and aspr is AnimatedSprite2D:
		(aspr as AnimatedSprite2D).flip_h = flip

#Scene Tree constructor("Mother"):
func _instantiate_entity_node(entity: Dictionary) -> void:
	var eid: String = str(entity.get("id", ""))
	if eid == "":
		return

	var init: Dictionary = entity.get("initial", {}) as Dictionary
	var is_background := str(entity.get("type", "")) == "background"

	if has_node(eid):
		var existing: Node = get_node(eid)
		_apply_initial_to_node(existing, init)
		if existing is CanvasItem:
			(existing as CanvasItem).z_index = -100 if is_background else 0
		if not spawned.has(existing):
			spawned.append(existing)
		return

	if _try_instantiate_scripted_entity(eid, entity, init):
		if has_node(eid):
			var n := get_node(eid)
			if n is CanvasItem:
				(n as CanvasItem).z_index = -100 if is_background else 0
			if not spawned.has(n):
				spawned.append(n)
		return

	var sprite := Sprite2D.new()
	sprite.name = eid
	_apply_asset_to_sprite(sprite, entity)
	_apply_initial_to_node(sprite, init)
	sprite.z_index = -100 if is_background else 0
	add_child(sprite)
	spawned.append(sprite)

func _apply_initial_to_node(node: Node, init: Dictionary) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = bool(init.get("visible", true))

	if init.has("position"):
		_apply_initial_position(node, init.get("position"))

	if init.has("scale"):
		_apply_initial_scale(node, init.get("scale"))

	if init.has("opacity") and node is CanvasItem:
		_apply_canvasitem_opacity(node as CanvasItem, float(init.get("opacity", 1.0)))

	if init.has("flip_h"):
		_apply_flip_h_to_node(node, bool(init.get("flip_h", false)))

func _apply_initial_position(node: Node, pos_v: Variant) -> void:
	# soporta Dictionary {x,y} o acceso por punto si viene como objeto, cambiar los Variant solo quedan estos
	var px := 0.0
	var py := 0.0
	if pos_v is Dictionary:
		var pd: Dictionary = pos_v
		if pd.has("x"): px = float(pd["x"])
		if pd.has("y"): py = float(pd["y"])
	else:
		px = float(pos_v.x)
		py = float(pos_v.y)

	if node.has_method("set_initial_position"):
		node.set_initial_position(Vector2(px, py))
	elif node is Node2D:
		var viewport_size := get_viewport_rect().size
		(node as Node2D).position = Vector2(px * viewport_size.x, py * viewport_size.y)

func _apply_initial_scale(node: Node, scale_v: Variant) -> void:
	var s := 1.0
	if scale_v is Dictionary:
		var sd: Dictionary = scale_v
		s = float(sd.get("x", sd.get("y", 1.0))) 
	else:
		s = float(scale_v)

	if node is Node2D:
		(node as Node2D).scale = Vector2(s, s)

func _apply_asset_to_sprite(sprite: Sprite2D, entity: Dictionary) -> void:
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
			# separo la string en 2 partes divididas por ":"
			var parts := line.split(":", false, 1)
			if parts.size() < 2:
				continue
			var key := parts[0].strip_edges()
			var path_val := parts[1].strip_edges()
			if key == asset:
				path = "res://%s" % path_val
				break
		f.close()
	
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

#mover todo a escenas en algún momento, otro desastre.
func _try_instantiate_scripted_entity(eid: String, entity: Dictionary, init: Dictionary) -> bool:
	if not entity.has("script"):
		return false

	var script_dict: Dictionary = entity.get("script", {}) as Dictionary
	var sid: String = str(script_dict.get("id", ""))

	if sid != "walk_loop":
		return false
#push_error("template %template doesn't exist")
	var template := get_node_or_null("Person")
	if template == null:
		push_warning("Person template does not exist in main.tscn; cannot instantiate %s" % eid)
		return true

	if template.get_node_or_null("AnimatedSprite2D") == null:
		push_warning("Person template without AnimatedSprite2D; cannot instantiate %s" % eid)
		return true

	var node_dup: Node = template.duplicate(Node.DUPLICATE_USE_INSTANTIATION)
	node_dup.name = eid
	add_child(node_dup)
	_apply_initial_to_node(node_dup, init)
	return true

#movement constructor
func ensure_entity_tracks(entity_id: String, anim: Animation) -> void:
	if tracks.has(entity_id):
		return

	var node := get_node_or_null(entity_id)
	if node == null:
		return

	var path: NodePath = node.get_path()
	var can_visible: bool = (node is CanvasItem)
	var flip_path: String = _resolve_flip_path(node, path)

	if node.has_method("walk_to"):
		_tracks_for_method_entity(entity_id, node, anim, path, can_visible, flip_path)
	else:
		_tracks_for_value_entity(entity_id, node, anim, path, can_visible, flip_path)

func _resolve_flip_path(node: Node, path: NodePath) -> String:
	if node is Sprite2D:
		return "%s:flip_h" % path
	var aspr := node.get_node_or_null("AnimatedSprite2D")
	if aspr != null:
		return "%s/AnimatedSprite2D:flip_h" % path
	return ""

func _add_value_track(anim: Animation, track_path: String) -> int:
	var tid := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tid, track_path)
	return tid

func _maybe_add_value_track(anim: Animation, enabled: bool, track_path: String) -> int:
	if not enabled:
		return -1
	return _add_value_track(anim, track_path)

func _maybe_insert_flip_key(node: Node, anim: Animation, flip_track: int) -> void:
	if flip_track == -1:
		return
	if node is Sprite2D:
		anim.track_insert_key(flip_track, 0.0, (node as Sprite2D).flip_h)
		return
	var aspr := node.get_node_or_null("AnimatedSprite2D")
	if aspr != null and aspr is AnimatedSprite2D:
		anim.track_insert_key(flip_track, 0.0, (aspr as AnimatedSprite2D).flip_h)

func _tracks_for_method_entity(entity_id: String, node: Node, anim: Animation, path: NodePath, can_visible: bool, flip_path: String) -> void:
	var method_track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(method_track, path)

	var scale_track := _add_value_track(anim, "%s:scale" % path)
	var vis_track := _maybe_add_value_track(anim, can_visible, "%s:visible" % path)
	var op_track := _maybe_add_value_track(anim, can_visible, "%s:modulate:a" % path)
	var flip_track := _maybe_add_value_track(anim, flip_path != "", flip_path)

	if node is Node2D:
		anim.track_insert_key(scale_track, 0.0, (node as Node2D).scale)
	if can_visible:
		anim.track_insert_key(vis_track, 0.0, (node as CanvasItem).visible)
		anim.track_insert_key(op_track, 0.0, (node as CanvasItem).modulate.a)
	_maybe_insert_flip_key(node, anim, flip_track)

	var d := {"method": method_track, "scale": scale_track}
	if can_visible:
		d["visible"] = vis_track
		d["opacity"] = op_track
	if flip_track != -1:
		d["flip_h"] = flip_track
	tracks[entity_id] = d

func _tracks_for_value_entity(entity_id: String, node: Node, anim: Animation, path: NodePath, can_visible: bool, flip_path: String) -> void:
	var pos_track := _add_value_track(anim, "%s:position" % path)
	var scale_track := _add_value_track(anim, "%s:scale" % path)
	var vis_track := _maybe_add_value_track(anim, can_visible, "%s:visible" % path)
	var op_track := _maybe_add_value_track(anim, can_visible, "%s:modulate:a" % path)
	var flip_track := _maybe_add_value_track(anim, flip_path != "", flip_path)

	var pos0: Vector2 = (node as Node2D).position if node is Node2D else Vector2.ZERO
	var sc0: Vector2 = (node as Node2D).scale if node is Node2D else Vector2.ONE
	anim.track_insert_key(pos_track, 0.0, pos0)
	anim.track_insert_key(scale_track, 0.0, sc0)

	if can_visible:
		anim.track_insert_key(vis_track, 0.0, (node as CanvasItem).visible)
		anim.track_insert_key(op_track, 0.0, (node as CanvasItem).modulate.a)
	_maybe_insert_flip_key(node, anim, flip_track)

	var d := {"pos": pos_track, "scale": scale_track}
	if can_visible:
		d["visible"] = vis_track
		d["opacity"] = op_track
	if flip_track != -1:
		d["flip_h"] = flip_track
	tracks[entity_id] = d

#sound
func _apply_audio(action: Dictionary, t: float, anim: Animation) -> void:
	if action.has("asset"):
		var at_id := _make_audio_player_for_asset(str(action.asset), anim)
		var _call := {"method":"play", "args":[]}
		anim.track_insert_key(at_id, t, _call)

func _make_audio_player_for_asset(asset_name: String, anim: Animation) -> int:
	if audio_players.has(asset_name):
		return audio_tracks[asset_name]

	var fullpath := get_asset_path(asset_name)
	var audio_player := AudioStreamPlayer.new()
	if ResourceLoader.exists(fullpath):
		audio_player.stream = load(fullpath)
	else:
		push_warning("Audio asset not found: %s" % fullpath)

	add_child(audio_player)

	var audio_track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(audio_track, NodePath(audio_player.get_path()))

	audio_players[asset_name] = audio_player
	audio_tracks[asset_name] = audio_track
	return audio_track
