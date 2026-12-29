class_name ModelLib
## Loads the baked models (built by tools/models*.py): every model as limb groups with pivots.

const FILES := ["models", "models_epic", "models_foes", "models_more", "models_hero"]

static var _models := {}


static func load_all() -> void:
	for f in FILES:
		_load(f)


## Bakes are gzipped behind their raw size, which keeps the web download small.
static func unpack(path: String) -> PackedByteArray:
	var z := FileAccess.get_file_as_bytes(path)
	return z.slice(4).decompress(z.decode_u32(0), FileAccess.COMPRESSION_GZIP)


static func _load(file: String) -> void:
	var b := unpack("res://data/%s.bin" % file)
	var o := 4
	for m in b.decode_u32(0):
		var nl := b.decode_u32(o)
		var mname := b.slice(o + 4, o + 4 + nl).get_string_from_utf8()
		o += 4 + nl
		var gc := b.decode_u32(o)
		o += 4
		var groups := []
		for g in gc:
			var gl := b.decode_u32(o)
			var gname := b.slice(o + 4, o + 4 + gl).get_string_from_utf8()
			o += 4 + gl
			var piv := Vector3(b.decode_float(o), b.decode_float(o + 4), b.decode_float(o + 8))
			var nv := b.decode_u32(o + 12)
			var ni := b.decode_u32(o + 16)
			o += 20
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
			o += nv * 12
			arr[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array()
			o += nv * 12
			arr[Mesh.ARRAY_COLOR] = b.slice(o, o + nv * 16).to_color_array()
			o += nv * 16
			arr[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array()
			o += ni * 4
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			groups.append({"name": gname, "pivot": piv, "mesh": mesh})
		_models[mname] = groups


static func groups(model: String) -> Array:
	return _models[model]


static func mesh(model: String) -> ArrayMesh:
	return _models[model][0].mesh


static func has(model: String) -> bool:
	return _models.has(model)
