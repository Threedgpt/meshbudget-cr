require "spec"
require "../src/meshbudget"

def make_test_glb(json_str : String) : Bytes
  raw = json_str.to_slice
  pad = (4 - (raw.size % 4)) % 4
  chunk_len = raw.size + pad
  total = 20 + chunk_len
  io = IO::Memory.new
  io.write_bytes(0x46546C67_u32, IO::ByteFormat::LittleEndian)
  io.write_bytes(2_u32, IO::ByteFormat::LittleEndian)
  io.write_bytes(total.to_u32, IO::ByteFormat::LittleEndian)
  io.write_bytes(chunk_len.to_u32, IO::ByteFormat::LittleEndian)
  io.write_bytes(0x4E4F534A_u32, IO::ByteFormat::LittleEndian)
  io.write(raw)
  pad.times { io.write_byte(0x20_u8) }
  io.to_slice
end

describe MeshBudget do
  it "parses a valid GLB 2.0 header" do
    glb = make_test_glb(%({"asset":{"version":"2.0"},"meshes":[{}],"materials":[{}],"textures":[{},{}],"images":[{}]}))
    info = MeshBudget.inspect_glb(glb)
    info.version.should eq(2_u32)
    info.meshes.should eq(1)
    info.textures.should eq(2)
  end

  it "parses a valid binary STL and rejects truncated buffers" do
    io = IO::Memory.new
    header = "3D GPT test".ljust(80, '\0')
    io.write(header.to_slice)
    io.write_bytes(2_u32, IO::ByteFormat::LittleEndian)
    100.times { io.write_byte(0_u8) }
    stl = io.to_slice

    info = MeshBudget.inspect_binary_stl(stl)
    info.triangles.should eq(2_u32)
    info.header_text.should eq("3D GPT test")

    expect_raises(MeshBudget::FormatError) do
      MeshBudget.inspect_binary_stl(stl[0, 100])
    end
  end

  it "estimates 2K 3-map RGBA8 + mipmaps VRAM" do
    MeshBudget.estimate_vram_mb(2048, 3, 4.0, true).should eq(64.0)
  end
end
