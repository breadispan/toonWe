class_name LLMBuilder
extends Node

var http_request =HTTPRequest
var _api_key : String
signal generation_finished
var _last_prompt: String

func _init() -> void:
	pass
	
func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)
	
func generate(story: String):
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
	
		
	var rules_file := FileAccess.open("res://LLM_rules/rules.txt", FileAccess.READ)
	if rules_file == null:
		push_error("Can't open rules.txt")
		return
	var rules := rules_file.get_as_text()

	var schema_file := FileAccess.open("res://LLM_rules/schema.json", FileAccess.READ)
	if schema_file == null:
		push_error("Can't open schema.json")
		return
	var schema := schema_file.get_as_text()

	var assets_file := FileAccess.open("res://LLM_rules/avaiable_assets.txt", FileAccess.READ)
	if assets_file == null:
		push_error("Can't open avaiable_assets.txt")
		return
	var assets := assets_file.get_as_text()

	var developer_prompt := rules \
		+ "\n\nJSON schema:\n" + schema \
		+ "\n\nThis is the assets list, use as much as you need\n" + assets \
		+ "\n\n"		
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
				"content": developer_prompt
			},
			{
				"role": "user",
				"content": story
			}
		]
	}
	
	var json_body = JSON.stringify(body)
	
	_last_prompt = developer_prompt + story
	
	var _err = http_request.request(
		url,
		headers,
		HTTPClient.METHOD_POST,
		json_body
	)

func _on_request_completed(_result, _response_code, _headers, body):

	var text = body.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	
	if not parsed.has("choices") \
		or parsed["choices"].size() == 0 \
		or not parsed["choices"][0].has("message") \
		or not parsed["choices"][0]["message"].has("content"):
			push_error("Error during OpenAI request: %s" % parsed)


	var content = parsed["choices"][0]["message"]["content"]

	# parsear el JSON que vino dentro de content
	var animation_json = JSON.parse_string(content)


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

	# me llevo title del json generado para ponerle nombre al json

	var title = animation_json["metadata"]["title"]
	title = title.replace(" ", "_")

	var json_path = "%s/%s.json" % [run_folder, title]

	var f = FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(content)
	f.close()

	# guardo info de los tonkens gastados
	
	var usage = parsed["usage"]
	var prompt_tokens = int(usage["prompt_tokens"])
	var completion_tokens = int(usage["completion_tokens"])
	var total_tokens = int(usage["total_tokens"])
	
	var token_log = "prompt_tokens: %d\ncompletion_tokens: %d\ntotal_tokens: %d\n" % [
		prompt_tokens,
		completion_tokens,
		total_tokens
	]

	var token_file = FileAccess.open("%s/tokens.txt" % run_folder, FileAccess.WRITE)
	token_file.store_string(token_log)
	token_file.close()
	
	var prompt_file = FileAccess.open("%s/prompt.txt" % run_folder, FileAccess.WRITE)
	prompt_file.store_string(_last_prompt)
	prompt_file.close()
	
	emit_signal("generation_finished")
