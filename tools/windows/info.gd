extends SceneTree
func _initialize():
	var folder="export/SRT4-Windows/Licenses/"
	var f=FileAccess.open(folder+"Godot.txt",FileAccess.WRITE)
	f.store_string(Engine.get_license_text())
	f=FileAccess.open(folder+"Godot-third-party.txt",FileAccess.WRITE)
	var licenses=Engine.get_license_info()
	for part in Engine.get_copyright_info():
		f.store_string(str(part)+"\n")
	for key in licenses: f.store_string(key+"\n"+licenses[key]+"\n")
	var src=Image.new()
	src.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"))
	src.save_png("export/win-icon.png")
	quit()
