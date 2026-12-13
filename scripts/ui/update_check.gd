## Check only while the ignition screen is open. Never fetch or execute an installer.
extends Button

const API := "https://api.github.com/repos/Durbeeno2/Srt4EngineSim/releases/latest"
const DOWNLOAD := "https://github.com/Durbeeno2/Srt4EngineSim/releases/latest"

static func newer(tag: String, installed: String) -> bool:
	if not tag.begins_with("v"):
		return false
	var versions := []
	for value in [tag.substr(1), installed]:
		var parts = value.split(".")
		if parts.size() < 2 or parts.size() > 3:
			return false
		var nums := [0,0,0]
		for i in parts.size():
			if parts[i].length() > 8 or not parts[i].is_valid_int() or str(int(parts[i])) != parts[i] or int(parts[i]) < 0:
				return false
			nums[i] = int(parts[i])
		versions.append(nums)
	for i in 3:
		if versions[0][i] != versions[1][i]:
			return versions[0][i] > versions[1][i]
	return false

func _ready() -> void:
	hide()
	var http := HTTPRequest.new()
	http.timeout = 6
	http.body_size_limit = 262144
	http.max_redirects = 0
	add_child(http)
	http.request_completed.connect(_complete)
	http.request(API, ["Accept: application/vnd.github+json", "User-Agent: Srt4EngineSim"])

func _complete(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or data.get("draft",true) or data.get("prerelease",true):
		return
	var tag := str(data.get("tag_name",""))
	if not newer(tag, ProjectSettings.get_setting("application/config/version","")):
		return
	text = "Download " + tag + "  ↗"
	add_theme_font_size_override("font_size",24)
	add_theme_color_override("font_color", Color("#ffb16a"))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(248,62)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	pressed.connect(func(): OS.shell_open(DOWNLOAD))
	show()
