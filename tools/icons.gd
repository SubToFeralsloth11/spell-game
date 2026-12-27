extends SceneTree
## Renders web/logo.svg to every icon size. godot --headless --path . -s res://tools/icons.gd

func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://web/logo.svg")
	# Launchers crop maskable icons to a circle, so the art is drawn smaller there.
	var mask := svg.replace('viewBox="0 0 512 512"', 'viewBox="-56 -56 624 624"').replace('<rect width="512" height="512"', '<rect x="-60" y="-60" width="632" height="632"')
	var round := svg.replace('<rect width="512" height="512"', '<rect width="512" height="512" rx="112"')
	for o in [[round, 192, "web/icon-192"], [round, 512, "web/icon-512"], [mask, 512, "web/icon-maskable"], [svg, 180, "web/apple-touch-icon"], [round, 256, "assets/icon"]]:
		var im := Image.new()
		im.load_svg_from_string(o[0], o[1] / 512.0)
		print(o[2], " ", im.get_size(), " ", im.save_png("res://%s.png" % o[2]))
	quit()
