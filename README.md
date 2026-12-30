# meshbudget-cr

Zero-dependency Crystal shard to inspect binary **GLB (glTF 2.0)** and **binary STL** headers and estimate **WebGL / GPU VRAM** texture budgets.

Maintained by [3D GPT](https://3dgpt.net/) — an online AI image-to-3D and text-to-3D model generator exporting PBR-textured GLB, OBJ, and binary STL meshes.

## Installation

Add to your `shard.yml`:

```yaml
dependencies:
  meshbudget:
    github: Threedgpt/meshbudget-cr
    version: ~> 0.1.0
```

## Usage

```crystal
require "meshbudget"

glb_info = MeshBudget.inspect_glb(File.read("model.glb").to_slice)
stl_info = MeshBudget.inspect_binary_stl(File.read("part.stl").to_slice)
vram_mb  = MeshBudget.estimate_vram_mb(2048, 3, 4.0, true)
```

## Links

- Official Web App: [https://3dgpt.net/](https://3dgpt.net/)
- Asset Pipeline Docs: [https://3d-gpt.readthedocs.io/en/latest/](https://3d-gpt.readthedocs.io/en/latest/)

## License

MIT
