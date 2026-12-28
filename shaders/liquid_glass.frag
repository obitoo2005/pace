#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uHighlightX;
uniform float uDrag;
uniform float uIsDark;

out vec4 fragColor;

// Rounded-rectangle signed distance field (exact capsule when radius = h/2).
float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
  vec2 uv = FlutterFragCoord().xy;
  vec2 halfSize = max(uSize * 0.5, vec2(1.0));
  float radius = min(halfSize.x, halfSize.y);
  vec2 p = uv - halfSize;

  float d = sdRoundedBox(p, halfSize - vec2(0.5), radius - 0.5);
  float alphaMask = 1.0 - smoothstep(-0.75, 0.75, d);
  if (alphaMask <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  vec2 n = p / halfSize;
  float edge = smoothstep(-radius * 0.55, 0.0, d);
  float rim = smoothstep(-2.4, -0.35, d) * (1.0 - smoothstep(-0.35, 0.5, d));

  // Moving liquid caustic light lobe tied to drag/tab position.
  vec2 lightPos = vec2(uHighlightX * 0.48, -0.68);
  float distLight = length((n - lightPos) * vec2(0.85, 1.35));
  float caustic = exp(-distLight * distLight * 3.8);

  // Subtle chromatic edge dispersion (cool sage + warm pearl split).
  float prismShift = clamp(n.x * 0.5 + 0.5, 0.0, 1.0);
  vec3 prismTint = mix(
    vec3(0.76, 0.90, 0.84), // soft sage refraction
    vec3(0.95, 0.90, 0.84), // warm alabaster refraction
    prismShift
  );

  // Base optical tint kept ultra-transparent for crisp legibility.
  float dragBoost = uDrag * 0.10;
  vec3 baseColor = uIsDark > 0.5
      ? mix(vec3(0.92, 0.96, 0.94), prismTint, edge * 0.65)
      : mix(vec3(1.0, 1.0, 1.0), prismTint, edge * 0.45);

  float bodyAlpha = (uIsDark > 0.5 ? 0.08 : 0.19) + edge * (0.08 + dragBoost);
  float topMeniscus = smoothstep(0.15, -0.95, n.y) * (0.14 + 0.08 * uDrag);
  float bottomBounce = smoothstep(0.25, 0.98, n.y) * 0.07;

  float lightAlpha = caustic * (uIsDark > 0.5 ? 0.20 : 0.34)
      + rim * (uIsDark > 0.5 ? 0.40 : 0.72)
      + topMeniscus * (uIsDark > 0.5 ? 0.45 : 0.78)
      + bottomBounce * (uIsDark > 0.5 ? 0.35 : 0.62);

  float outAlpha = clamp((bodyAlpha + lightAlpha) * alphaMask, 0.0, 0.92);
  vec3 col = mix(baseColor, vec3(1.0), clamp(rim * 0.75 + caustic * 0.4, 0.0, 1.0));

  fragColor = vec4(col * outAlpha, outAlpha);
}
