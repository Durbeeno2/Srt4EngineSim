extends SceneTree
const Check = preload("res://scripts/ui/update_check.gd")
func _initialize():
	for test in [["v0.75","0.70",true],["v0.75","0.75",false],["v0.70","0.75",false],
			["v0.70","0.60",true],["v0.70","0.70",false],["v0.60","0.70",false],["v0.60","0.60",false],["v0.60.1","0.60",true],["v0.6","0.53",false],["v0.60","0.53",true],["v0.60","0.52",true],["v0.53","0.60",false],["v0.1","0.1",false],["v0.1.0","0.1",false],["v0.1.1","0.1",true],
			["v0.10","0.9",true],["v1.0","0.99.9",true],["v0.9","0.10",false],
			["v1.0-beta","0.1",false],["v1..1","0.1",false],["v2.-1","0.1",false],
			["https://example.org","0.1",false],["v2.0","bad",false]]:
		if Check.newer(test[0],test[1]) != test[2]:
			print("FAIL ",test)
			quit(1)
			return
	var data = {"tag_name":"v1.0","draft":false,"prerelease":false,"assets":[]}
	for mobile in [true,false]:
		var name = "SRT4-Android-arm64.apk" if mobile else "SRT4-Windows-x64.zip"
		var url = "https://github.com/Durbeeno2/Srt4EngineSim/releases/download/v1.0/"+name
		var item = {"name":name,"browser_download_url":url,"size":500,"digest":"sha256:"+"a".repeat(64)}
		data.assets = [item]
		if Check.select_asset(data,"0.2",mobile).get("url") != url:
			quit(1)
			return
		for field in ["draft","prerelease","digest","size","browser_download_url","name","tag_name"]:
			var bad = data.duplicate(true)
			if field in ["draft","prerelease"]: bad[field] = true
			elif field == "tag_name": bad.tag_name = "v0.1"
			elif field == "size": bad.assets[0].size = 999999999
			else: bad.assets[0][field] = "untrusted"
			if not Check.select_asset(bad,"0.2",mobile).is_empty():
				print("FAIL ",field)
				quit(1)
				return
	print("PASS update version and trusted release assets")
	quit()
