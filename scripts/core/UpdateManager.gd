extends Node

## Native In-App GitHub Releases Self-Updater for Buddy Bounce.
## Checks GitHub Releases API silently on startup (or manually from Settings),
## streams the new arm64 APK directly to user://buddy_bounce_update.apk with live
## progress, and invokes the native Android Package Installer via Godot's built-in
## FileProvider (no web browser ever opened!).

signal update_available(latest_version: String, notes: String, size_mb: float)
signal up_to_date(current_version: String)
signal check_failed(reason: String)
signal download_progress(downloaded_bytes: int, total_bytes: int)
signal download_finished(apk_path: String)
signal download_failed(reason: String)

const REPO := "haseebicious-apps/buddy-bounce"
const API_URL := "https://api.github.com/repos/haseebicious-apps/buddy-bounce/releases/latest"
const UPDATE_APK_USER_PATH := "user://buddy_bounce_update.apk"

var current_version: String = "1.0.0"
var latest_version: String = ""
var release_notes: String = ""
var apk_download_url: String = ""
var apk_size_bytes: int = 0

var is_checking: bool = false
var is_downloading: bool = false
var _manual_check: bool = false

var _api_req: HTTPRequest
var _dl_req: HTTPRequest


func _ready() -> void:
	current_version = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))

	# Clean up any leftover downloaded APK from a previous successful update
	if FileAccess.file_exists(UPDATE_APK_USER_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UPDATE_APK_USER_PATH))

	_api_req = HTTPRequest.new()
	_api_req.use_threads = true
	_api_req.timeout = 10.0
	_api_req.request_completed.connect(_on_api_completed)
	add_child(_api_req)

	_dl_req = HTTPRequest.new()
	_dl_req.use_threads = true
	_dl_req.timeout = 180.0
	_dl_req.max_redirects = 8
	_dl_req.request_completed.connect(_on_download_completed)
	add_child(_dl_req)

	# Silent background update check 2.5s after launch so startup stays instant & 100% offline-safe
	var t := get_tree().create_timer(2.5)
	t.timeout.connect(func() -> void:
		check_for_updates(false)
	, CONNECT_ONE_SHOT)


func _process(_delta: float) -> void:
	if is_downloading and _dl_req != null:
		var got := _dl_req.get_downloaded_bytes()
		var total := _dl_req.get_body_size()
		if total <= 0:
			total = apk_size_bytes
		download_progress.emit(got, total)


func check_for_updates(manual: bool = true) -> void:
	if is_checking or is_downloading:
		return
	is_checking = true
	_manual_check = manual
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: BuddyBounce/%s" % current_version,
	])
	var err := _api_req.request(API_URL, headers, HTTPClient.METHOD_GET)
	if err != OK:
		is_checking = false
		if _manual_check:
			check_failed.emit("Offline or unable to reach GitHub.")


func _on_api_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if _manual_check:
			if response_code == 404:
				check_failed.emit("No published releases found yet.")
			else:
				check_failed.emit("Could not check for updates (offline).")
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		if _manual_check:
			check_failed.emit("Invalid update metadata.")
		return

	var d: Dictionary = parsed
	var tag := String(d.get("tag_name", "")).strip_edges()
	var ver := tag.lstrip("vV")
	if ver == "":
		if _manual_check:
			up_to_date.emit(current_version)
		return

	# Find signed arm64 APK asset on the GitHub Release
	var found_url := ""
	var found_size := 0
	var assets: Variant = d.get("assets", [])
	if typeof(assets) == TYPE_ARRAY:
		for a in assets:
			if typeof(a) != TYPE_DICTIONARY:
				continue
			var aname := String(a.get("name", "")).to_lower()
			if aname.ends_with(".apk"):
				var url := String(a.get("browser_download_url", ""))
				var sz := int(a.get("size", 0))
				if "arm64" in aname or found_url == "":
					found_url = url
					found_size = sz
					if "arm64" in aname:
						break

	if found_url == "":
		if _manual_check:
			up_to_date.emit(current_version)
		return

	if _is_newer_version(ver, current_version):
		latest_version = ver
		apk_download_url = found_url
		apk_size_bytes = found_size
		release_notes = String(d.get("body", "")).strip_edges()
		if release_notes.length() > 240:
			release_notes = release_notes.substr(0, 237) + "..."
		var size_mb := float(found_size) / (1024.0 * 1024.0)
		update_available.emit(latest_version, release_notes, size_mb)
	elif _manual_check:
		up_to_date.emit(current_version)


func start_download_and_install() -> void:
	if is_downloading or apk_download_url == "":
		return
	var abs_path := ProjectSettings.globalize_path(UPDATE_APK_USER_PATH)
	if FileAccess.file_exists(UPDATE_APK_USER_PATH):
		DirAccess.remove_absolute(abs_path)

	is_downloading = true
	_dl_req.download_file = UPDATE_APK_USER_PATH
	var headers := PackedStringArray([
		"Accept: application/octet-stream",
		"User-Agent: BuddyBounce/%s" % current_version,
	])
	var err := _dl_req.request(apk_download_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		is_downloading = false
		download_failed.emit("Failed to start APK download.")


func cancel_download() -> void:
	if is_downloading and _dl_req != null:
		_dl_req.cancel_request()
		is_downloading = false


func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		download_failed.emit("Download failed (HTTP %d)." % response_code)
		return

	if not FileAccess.file_exists(UPDATE_APK_USER_PATH):
		download_failed.emit("Downloaded APK file missing.")
		return

	# Sanity-verify valid APK (ZIP magic header PK\x03\x04 and > 1 MB)
	var f := FileAccess.open(UPDATE_APK_USER_PATH, FileAccess.READ)
	if f == null:
		download_failed.emit("Cannot read downloaded APK.")
		return
	var fsize := f.get_length()
	var magic := f.get_buffer(4)
	f.close()
	if fsize < 1024 * 1024 or magic.size() < 4 or magic[0] != 0x50 or magic[1] != 0x4B:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UPDATE_APK_USER_PATH))
		download_failed.emit("Downloaded file is not a valid APK.")
		return

	var abs_apk := ProjectSettings.globalize_path(UPDATE_APK_USER_PATH)
	download_finished.emit(abs_apk)
	prompt_android_installer(abs_apk)


func prompt_android_installer(abs_apk_path: String) -> void:
	# Uses Godot 4's built-in FileProvider (com.haseebiciousapps.buddybounce.fileprovider)
	# + REQUEST_INSTALL_PACKAGES permission to launch Android's native Package Installer
	# directly — NEVER opens a web browser!
	OS.shell_open(abs_apk_path)


func _is_newer_version(candidate: String, installed: String) -> bool:
	var ca := _parse_semver(candidate)
	var ia := _parse_semver(installed)
	for i in range(3):
		if ca[i] > ia[i]:
			return true
		if ca[i] < ia[i]:
			return false
	return false


func _parse_semver(ver: String) -> Array[int]:
	var clean := ver.split("-")[0]
	var parts := clean.split(".")
	var out: Array[int] = [0, 0, 0]
	for i in range(mini(3, parts.size())):
		out[i] = int(parts[i])
	return out
