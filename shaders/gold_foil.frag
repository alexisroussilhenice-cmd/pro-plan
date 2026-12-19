// Holographic gold sheen laid over a card. The light band follows the
// card's tilt, like a real foil card turned under a lamp.
#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
// Card tilt, each axis in [-1, 1].
uniform vec2 uTilt;
uniform float uTime;
// 0 = no sheen, 1 = full sheen.
uniform float uIntensity;

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(443.897, 441.423));
  p += dot(p, p.yx + 19.19);
  return fract((p.x + p.y) * p.x);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;

  // Diagonal light band whose position follows the tilt.
  float axis = uv.x * 0.8 + uv.y * 0.6;
  float center = 0.7 + uTilt.x * 0.55 - uTilt.y * 0.35;
  float band = exp(-pow((axis - center) * 4.2, 2.0));
  float glint = exp(-pow((axis - center - 0.16) * 11.0, 2.0)) * 0.5;

  // Warm gold to pale champagne across the band.
  vec3 gold = mix(vec3(0.94, 0.72, 0.35), vec3(1.0, 0.95, 0.82), band);

  // Fine sparkles that shimmer as the card moves.
  vec2 cell = floor(FlutterFragCoord().xy / 3.0);
  float sparkleSeed = hash(cell);
  float sparkle = step(0.985, sparkleSeed)
      * (0.5 + 0.5 * sin(uTime * 4.0 + sparkleSeed * 60.0 + uTilt.x * 9.0));

  float alpha = (band * 0.18 + glint * 0.8 + sparkle * band * 0.9) * uIntensity;
  alpha = clamp(alpha, 0.0, 1.0);

  // Premultiplied output.
  fragColor = vec4(gold * alpha, alpha);
}
