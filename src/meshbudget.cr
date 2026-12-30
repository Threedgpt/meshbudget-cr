require "json"

# Offline binary GLB (glTF 2.0) and binary STL header inspector plus WebGL
# PBR texture GPU VRAM budget estimator.
#
# Maintained by [3D GPT](https://3dgpt.net/).
module MeshBudget
  VERSION = "0.1.0"

  class FormatError < Exception
  end

  record GLBInfo,
    version : UInt32,
    declared_bytes : UInt32,
    actual_bytes : Int32,
    meshes : Int32,
    materials : Int32,
    textures : Int32,
    images : Int32

  record BinarySTLInfo,
    header_text : String,
    triangles : UInt32,
    actual_bytes : Int32

  # Parses a binary GLB (glTF 2.0) byte slice without decoding full mesh geometry.
  def self.inspect_glb(bytes : Bytes) : GLBInfo
    raise FormatError.new("Buffer too small for GLB header (need >= 20 bytes)") if bytes.size < 20

    magic = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[0, 4])
    raise FormatError.new("Invalid GLB magic header") unless magic == 0x46546C67_u32

    version = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[4, 4])
    raise FormatError.new("Unsupported GLB version: #{version}") unless version == 2_u32

    declared = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[8, 4])
    raise FormatError.new("Truncated GLB buffer") if declared > bytes.size

    chunk_len = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[12, 4])
    chunk_type = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[16, 4])
    if chunk_type != 0x4E4F534A_u32 || (20 + chunk_len.to_i) > bytes.size
      raise FormatError.new("Missing or truncated GLB JSON chunk")
    end

    json_str = String.new(bytes[20, chunk_len.to_i])
    doc = JSON.parse(json_str)

    GLBInfo.new(
      version: version,
      declared_bytes: declared,
      actual_bytes: bytes.size,
      meshes: doc["meshes"]?.try(&.as_a?.try(&.size)) || 0,
      materials: doc["materials"]?.try(&.as_a?.try(&.size)) || 0,
      textures: doc["textures"]?.try(&.as_a?.try(&.size)) || 0,
      images: doc["images"]?.try(&.as_a?.try(&.size)) || 0
    )
  end

  # Validates a binary STL byte slice (80-byte header + UInt32 triangle count + 50 bytes/triangle).
  def self.inspect_binary_stl(bytes : Bytes) : BinarySTLInfo
    raise FormatError.new("Buffer too small for binary STL (need >= 84 bytes)") if bytes.size < 84

    triangles = IO::ByteFormat::LittleEndian.decode(UInt32, bytes[80, 4])
    expected = 84 + triangles.to_i * 50
    unless bytes.size == expected
      raise FormatError.new("Invalid binary STL size: expected #{expected}, got #{bytes.size}")
    end

    header_text = String.new(bytes[0, 80]).rstrip('\0').strip
    BinarySTLInfo.new(header_text: header_text, triangles: triangles, actual_bytes: bytes.size)
  end

  # Estimates GPU VRAM usage in MB for a PBR texture set.
  def self.estimate_vram_mb(resolution_px : Int32, map_count : Int32, bytes_per_pixel : Float64 = 4.0, include_mipmaps : Bool = true) : Float64
    raise ArgumentError.new("Invalid resolution or map count") if resolution_px <= 0 || map_count < 0 || bytes_per_pixel <= 0.0

    mip_factor = include_mipmaps ? (4.0 / 3.0) : 1.0
    total_bytes = resolution_px.to_f64 * resolution_px.to_f64 * bytes_per_pixel * map_count.to_f64 * mip_factor
    (total_bytes / (1024.0 * 1024.0)).round(2)
  end
end
