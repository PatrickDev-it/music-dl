#version 460 core
#include <flutter/runtime_effect.glsl>

// The engine binds the backdrop and its texture size.
uniform vec2 uTextureSize;
uniform vec4 uRect;
uniform float uRadius;
uniform float uDevicePixelRatio;
uniform sampler2D uBackdrop;
out vec4 fragColor;

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  vec2 halfSize = uRect.zw * 0.5;
  float radius = min(uRadius, min(halfSize.x, halfSize.y));
  vec2 p = pixel - (uRect.xy + halfSize);
  vec2 q = abs(p) - halfSize + radius;
  vec2 corner = max(q, vec2(0.0));
  float distance = length(corner) + min(max(q.x, q.y), 0.0) - radius;
  vec2 normal;
  if (length(corner) > 0.001) {
    normal = normalize(corner) * sign(p);
  } else {
    normal = q.x > q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
  }
  // A restrained bevel bends the background near the edge, not the labels.
  float bevel = 12.0 * uDevicePixelRatio;
  float strength = 2.5 * uDevicePixelRatio;
  float edge = 1.0 - smoothstep(0.0, bevel, max(-distance, 0.0));
  vec2 uv = (pixel - normal * edge * strength) / uTextureSize;
  uv = clamp(uv, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  // This Flutter version uses nearest sampling for filter inputs. Interpolate
  // displaced samples to avoid jagged refraction along high-contrast edges.
  if (edge < 0.001) {
    fragColor = texture(uBackdrop, uv);
  } else {
    vec2 texel = uv * uTextureSize - 0.5;
    vec2 base = floor(texel);
    vec2 f = fract(texel);
    vec2 invSize = 1.0 / uTextureSize;
    vec4 a = texture(uBackdrop, (base + vec2(0.5, 0.5)) * invSize);
    vec4 b = texture(uBackdrop, (base + vec2(1.5, 0.5)) * invSize);
    vec4 c = texture(uBackdrop, (base + vec2(0.5, 1.5)) * invSize);
    vec4 d = texture(uBackdrop, (base + vec2(1.5, 1.5)) * invSize);
    fragColor = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
  }
}
