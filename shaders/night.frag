#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

// Paints the sky, the beam and the sea. Positions are scene positions.
uniform vec2 uScreenSize;
uniform vec2 uSceneOrigin;
uniform float uSceneScale;
uniform float uSeconds;
uniform vec2 uLamp;
uniform float uHorizon;
uniform float uShore;         // waterline of the island, below the horizon
uniform vec2 uBeam;          // angle, strength
uniform vec2 uSkySize;
uniform vec4 uBurst;         // x, y, strength, unused
uniform vec4 uBurstColor;
uniform vec4 uLights[6];     // x, waterline, strength, width
uniform sampler2D uSky;

out vec4 fragColor;

const vec3 kLampColor = vec3(1.0, 0.78, 0.42);

// pow() is undefined for a negative base, so squares are multiplied out.
float squared(float x) { return x * x; }

// Small factors keep it stable: phone chips round large products differently,
// and then neighbouring noise cells no longer meet.
float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 cell = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
             mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float swell(vec2 p) {
  float t = uSeconds;
  // Each layer is turned, so that the noise grid does not show as blocks.
  vec2 turned = mat2(0.97, 0.24, -0.24, 0.97) * p;
  vec2 turnedBack = mat2(0.98, -0.20, 0.20, 0.98) * p;
  return 0.50 * noise(turnedBack + vec2(t * 0.35, t * 0.5))
       + 0.32 * noise(turned * 2.1 + vec2(-t * 0.55, t * 0.7))
       + 0.18 * noise(turnedBack * 4.6 + vec2(t * 0.8, t * 1.2));
}

vec3 skyAt(vec2 screen, float horizonY) {
  float cover = max(uScreenSize.x / uSkySize.x, horizonY / uSkySize.y);
  vec2 uv = vec2((screen.x - uScreenSize.x * 0.5) / (uSkySize.x * cover) + 0.5,
                 1.0 - (horizonY - screen.y) / (uSkySize.y * cover));
  return texture(uSky, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
}

vec3 twinkling(vec3 color, vec2 screen) {
  float star = smoothstep(0.62, 0.95, min(color.g, color.b));
  float shimmer = noise(screen / 9.0 + vec2(uSeconds * 0.9, -uSeconds * 0.6));
  return color * (1.0 + star * (shimmer - 0.5) * 1.3);
}

vec3 beamLight(vec2 p) {
  vec2 fromLamp = p - uLamp;
  float distance = length(fromLamp);
  vec2 direction = vec2(cos(uBeam.x), sin(uBeam.x));
  float along = dot(fromLamp, direction);
  float across = dot(fromLamp, vec2(-direction.y, direction.x));
  float halfWidth = 5.0 + max(along, 0.0) * 0.17;
  float profile = exp(-2.4 * squared(across / halfWidth));
  float core = exp(-9.0 * squared(across / halfWidth));
  float haze = 0.62 + 0.76 * noise(p * 0.017 + vec2(-uSeconds * 0.10, uSeconds * 0.05))
                    * noise(p * 0.043 + vec2(uSeconds * 0.07, 0.0)) * 1.6;
  float reach = smoothstep(0.0, 14.0, along) * exp(-max(along, 0.0) / 300.0);
  float beam = (0.36 * profile + 0.22 * core) * haze * reach;
  float halo = 0.55 * exp(-distance / 15.0) + 0.16 * exp(-distance / 58.0);
  return kLampColor * uBeam.y * (beam + halo);
}

vec3 burstLight(vec2 p) {
  float distance = length(p - uBurst.xy);
  return uBurstColor.rgb * uBurst.z * (0.30 * exp(-distance / 70.0) + 0.10 * exp(-distance / 220.0));
}

// A column of light that the waves break into glints.
float reflection(vec2 p, float lightX, float waterline, float width, float slope, float glint) {
  float below = p.y - waterline;
  if (below < 0.0) return 0.0;
  float spread = width * (0.35 + below * 0.030) + 1.0;
  float offset = p.x - lightX + slope * (6.0 + below * 1.1);
  float column = exp(-squared(offset / spread));
  return column * (0.22 + 1.5 * glint) * exp(-below / (40.0 + width * 4.0));
}

vec3 seaAt(vec2 p, float horizonY) {
  float below = p.y - uHorizon;
  float perspective = 420.0 / (below + 40.0);
  vec2 water = vec2((p.x - uLamp.x) * perspective * 0.020, perspective * 5.5);
  float detail = smoothstep(0.5, 9.0, below);
  float height = swell(water);
  float slope = (swell(water + vec2(0.18, 0.0)) - height) * 5.0 * detail;
  float facing = (swell(water + vec2(0.0, 0.22)) - height) * 5.0 * detail;
  float glint = mix(0.42, smoothstep(0.50, 0.72, height + 0.25 * facing), detail);

  vec2 mirrored = vec2(p.x + slope * 16.0, uHorizon - 4.0 - below * 1.9 - abs(facing) * 34.0);
  vec3 mirroredSky = skyAt(mirrored * uSceneScale + uSceneOrigin, horizonY);
  float nearness = clamp(below / 170.0, 0.0, 1.0);
  vec3 deep = mix(vec3(0.060, 0.115, 0.215), vec3(0.010, 0.024, 0.060), pow(nearness, 0.65));
  vec3 color = mix(deep, mirroredSky, mix(0.62, 0.20, nearness));
  color += vec3(0.16, 0.24, 0.38) * max(facing, 0.0) * mix(0.30, 0.55, nearness);
  color *= 0.86 + 0.34 * height;

  float belowShore = max(p.y - uShore, 0.0);
  float islandShade = exp(-squared(squared((p.x - uLamp.x) / 82.0))) * exp(-belowShore / 17.0);
  color *= 1.0 - 0.62 * islandShade;

  float lean = cos(uBeam.x) * belowShore * 0.85;
  color += kLampColor * uBeam.y * 0.95 * reflection(p, uLamp.x + lean, uShore + 3.0, 13.0, slope, glint);
  for (int i = 0; i < 6; i++) {
    vec4 light = uLights[i];
    color += kLampColor * light.z * reflection(p, light.x, light.y, light.w, slope, glint);
  }
  color += uBurstColor.rgb * uBurst.z * 0.75 * reflection(p, uBurst.x, uHorizon, 26.0, slope, glint);
  color += vec3(0.22, 0.32, 0.46) * exp(-below / 1.6) * 0.45;
  return color;
}

void main() {
  vec2 screen = FlutterFragCoord().xy;
  vec2 p = (screen - uSceneOrigin) / uSceneScale;
  float horizonY = uHorizon * uSceneScale + uSceneOrigin.y;

  vec3 color;
  if (p.y < uHorizon) {
    color = twinkling(skyAt(screen, horizonY), screen) + beamLight(p) + burstLight(p);
  } else {
    color = seaAt(p, horizonY);
  }
  vec2 centred = screen / uScreenSize - 0.5;
  color *= 1.0 - 0.38 * dot(centred, centred);
  color += (hash(screen + fract(uSeconds)) - 0.5) / 170.0;
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
