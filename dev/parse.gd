extends Node
## 모든 스크립트를 한 번씩 읽어 문법 오류를 몇 초 만에 찾는다.
##   godot --headless --path . res://dev/parse.tscn


func _ready() -> void:
	var count := 0
	var folders: Array[String] = ["res://scripts", "res://dev"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for name_only in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(name_only))
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				load(folder.path_join(file))
				count += 1
	print("CHECKED %d" % count)
	get_tree().quit()
