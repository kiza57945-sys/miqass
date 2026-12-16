@tool
extends EditorPlugin

var exporter := Exporter.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)

class Exporter extends EditorExportPlugin:
	func _get_name() -> String:
		return "MiqassMedia"

	func _supports_platform(platform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform, _debug) -> PackedStringArray:
		return PackedStringArray(["miqass/miqass.aar"])

	func _get_android_dependencies(_platform, _debug) -> PackedStringArray:
		return PackedStringArray(["com.microsoft.onnxruntime:onnxruntime-android:1.19.2",
			"com.alphacephei:vosk-android:0.3.47", "com.google.mlkit:translate:17.0.3"])
