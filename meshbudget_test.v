module meshbudget

import encoding.binary

fn test_inspect_glb_header() {
	body := '{"asset":{"version":"2.0"}} '.bytes()
	total := u32(20 + body.len)
	mut glb := []u8{len: int(total)}
	binary.little_endian_put_u32(mut glb[0..4], u32(0x46546C67))
	binary.little_endian_put_u32(mut glb[4..8], u32(2))
	binary.little_endian_put_u32(mut glb[8..12], total)
	binary.little_endian_put_u32(mut glb[12..16], u32(body.len))
	binary.little_endian_put_u32(mut glb[16..20], u32(0x4E4F534A))
	for i, b in body {
		glb[20 + i] = b
	}
	info := inspect_glb_header(glb) or { panic(err) }
	assert info.version == 2
	assert info.actual_bytes == glb.len
}

fn test_inspect_binary_stl_header() {
	mut stl := []u8{len: 84 + 2 * 50}
	hdr := '3D GPT mesh'.bytes()
	for i, b in hdr {
		stl[i] = b
	}
	binary.little_endian_put_u32(mut stl[80..84], u32(2))
	info := inspect_binary_stl_header(stl) or { panic(err) }
	assert info.triangles == 2
	assert info.header_text == '3D GPT mesh'
	if _ := inspect_binary_stl_header(stl[0..100]) {
		assert false, 'expected truncated STL error'
	}
}

fn test_estimate_vram_mb() {
	mb := estimate_vram_mb(2048, 3, 4.0, true) or { panic(err) }
	assert mb == 64.0
}
