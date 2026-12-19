// Night sky of the cursed village: moon halo, twinkling stars and
// slowly drifting mist. Drawn once per frame behind every screen.
#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
// 0 = calm night, 1 = thick mist (e.g. while a card is revealed).
uniform float uDensity;

out vec4 fragColor;

const vec3 NIGHT = vec3(0.024, 0.043, 0.086);   // #060B16
const vec3 DUSK = vec3(0.043, 0.063, 0.125);    // #0B1020
const vec3 HALO = vec3(0.102, 0.141, 0.251);    // #1A2440
const vec3 MIST = vec3(0.36, 0.42, 0.58);

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
    mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
    u.y);
}

float fbm(vec2 p) {
  float value = 0.0;
  float amplitude = 0.5;
  for (int i = 0; i < 5; i++) {
    value += amplitude * noise(p);
    p = p * 2.03 + vec2(1.7, 9.2);
    amplitude *= 0.5;
  }
  return value;
}

float stars(vec2 uv, float aspect) {
  vec2 grid = uv * vec2(aspect, 1.0) * 70.0;
  vec2 cell = floor(grid);
  float seed = hash(cell);
  if (seed < 0.965) return 0.0;
  vec2 center = vec2(hash(cell + 3.1), hash(cell + 7.7));
  float d = length(fract(grid) - center);
  float twinkle = 0.55 + 0.45 * sin(uTime * (1.0 + seed * 3.0) + seed * 40.0);
  return smoothstep(0.09, 0.0, d) * twinkle;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float aspect = uSize.x / uSize.y;

  // Base: halo at the top fading into deep night.
  vec2 haloPos = vec2(0.5, -0.05);
  float haloDist = length((uv - haloPos) * vec2(aspect * 0.9, 1.0));
  vec3 color = mix(HALO, DUSK, smoothstep(0.0, 0.55, haloDist));
  color = mix(color, NIGHT, smoothstep(0.45, 1.25, haloDist));

  // Stars, hidden by the mist near the ground.
  color += vec3(0.95, 0.9, 0.78) * stars(uv, aspect) * (1.0 - uv.y) * 0.9;

  // Two layers of mist moving at different speeds (parallax).
  vec2 p = uv * vec2(aspect, 1.0) * 2.2;
  float far = fbm(p + vec2(uTime * 0.018, uTime * 0.006));
  float near = fbm(p * 1.7 - vec2(uTime * 0.035, -uTime * 0.01) + far);
  float groundMask = smoothstep(0.15, 1.0, uv.y);
  float mist = (far * 0.55 + near * 0.6) * groundMask;
  float density = mix(0.22, 0.42, uDensity);
  color = mix(color, MIST, smoothstep(0.35, 1.0, mist) * density);

  // Vignette.
  vec2 v = uv - 0.5;
  color *= 1.0 - dot(v, v) * 0.9;

  // Dithering avoids banding in the dark gradients.
  color += (hash(FlutterFragCoord().xy + fract(uTime)) - 0.5) / 255.0;

  fragColor = vec4(color, 1.0);
}
