#version 460 core
// Gentle, seamless motion for a still scene. Every movement repeats a whole
// number of times per loop, so the end joins the start without a jump.
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform float uPhase;  // 0 to 1 over one loop
uniform vec4 uView;    // part of the scene on screen: left, top, width, height
uniform vec4 uPicture; // part of the scene in the picture
uniform float uAir;    // 0 mist, 1 light, 2 stars
uniform sampler2D uImage;
uniform sampler2D uMask; // red: rippling water, green: falling water, blue: air

out vec4 color;

const float TAU = 6.2831853;

float hash(vec2 p) {
  p = fract(p * vec2(0.1031, 0.1030));
  p += dot(p, p.yx + 33.33);
  return fract((p.x + p.y) * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
  return noise(p) * 0.6 + noise(p * 2.1 + 5.0) * 0.4;
}

// Noise that repeats after [turn] steps down, so whole turns join up.
float loopNoise(vec2 p, float turn) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float top = mod(i.y, turn), low = mod(i.y + 1.0, turn);
  return mix(mix(hash(vec2(i.x, top)), hash(vec2(i.x + 1.0, top)), f.x), mix(hash(vec2(i.x, low)), hash(vec2(i.x + 1.0, low)), f.x), f.y);
}

// The way the water falls in the waterfall scene. Falling speeds up, so places
// are measured by the time since the lip: the root of the height fallen. Three
// lines were traced in the picture: the thin stream and both sides of the main one.
const float LIP = 0.09;

float flowX(float lane, float fell) {
  float thin = 0.295 + 0.09 * fell, left = 0.37 + 0.27 * fell, right = 0.56 + 0.21 * fell;
  return lane < 1.0 ? mix(thin, left, lane) : mix(left, right, lane - 1.0);
}

float laneAt(float x, float fell) {
  float thin = 0.295 + 0.09 * fell, left = 0.37 + 0.27 * fell, right = 0.56 + 0.21 * fell;
  return x < left ? (x - thin) / (left - thin) : 1.0 + (x - left) / (right - left);
}

vec3 scene(vec2 p) {
  return texture(uImage, clamp((p - uPicture.xy) / uPicture.zw, 0.001, 0.999)).rgb;
}

void main() {
  vec2 p = uView.xy + FlutterFragCoord().xy / uSize * uView.zw;
  vec3 mask = texture(uMask, p).rgb;
  float t = uPhase * TAU;

  // Water: small waves, slower and wider towards the viewer.
  float depth = 260.0 - 150.0 * p.y;
  float wave = sin(p.y * depth + 9.0 * t + 2.0 * sin(p.x * 11.0 + 2.0 * t));
  float cross_ = sin(p.y * depth * 0.6 - 6.0 * t + p.x * 23.0);
  vec2 q = p + mask.r * vec2(0.0042 * wave + 0.0024 * cross_, 0.0010 * cross_);
  vec3 c = scene(q);
  c *= 1.0 + 0.07 * mask.r * wave * cross_;

  // Falling water. The photo gives its shape and light, smoothed along the
  // flow; the strands that fall through it are drawn here.
  if (mask.g > 0.01) {
    float fell = sqrt(max(p.y - LIP, 0.0001));
    float lane = laneAt(p.x, fell);
    float whole = 1.0 - smoothstep(0.46, 0.575, p.y); // it lands in foam
    vec3 body = vec3(0.0);
    for (int i = -3; i <= 3; i++) {
      float f = fell * (1.0 + float(i) * 0.028 * whole);
      body += scene(vec2(flowX(lane, f), LIP + f * f));
    }
    body /= 7.0;
    // Strands wander sideways and break up while they fall.
    float sway = lane + 0.16 * (loopNoise(vec2(lane * 4.0, fell * 7.0 - uPhase * 63.0), 63.0) - 0.5);
    float clumps = loopNoise(vec2(sway * 7.0, fell * 11.0 - uPhase * 99.0), 99.0);
    float strands = loopNoise(vec2(sway * 19.0 + 7.0, fell * 14.0 - uPhase * 126.0), 126.0);
    float threads = loopNoise(vec2(sway * 47.0 + 3.0, fell * 18.0 - uPhase * 162.0), 162.0);
    float light = clumps * 0.45 + strands * 0.35 + threads * 0.20 - 0.5;
    vec2 boil = vec2(loopNoise(p * vec2(60.0, 90.0) + vec2(0.0, uPhase * 48.0), 48.0), loopNoise(p * vec2(75.0, 70.0) + vec2(9.0, uPhase * 60.0), 60.0)) - 0.5;
    vec3 foam = scene(p + boil * vec2(0.014, 0.012));
    c = mix(c, mix(foam, body, whole) * (1.0 + light * mix(0.35, 1.15, whole)), mask.g);
  }

  if (mask.b > 0.01) {
    if (uAir > 1.5) {
      // Stars: each patch of sky glimmers at its own pace.
      vec2 cell = floor(p * vec2(54.0, 96.0));
      float pace = 3.0 + floor(hash(cell) * 6.0);
      // Only points brighter than the sky around them, not the glow near the horizon.
      vec3 around = scene(p + vec2(0.012, 0.0)) + scene(p - vec2(0.012, 0.0)) + scene(p + vec2(0.0, 0.007)) + scene(p - vec2(0.0, 0.007));
      float star = dot(c - around * 0.25, vec3(0.3, 0.6, 0.1));
      c *= 1.0 + mask.b * smoothstep(0.05, 0.2, star) * 0.55 * sin(pace * t + hash(cell + 7.0) * TAU);
    } else {
      // Mist and light: two drifting layers fade into each other.
      float a = uPhase, b = fract(a + 0.5);
      vec2 drift = uAir > 0.5 ? vec2(0.6, 0.9) : vec2(2.2, 0.15);
      vec2 grain = uAir > 0.5 ? vec2(9.0 * p.x - 5.0 * p.y, 2.0 * p.y) : p * vec2(4.0, 13.0);
      float n = mix(cloud(grain - drift * a), cloud(grain + 17.0 - drift * b), abs(2.0 * a - 1.0));
      n = n * 2.0 - 1.0;
      if (uAir > 0.5) {
        c *= 1.0 + mask.b * 0.55 * n;
      } else {
        c = mix(c, vec3(0.86, 0.89, 0.91), mask.b * 0.42 * clamp(n + 0.25, 0.0, 1.0));
      }
    }
  }
  color = vec4(clamp(c, 0.0, 1.0), 1.0);
}
