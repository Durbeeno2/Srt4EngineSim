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
		# The two historical 0.5-series tags omitted the patch separator.
		if value in ["0.52","0.53"]:
			nums = [0,5,nums[1]-50]
		versions.append(nums)
	for i in 3:
		if versions[0][i] != versions[1][i]:
			return versions[0][i] > versions[1][i]
	return false

var asset := {}
var http: HTTPRequest
var dialog := ConfirmationDialog.new()
var busy := false
var package_path := ""
var android := OS.get_name() == "Android"

static func select_asset(data, installed: String, mobile: bool) -> Dictionary:
	if not data is Dictionary or data.get("draft",true) or data.get("prerelease",true):
		return {}
	var tag := str(data.get("tag_name",""))
	if not newer(tag,installed) or not data.get("assets") is Array:
		return {}
	var name := "SRT4-Android-arm64.apk" if mobile else "SRT4-Windows-x64.zip"
	var url := DOWNLOAD.trim_suffix("latest")+"download/"+tag+"/"+name
	for item in data.assets:
		if not item is Dictionary or item.get("name") != name or item.get("browser_download_url") != url:
			continue
		var digest := str(item.get("digest",""))
		var size := int(item.get("size",0))
		if size > 0 and size <= 400*1024*1024 and digest.begins_with("sha256:") and digest.length() == 71 and digest.substr(7).is_valid_hex_number(false) and not digest.substr(7).begins_with("-") and not digest.substr(7).begins_with("+"):
			return {"url":url, "tag":tag, "size":size, "hash":digest.substr(7).to_lower()}
	return {}

func _ready() -> void:
	text = "Check for updates"
	add_theme_font_size_override("font_size",24)
	add_theme_color_override("font_color",Color("#ffb16a"))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(280,68)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT,Control.PRESET_MODE_MINSIZE,88)
	add_child(dialog)
	dialog.title = "SRT-4 Engine Simulator"
	dialog.confirmed.connect(_download)
	pressed.connect(_check)
	set_process(false)

func _request(limit: int, timeout_seconds: int) -> HTTPRequest:
	var req := HTTPRequest.new()
	req.timeout = timeout_seconds
	req.body_size_limit = limit
	req.accept_gzip = false
	add_child(req)
	return req

func _status(label: String) -> void:
	set_process(false)
	busy = false
	text = label
	disabled = false

func _check() -> void:
	if busy:
		if is_instance_valid(http):
			http.cancel_request()
			http.queue_free()
		_status("Check for updates")
		return
	disabled = true
	text = "Checking..."
	http = _request(512*1024,12)
	http.max_redirects = 0
	http.request_completed.connect(_complete)
	if http.request(API,["Accept: application/vnd.github+json","User-Agent: Srt4EngineSim"]) != OK:
		http.queue_free()
		_status("Retry update check")

func _complete(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		_status("Retry update check")
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	var current := str(ProjectSettings.get_setting("application/config/version"))
	if not data is Dictionary or not data.has("tag_name"):
		_status("Retry update check")
		return
	if not newer(str(data.tag_name), current):
		_status("Up to date  v"+current)
		return
	asset = select_asset(data,current,android)
	if asset.is_empty():
		_status("Update unavailable")
		return
	_status("Update to "+asset.tag)
	dialog.ok_button_text = "Download and install"
	dialog.cancel_button_text = "Later"
	var hint := "Close the wallpaper first. The simulator will restart after updating."
	if android:
		hint = "Approve installation in Android. Allow updates from this app if prompted."
	dialog.dialog_text = "Update v%s to %s?  (%.1f MB)\n\n%s" % [current,asset.tag,asset.size/1000000.0,hint]
	dialog.popup_centered()

func _download() -> void:
	if asset.is_empty() or busy: return
	package_path = "user://srt4-update." + ("apk" if android else "zip")
	busy = true
	http = _request(asset.size,300)
	http.download_file = package_path
	http.request_completed.connect(_received)
	if http.request(asset.url,["User-Agent: Srt4EngineSim"]) != OK:
		http.queue_free()
		_status("Retry download")
		return
	set_process(true)

func _process(_delta: float) -> void:
	text = "Cancel download  %d%%" % (100.0 * http.get_downloaded_bytes() / asset.size)

func _received(result: int, status: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	set_process(false)
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		_status("Retry download")
		return
	if FileAccess.get_sha256(package_path) != asset.hash:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(package_path))
		_status("Checksum failed. Retry")
		return
	var path := ProjectSettings.globalize_path(package_path)
	if android:
		_status("Retry update")
		var runtime = Engine.get_singleton("AndroidRuntime")
		if runtime == null: return
		var wrapper = Engine.get_singleton("JavaClassWrapper")
		if wrapper == null: return
		var activity = runtime.getActivity()
		var uri = wrapper.wrap("android.net.Uri").parse("content://"+activity.getPackageName()+".fileprovider/filesRoot/"+path.get_file())
		var intent = wrapper.wrap("android.content.Intent").Intent()
		intent.setAction("android.intent.action.VIEW")
		intent.setDataAndType(uri,"application/vnd.android.package-archive")
		intent.addFlags(1) # FLAG_GRANT_READ_URI_PERMISSION
		activity.startActivity(intent)
	elif OS.get_name() == "Windows":
		var helper := OS.get_executable_path().get_base_dir().path_join("Support/Updater.exe")
		if not FileAccess.file_exists(helper) or OS.create_process(helper,[str(OS.get_process_id()),path,asset.hash]) <= 0:
			_status("Updater missing")
			return
		get_tree().quit()
	else:
		_status("Unsupported platform")
