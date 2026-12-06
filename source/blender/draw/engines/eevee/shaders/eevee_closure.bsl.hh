/* SPDX-FileCopyrightText: 2023 Blender Authors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later */

#pragma once

#include "eevee_bxdf.bsl.hh"
#include "gpu_shader_codegen_lib.glsl"

LightProbeRay bxdf_lightprobe_ray(
    const UtilityTexture &util_tx, BsdfClosure cl, float3 /*P*/, float3 V, Thickness thickness)
{
  cl.context_amend(V, thickness);
  return cl.lightprobe_ray(util_tx, V, thickness);
}

/* Conservative filtering / ray-cone width: never blur away the narrow anisotropic axis. */
float closure_filter_roughness_get(BsdfClosure cl)
{
  if (closure_is_npr_reflection(cl)) {
    float2 alpha = bxdf_ggx_anisotropic_axes(cl.data.x, cl.data.y);
    return sqrt(min(alpha.x, alpha.y));
  }
  return cl.perceived_roughness();
}

/* Select the estimator by material semantics, not anisotropy amount. Otherwise a tiny nonzero
 * anisotropy would switch log/linear estimators and create a discontinuous reflection brightness.
 * Native BSDFs, including the NPR node's native coat layer, retain their existing filter. */
bool closure_uses_linear_reflection_filter(BsdfClosure cl)
{
  return closure_is_npr_reflection(cl);
}

float closure_anisotropic_similarity(BsdfClosure center, BsdfClosure other)
{
  bool center_anisotropic = closure_is_npr_reflection(center);
  bool other_anisotropic = closure_is_npr_reflection(other);
  if (!center_anisotropic && !other_anisotropic) {
    return 1.0f;
  }
  if (center_anisotropic != other_anisotropic) {
    return 0.0f;
  }
  float alignment = abs(dot(closure_reflection_tangent(center), closure_reflection_tangent(other)));
  float axis_weight = smoothstep(0.9659f, 0.9962f, alignment);
  axis_weight = mix(1.0f, axis_weight, saturate(max(center.data.y, other.data.y)));
  float roughness_weight = saturate(1.0f - abs(center.data.x - other.data.x) * 20.0f);
  float anisotropy_weight = saturate(1.0f - abs(center.data.y - other.data.y) * 10.0f);
  return axis_weight * roughness_weight * anisotropy_weight;
}

/* Compact NPR reflection history metadata: tangent (11+11), roughness (5), anisotropy (5).
 * Zero is reserved for native closures. Tangent rejection vanishes at isotropy, without switching
 * the sampling/filtering estimator. This is metadata, not a random material hash. */
uint closure_anisotropic_history_signature(BsdfClosure cl)
{
  if (!closure_is_npr_reflection(cl)) {
    return 0u;
  }
  uint2 tangent = uint2(floor(saturate(cl.data.zw) * 2047.0f + 0.5f));
  uint roughness = uint(floor(saturate(cl.data.x) * 31.0f + 0.5f));
  uint anisotropy = uint(floor(saturate(cl.data.y) * 31.0f + 0.5f));
  return max(1u, tangent.x | (tangent.y << 11u) | (roughness << 22u) | (anisotropy << 27u));
}

bool closure_anisotropic_history_matches(uint current, uint history)
{
  if (current == 0u || history == 0u) {
    return current == history;
  }
  float3 T_current = closure_tangent_unpack(
      float2(current & 2047u, (current >> 11u) & 2047u) / 2047.0f);
  float3 T_history = closure_tangent_unpack(
      float2(history & 2047u, (history >> 11u) & 2047u) / 2047.0f);
  int roughness_delta = abs(int((current >> 22u) & 31u) - int((history >> 22u) & 31u));
  int anisotropy_delta = abs(int(current >> 27u) - int(history >> 27u));
  float direction_weight = float(max(current >> 27u, history >> 27u)) / 31.0f;
  return (1.0f - abs(dot(T_current, T_history))) * direction_weight < 0.000343f &&
         roughness_delta <= 1 && anisotropy_delta <= 1;
}

LightEvalContext light_eval_context_create(const UtilityTexture &util_tx, BsdfClosure cl, float3 V)
{
  if (cl.type == CLOSURE_NONE_ID) {
    /* Avoid UB and allow shadow pass on emissive surfaces. */
    cl.type = CLOSURE_BSDF_DIFFUSE_ID;
  }
  if (closure_has_transmission(cl.type)) {
    /* Transmission is evaluated in a separate pass. Use a diffuse context with the unflipped
     * normal, as the shadows of all reflection closures use the normal of the first one. */
    cl.type = CLOSURE_BSDF_DIFFUSE_ID;
  }
  LightEvalContext cl_light = cl.light_eval_context(util_tx, V, Thickness::zero());
  cl_light.light_shadowed = float3(0.0f);
  cl_light.light_unshadowed = float3(0.0f);
  cl_light.shadow_N = cl.N;
  cl_light.npr_policy = cl.npr.light_policy;
  return cl_light;
}

LightEvalContext light_eval_context_create_transmission(const UtilityTexture &util_tx,
                                                        BsdfClosure cl,
                                                        float3 V,
                                                        Thickness thickness)
{
  if (cl.type == CLOSURE_NONE_ID) {
    /* Avoid UB and allow shadow pass on emissive surfaces. */
    cl.type = CLOSURE_BSDF_DIFFUSE_ID;
  }
  LightEvalContext cl_light = cl.light_eval_context(util_tx, V, thickness);
  if (cl.type == CLOSURE_BSSRDF_BURLEY_ID) {
    /* If the `thickness / sss_radius` ratio is near 0, this transmission term should converge
     * to a uniform term like the translucent BSDF. But we need to find what to do in other
     * cases. For now, approximate the transmission term as just back-facing. */
    BsdfClosure translucent = {
        .color = cl.color,
        .N = cl.N,
        .type = CLOSURE_BSDF_TRANSLUCENT_ID,
        .data = float4(0.0f),
        .npr = cl.npr,
    };
    cl_light = translucent.light_eval_context(util_tx, V, Thickness::zero());
  }
  cl_light.light_shadowed = float3(0.0f);
  cl_light.light_unshadowed = float3(0.0f);
  cl_light.shadow_N = cl.N;
  cl_light.npr_policy = cl.npr.light_policy;
  return cl_light;
}
