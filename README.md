<!--
Keep this document short & concise,
linking to external resources instead of including content in-line.
See 'release/text/readme.html' for the end user read-me.
-->

Blender
=======

Blender is the free and open source 3D creation suite.
It supports the entirety of the 3D pipeline—modeling, rigging, animation, simulation, rendering, compositing,
motion tracking and video editing.

![Blender screenshot](https://code.blender.org/wp-content/uploads/2018/12/springrg.jpg "Blender screenshot")

Blender NPR Port — Unofficial Experimental 5.4 Port
---------------------------------------------------

> **Unofficial / Experimental Notice (非官方实验性移植声明)**
>
> This branch (`npr-port/full-2c94f417`, updated 2026-12-07) is an **unofficial, personal experimental port** of [bb-yi/blender](https://github.com/bb-yi/blender) (Blender NPR Port 5.3.1) onto upstream **Blender 5.4.0 Alpha**.
> It is **not** affiliated with, endorsed by, or maintained by the Blender Foundation or `bb-yi`.
>
> - **Please do not report issues from this 5.4 port to Blender or `bb-yi/blender`.** Use this fork repository instead.
> - **Back up your `.blend` files** before testing; do not use this alpha build for critical production work.
> - **AI Collaboration Disclosure (AI 协作透明披露)**: The 3-way merge conflict resolution (88 files / 168 hunks), Blender 5.4 API/shader adaptations, and regression triage were performed with AI coding assistant collaboration, verified via full compilation, real GPU rendering, and automated NPR regression tests, **without full line-by-line manual human code review**.

### Upstream Lineage / 上游来源

- **Upstream Blender 5.4 Base**: [blender/blender](https://github.com/blender/blender) @ `2c94f41737bf3ff16f6394531acf0f08b454b936` (Blender 5.4.0 Alpha)
- **Upstream NPR Port**: [bb-yi/blender](https://github.com/bb-yi/blender) @ `a72806521b510b99f081eadfc662c39a0393f682` (5.3.1-NPR, branched from 5.3 base `d76c863a8a2d`)
- **Upstream NPR Documentation**: [bb-yi.github.io/blender](https://bb-yi.github.io/blender/)

### Key 5.4 Adaptations / 核心 5.4 适配要点

- **EEVEE BSDF + NPR Coexistence**: Extended 5.4's `BsdfClosure` with `ClosureNPRDirect` while preserving 5.4 `OpenPBR`, `OREN_NAYAR`, and `SHEEN`.
- **Legacy Node ID `726` Collision**: Kept upstream 5.4 `SH_NODE_BSDF_OPEN_PBR = 726` and remapped `SH_NODE_FOREACH_LIGHT_INPUT` to `827` (verified backward-compatible loading of `5.3.1-NPR` `.blend` files via `idname`).
- **5.4 API & Shader Migrations**: Adapted `nodetree_displacement_vert`, `draw::Batch *`, `MutableCStr`, `BLI_file_read_*_as_mem`, `rna_nodes_shader.cc`, templatized `node_{free,copy}_standard_storage<T>`, and `shader_nodes_inline.cc` (repeat-zone ignored socket & standalone `NodeClosureOutput` GLSL samplers under 5.4 `node_tree_zones`).

### Verified Scope & Known Limitations / 实测范围与已知限制

- **Tested environment**: Linux x86_64 (Clang 18.1.3 + LLD), AMD Radeon 8060S (Mesa RADV Vulkan 1.4 & OpenGL).
- **Render parity**: Vulkan 512×288 EEVEE 32 spp matches upstream `5.3.1-NPR` at **99.997%** (`max_diff = 1`, `4 / 147,456` px); Blender 5.4 `OpenPBR` renders cleanly alongside NPR nodes (`PrincipledNPR`, `OutlineControl`, `ForeachLight`, `OKLabColorRamp`, `TexHexagon`).
- **Automated NPR regression tests**:
  - Vulkan (39 cross-subsystem tests): **36 / 39 PASS**, 0 porting regressions (`test_outline_controls` 1/13 subtest fails identically on upstream `5.3.1-NPR` under RADV; `test_principled_npr_v1` needs an external template `.blend`; `ownership_versioning` hits 5.4's subversion reset to `504.13`).
  - OpenGL (8-test core subset): **8 / 8 PASS**.
- **Not yet verified**: Windows / macOS builds, NVIDIA / Intel GPUs, full ~168-test viewport suite, heavy production scenes, and full audit of `503.xx` subversion gates in `versioning_500~530.cc`.
- **GPL Compliance**: No proprietary SDKs or binaries (such as NVIDIA DLSS5 runtime) are bundled; all original copyright notices and GNU GPL licenses are preserved.

Project Pages
-------------

- [Main Website](https://www.blender.org)
- [Reference Manual](https://docs.blender.org/manual/en/latest/index.html)
- [User Community](https://www.blender.org/community/)

Development
-----------

- [Build Instructions](https://developer.blender.org/docs/handbook/building_blender/)
- [Code Review & Bug Tracker](https://projects.blender.org)
- [Developer Forum](https://devtalk.blender.org)
- [Developer Documentation](https://developer.blender.org/docs/)


License
-------

Blender as a whole is licensed under the GNU General Public License, Version 3.
Individual files may have a different but compatible license.

See [blender.org/about/license](https://www.blender.org/about/license) for details.
