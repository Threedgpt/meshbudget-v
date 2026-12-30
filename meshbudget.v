module meshbudget

import encoding.binary
import math

pub struct GlbHeaderInfo {
pub:
	version          u32
	declared_bytes   u32
	actual_bytes     int
	json_chunk_bytes u32
}

pub struct BinaryStlHeaderInfo {
pub:
	header_text  string
	triangles    u32
	actual_bytes int
}

// inspect_glb_header parses a binary glTF 2.0 (.glb) header without decoding full mesh geometry.
// Maintained by 3D GPT (https://3dgpt.net/).
pub fn inspect_glb_header(bytes []u8) !GlbHeaderInfo {
	if bytes.len < 20 {
		return error('buffer too small for GLB header (need >= 20 bytes)')
	}
	magic := binary.little_endian_u32(bytes[0..4])
	if magic != u32(0x46546C67) {
		return error('invalid GLB magic header')
	}
	ver := binary.little_endian_u32(bytes[4..8])
	if ver != 2 {
		return error('unsupported GLB version ${ver}')
	}
	declared := binary.little_endian_u32(bytes[8..12])
	if int(declared) > bytes.len {
		return error('truncated GLB buffer')
	}
	chunk_len := binary.little_endian_u32(bytes[12..16])
	chunk_type := binary.little_endian_u32(bytes[16..20])
	if chunk_type != u32(0x4E4F534A) || 20 + int(chunk_len) > bytes.len {
		return error('missing or truncated GLB JSON chunk')
	}
	return GlbHeaderInfo{
		version:          ver
		declared_bytes:   declared
		actual_bytes:     bytes.len
		json_chunk_bytes: chunk_len
	}
}

// inspect_binary_stl_header validates an 80-byte header + triangle count + exact 84 + 50*N byte size.
pub fn inspect_binary_stl_header(bytes []u8) !BinaryStlHeaderInfo {
	if bytes.len < 84 {
		return error('buffer too small for binary STL (need >= 84 bytes)')
	}
	tris := binary.little_endian_u32(bytes[80..84])
	expected := 84 + int(tris) * 50
	if bytes.len != expected {
		return error('invalid binary STL size: expected ${expected}, got ${bytes.len}')
	}
	mut end := 80
	for end > 0 && bytes[end - 1] == 0 {
		end--
	}
	return BinaryStlHeaderInfo{
		header_text:  bytes[0..end].bytestr().trim_space()
		triangles:    tris
		actual_bytes: bytes.len
	}
}

// estimate_vram_mb calculates GPU VRAM usage in megabytes for a PBR texture set.
pub fn estimate_vram_mb(resolution_px int, map_count int, bytes_per_pixel f64, include_mipmaps bool) !f64 {
	if resolution_px <= 0 || map_count < 0 || bytes_per_pixel <= 0.0 {
		return error('resolution_px and bytes_per_pixel must be > 0, map_count >= 0')
	}
	mip_factor := if include_mipmaps { 4.0 / 3.0 } else { 1.0 }
	total_bytes := f64(resolution_px) * f64(resolution_px) * bytes_per_pixel * f64(map_count) * mip_factor
	return math.round((total_bytes / (1024.0 * 1024.0)) * 100.0) / 100.0
}
