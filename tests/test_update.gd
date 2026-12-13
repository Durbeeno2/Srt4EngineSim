extends SceneTree
const Check = preload("res://scripts/ui/update_check.gd")
func _initialize():
	for test in [["v0.1","0.1",false],["v0.1.0","0.1",false],["v0.1.1","0.1",true],
			["v0.10","0.9",true],["v1.0","0.99.9",true],["v0.9","0.10",false],
			["v1.0-beta","0.1",false],["v1..1","0.1",false],["v2.-1","0.1",false],
			["https://example.org","0.1",false],["v2.0","bad",false]]:
		if Check.newer(test[0],test[1]) != test[2]:
			print("FAIL ",test)
			quit(1)
			return
	var button = Check.new()
	var response := '{"draft":false,"prerelease":false,"tag_name":"v999.1"}'.to_utf8_buffer()
	button.hide()
	button._complete(HTTPRequest.RESULT_SUCCESS,403,[],response)
	button._complete(HTTPRequest.RESULT_SUCCESS,200,[], '{"draft":true,"prerelease":false,"tag_name":"v999.1"}'.to_utf8_buffer())
	button._complete(HTTPRequest.RESULT_SUCCESS,200,[], '{"draft":false,"prerelease":true,"tag_name":"v999.1"}'.to_utf8_buffer())
	if button.visible:
		button.free()
		quit(1)
		return
	button._complete(HTTPRequest.RESULT_SUCCESS,200,[],response)
	var shown = button.visible and button.text.contains("v999.1")
	button.free()
	if not shown:
		quit(1)
		return
	print("PASS update versions and release responses")
	quit()
