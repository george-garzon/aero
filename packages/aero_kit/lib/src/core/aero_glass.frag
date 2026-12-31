#version 460 core
// Aero liquid glass: the lens behind AeroGlassQuality.liquid.
//
// Up to eight rounded rectangles are joined into one shape. The middle of the
// shape is flat. Its rim is a quarter circle, and there the backdrop is sampled
// from further inside, so it folds the way it does in the edge of thick glass.
// The backdrop's lightness is then pulled into a narrow range so text stays
// readable, and the edge gets a hairline and a highlight above and below.
//
// This shader is Aero's own. Its look is modelled on liquid_glass_widgets
// (Copyright (c) 2024-2026 Sebastian Degenaar, MIT), whose measurements of the
// iOS material set the fold, the face tones and the rim here, and which grew out
// of liquid_glass_renderer (Copyright 2025 Tim Lehmann for whynotmake.it).
//
// Part of the Aero core. Declare it under `flutter: shaders:` in pubspec.yaml.

#include <flutter/runtime_effect.glsl>

precision highp float;

const int kShapes = 8;

uniform vec2 uSize;        // Set by the engine: the backdrop's size in pixels.
uniform vec2 uOrigin;      // The surface's origin, in backdrop pixels.
uniform vec4 uToLocal;     // Backdrop pixels to logical pixels, column by column.
uniform vec4 uToBackdrop;  // And back.
uniform vec4 uFace;        // Black point, white point, ceiling, chroma.
uniform vec4 uTint;        // Colour and opacity over the face.
uniform vec4 uRim;         // Rim width, highlight, hairline, hairline at the ends.
uniform vec4 uJoin;        // Shape count, merge distance, light from below, own edge.
uniform vec2 uBend;        // Reach of the fold in rim widths, light passing straight.
uniform vec4 uRect[kShapes];   // Centre and half size.
uniform vec4 uRadii[kShapes];  // Top left, top right, bottom right, bottom left.

uniform sampler2D uBackdrop;

out vec4 fragColor;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

float box(vec2 p, vec4 rect, vec4 radii) {
  p -= rect.xy;
  float r = p.y < 0.0 ? (p.x < 0.0 ? radii.x : radii.y) : (p.x < 0.0 ? radii.w : radii.z);
  vec2 q = abs(p) - rect.zw + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

// Distance to the joined shape: negative inside.
float shape(vec2 p) {
  float d = box(p, uRect[0], uRadii[0]);
  for (int i = 1; i < kShapes; i++) {
    if (float(i) >= uJoin.x) break;
    float e = box(p, uRect[i], uRadii[i]);
    float h = max(uJoin.y - abs(d - e), 0.0) / max(uJoin.y, 0.001);
    d = min(d, e) - 0.25 * h * h * uJoin.y;
  }
  return d;
}

vec4 sampleBackdrop(vec2 px) {
  vec2 uv = clamp(px, vec2(0.5), uSize - 0.5) / uSize;
// Before Flutter 3.46, OpenGL ES stored the backdrop upside down.
#if defined(IMPELLER_TARGET_OPENGLES) && !defined(IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED)
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv);
}

vec3 backdrop(vec2 px) {
  vec4 c = sampleBackdrop(px);
  return c.a > 0.001 ? c.rgb / c.a : c.rgb;
}

vec2 toBackdrop(vec2 v) {
  return uToBackdrop.xy * v.x + uToBackdrop.zw * v.y;
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 o = px - uOrigin;
  vec2 p = uToLocal.xy * o.x + uToLocal.zw * o.y;
  // No shapes: a soft edge. The blurred page fades in along a line, so a sharp
  // page turns into it without a seam.
  if (uJoin.x < 0.5) {
    vec2 along = uRect[0].zw - uRect[0].xy;
    float at = clamp(dot(p - uRect[0].xy, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
    vec4 c = sampleBackdrop(px);
    float a = at * at * (3.0 - 2.0 * at) * uJoin.y * clamp(c.a * 2.5, 0.0, 1.0);
    fragColor = vec4(c.rgb / max(c.a, 0.001) * a, a);
    return;
  }

  float d = shape(p);
  float pixel = length(uToLocal.xy);
  float coverage = uJoin.w > 0.5 ? clamp(0.5 - d / pixel, 0.0, 1.0) : 1.0;
  if (coverage <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  float depth = max(-d, 0.0);
  float t = clamp(1.0 - depth / uRim.x, 0.0, 1.0);
  vec2 n = vec2(0.0);
  vec3 color;
  if (t > 0.0) {
    const float e = 0.5;
    n = vec2(shape(p + vec2(e, 0.0)) - shape(p - vec2(e, 0.0)),
             shape(p + vec2(0.0, e)) - shape(p - vec2(0.0, e)));
    n /= max(length(n), 0.0001);
    // The fold: identity where the rim begins, furthest at the edge.
    float bend = uBend.x * uRim.x * (1.0 - sqrt(max(0.0, 1.0 - t * t)));
    // Some of the light comes straight through, so what touches the edge from
    // outside carries on into the glass.
    color = mix(backdrop(px + toBackdrop(-n * bend)), backdrop(px), uBend.y * t);
    // The last point of the edge also catches what lies further out.
    float lip = 1.25 * uBend.y * clamp(1.0 - depth / 1.25, 0.0, 1.0);
    if (lip > 0.0) color = mix(color, backdrop(px + toBackdrop(n * 12.0)), lip);
  } else {
    color = backdrop(px);
  }

  float light = clamp(dot(color, kLuma), 0.0, 1.0);
  float level = min(mix(uFace.x, uFace.y, light), uFace.z);
  color = clamp(vec3(level) + (color - vec3(light)) * uFace.w, 0.0, 1.0);
  color = mix(color, uTint.rgb, uTint.a);

  if (t > 0.0) {
    float up = uJoin.z > 0.5 ? n.y : -n.y;
    float lobe = up > 0.0 ? up * up * up : -0.85 * up * up * up;
    float inset = max(depth - 0.7, 0.0);
    float shine = lobe * (0.25 * exp(-inset / 0.55) + 0.05 * exp(-inset / 2.7));
    color += uRim.y * shine * pow(clamp(1.0 - dot(color, kLuma), 0.02, 1.0), 0.3);

    // The hairline has no body: it is the page itself, a little darker.
    float hair = clamp((0.5 + 0.5 * pixel - depth) / pixel, 0.0, 1.0);
    float shade = uRim.z * mix(uRim.w, 1.0, 1.0 - n.y * n.y);
    if (hair > 0.0) color = mix(color, max(backdrop(px) - shade, 0.0), hair * 0.85);
  }

  // Inside a fading layer, or over a native view, there is no backdrop to read.
  // Fall back to a plain frosted tone rather than black.
  // The edge of the page is only partly there once blurred, which still counts.
  float seen = clamp(sampleBackdrop(px).a * 2.5, 0.0, 1.0);
  vec3 plain = mix(vec3(mix(uFace.x, uFace.z, 0.7)), uTint.rgb, uTint.a);
  fragColor = mix(vec4(plain, 1.0) * 0.8, vec4(clamp(color, 0.0, 1.0), 1.0), seen) * coverage;
}
