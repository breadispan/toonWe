class_name LLMBuilder
extends Node

var http_request =HTTPRequest
var _api_key : String
signal generation_finished
enum State {
	IDLE,
	GENERATING_STORY,
	GENERATING_SCENES,
}
var _state = State.IDLE
var scenes_array : Array = []
var _current_index := 0
var _current_run_folder := ""
var final_prompt_tokens := 0
var final_completion_tokens := 0
var final_total_tokens := 0

func _init() -> void:
	pass
	
func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)
	
	var API_KEY := ""

	var f = FileAccess.open("res://.env", FileAccess.READ)
	if f:
		while not f.eof_reached():
			var line = f.get_line().strip_edges()
			if line.begins_with("API_KEY="):
				API_KEY = line.replace("API_KEY=", "")
				break
		f.close()
		
	_api_key = API_KEY

func generate(story: String):

	_state = State.GENERATING_STORY
	request_story(story)

func _on_request_completed(_result, _response_code, _headers, body):

	var text = body.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	
	if not parsed.has("choices") \
		or parsed["choices"].size() == 0 \
		or not parsed["choices"][0].has("message") \
		or not parsed["choices"][0]["message"].has("content"):
			push_error("Error during OpenAI request: %s" % parsed)

	var content = parsed["choices"][0]["message"]["content"]
	
	if _state == State.GENERATING_STORY:
		_parse_story(content)
		return
		
	if _state == State.GENERATING_SCENES:
		var usage = parsed["usage"]
		_parse_scene(content, usage)
		
		_current_index = _current_index + 1
		
		if _current_index >= scenes_array.size():
			_state = State.IDLE
			var token_log = "prompt_tokens: %d\ncompletion_tokens: %d\ntotal_tokens: %d\n" % [
				final_prompt_tokens,
				final_completion_tokens,
				final_total_tokens
			]
			var token_file = FileAccess.open("%s/tokens.txt" % _current_run_folder, FileAccess.WRITE)
			token_file.store_string(token_log)
			token_file.close()
			emit_signal("generation_finished")
			return
		
		var sentence = scenes_array[_current_index]
		request_json(sentence)
		

func get_file_content(file_name: String) -> String:
	var file := FileAccess.open("res://LLM_rules/" + file_name, FileAccess.READ)
	if file == null:
		push_error("Can't open " + file_name)
		return ""
	return file.get_as_text()

func _get_run_folder() -> String:
	
	var base_dir = "res://runs"
	DirAccess.make_dir_recursive_absolute(base_dir)

	var dir = DirAccess.open(base_dir)

	# run index al principio vale 1, va a ir aumentando hasta el valor del run actual
	var run_index = 1
	while dir.dir_exists("run_%d" % run_index):
		run_index += 1

	# Ej: res://runs/run_4/ con run_index = 4
	var run_folder = "%s/run_%d" % [base_dir, run_index]
	DirAccess.make_dir_recursive_absolute(run_folder)
	
	_current_run_folder = run_folder
	
	return run_folder

func request_story(story: String):
	var story_to_scenes_prompt := get_file_content("story_to_scenes.md")
	if story_to_scenes_prompt == "": return
	
	request_to_LLM(story_to_scenes_prompt, story)

func request_json(scene: String):
	var rules := get_file_content("scene_to_script.md")
	if rules == "": return
	var schema := get_file_content("schema.json")
	if schema == "": return
	var assets := get_file_content("avaiable_assets.md")
	if assets == "": return
	
	var story_in_sentences := "\n".join(scenes_array)	

	var developer_prompt := rules \
		+ "\n This is the story separated in sentences, so that you can have context:\n" + story_in_sentences \
		+ "\n The current sentence index you will be converting is: " + str(_current_index) \
		+ "\n You will have the complete sentence at the end of this prompt" \
		+ "\n\nJSON schema:\n" + schema \
		+ "\n\nThis is the assets list, use as much as you need\n" + assets \
		+ "\n\n"
		
	request_to_LLM(developer_prompt, scene)

func request_to_LLM(dev_prompt: String, user_prompt: String):
	var url = "https://api.openai.com/v1/chat/completions"
	
	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer %s" % _api_key
	]
	
	var body = {
		"model": "gpt-4.1-mini",
		"messages": [
			{
				"role": "developer",
				"content": dev_prompt
			},
			{
				"role": "user",
				"content": user_prompt
			}
		]
	}
	
	var json_body = JSON.stringify(body)
	
	http_request.request(
		url,
		headers,
		HTTPClient.METHOD_POST,
		json_body
	)

func _parse_story(story: String):
	var run_folder := _get_run_folder()
	
	var story_file = FileAccess.open("%s/story.md" % run_folder, FileAccess.WRITE)
	story_file.store_string(story)
	story_file.close()
	
	var lines = story.split("\n")

	var capture := false

	for line in lines:
		line = line.strip_edges()

		if line.begins_with("Scenes:"):
			capture = true
			continue

		if capture and line != "":
			var dot_idx = line.find(". ")
			if dot_idx != -1:
				var scene_text = line.substr(dot_idx + 2)
				scenes_array.append(scene_text)
				
	_current_index = 0
	_state = State.GENERATING_SCENES
	var scene = scenes_array[_current_index]
	
	request_json(scene)

func _parse_scene(scene: String, usage: Variant):
	# parsear el JSON que vino dentro de content
	var animation_json = JSON.parse_string(scene)
	
	var run_folder := _current_run_folder

	# me llevo title del json generado para ponerle nombre al json
	var title = animation_json["metadata"]["title"]
	title = title.replace(" ", "_")

	var json_path = "%s/%s_%s.json" % [run_folder, _current_index, title]

	var f = FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(scene)
	f.close()

	# guardo info de los tonkens gastados
	
	var prompt_tokens = int(usage["prompt_tokens"])
	var completion_tokens = int(usage["completion_tokens"])
	var total_tokens = int(usage["total_tokens"])
	
	final_completion_tokens = final_completion_tokens + completion_tokens
	final_prompt_tokens = final_prompt_tokens + prompt_tokens
	final_total_tokens = final_total_tokens + total_tokens
