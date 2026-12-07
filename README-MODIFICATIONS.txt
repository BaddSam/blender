===============================================================================
MODIFIED VERSION NOTICE (GNU GPLv3 Section 5(a) / GPLv2 Section 2(a))
===============================================================================

This binary distribution is a MODIFIED, UNOFFICIAL, EXPERIMENTAL version of
Blender — "Blender 5.4.0 Alpha (NPR Port)" — last modified on 2026-12-07.

It is NOT affiliated with, endorsed by, or maintained by the Blender Foundation
or the upstream bb-yi/blender author.

Please do NOT report bugs from this build to blender.org or bb-yi/blender.
Report issues specific to this 5.4 port at:
  https://github.com/BaddSam/blender/issues

-------------------------------------------------------------------------------
1. Upstream Sources & Lineage
-------------------------------------------------------------------------------
- Upstream Blender 5.4 Base:
    https://github.com/blender/blender
    Commit: 2c94f41737bf3ff16f6394531acf0f08b454b936 (Blender 5.4.0 Alpha)
- Upstream Blender NPR Port Source:
    https://github.com/bb-yi/blender
    Commit: a72806521b510b99f081eadfc662c39a0393f682 (5.3.1-NPR)
    Documentation: https://bb-yi.github.io/blender/

-------------------------------------------------------------------------------
2. Summary of Modifications (2026-12-07)
-------------------------------------------------------------------------------
- Ported bb-yi/blender 5.3.1-NPR onto upstream Blender 5.4.0 Alpha (resolved
  88 three-way merge conflicts / 168 hunks across EEVEE, GPU, RNA, Nodes, DNA,
  and BKE).
- Extended Blender 5.4 BsdfClosure with ClosureNPRDirect while preserving
  Blender 5.4 OpenPBR, OREN_NAYAR, and SHEEN closures.
- Resolved legacy node ID 726 collision by keeping upstream 5.4
  SH_NODE_BSDF_OPEN_PBR = 726 and remapping SH_NODE_FOREACH_LIGHT_INPUT = 827
  (preserving 5.3.1-NPR .blend backward compatibility via node idname).
- Adapted 5.4 nodetree_displacement_vert, draw::Batch, MutableCStr,
  rna_nodes_shader.cc, templatized node_{free,copy}_standard_storage<T>, and
  shader_nodes_inline.cc (ignored socket & 5.4 node_tree_zones compatibility).
- Tagged version string as "5.4.0 Alpha (NPR Port)" to distinguish this build
  from official Blender 5.4.0 Alpha.

AI Collaboration Disclosure:
  Conflict resolution, 5.4 API/shader adaptations, and regression triage were
  performed with AI coding assistant collaboration and verified through full
  compilation, GPU rendering, and automated NPR regression tests, without full
  line-by-line manual human code review.

-------------------------------------------------------------------------------
3. License & Corresponding Source Code
-------------------------------------------------------------------------------
This software is licensed under the GNU General Public License (GPL-2.0-or-later
/ GPL-3.0). Full license texts are included in the "license/" directory of this
package.

No proprietary SDKs or binaries (such as NVIDIA DLSS5 runtime) are bundled.

Complete corresponding source code is publicly available at:
  https://github.com/BaddSam/blender/tree/npr-port/full-2c94f417
  https://github.com/BaddSam/blender/releases
