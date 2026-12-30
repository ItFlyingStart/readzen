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
uniform float uWater;  // 0 calm, 1 shore, 2 falls
uniform sampler2D uImage;
uniform sampler2D uMask; // red: rippling water, green: falling water or leaves, blue: air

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

// Where the foam ends on the sand in the beach scene.
float shore(float x) {
  return 0.583 + 0.30 * x - 0.07 * x * x;
}

// Where the light enters the forest.
const vec2 SUN = vec2(0.29, 0.20);

vec3 scene(vec2 p) {
  return texture(uImage, clamp((p - uPicture.xy) / uPicture.zw, 0.001, 0.999)).rgb;
}

void main() {
  vec2 p = uView.xy + FlutterFragCoord().xy / uSize * uView.zw;
  vec3 mask = texture(uMask, p).rgb;
  float t = uPhase * TAU;

  // Water: short waves that come towards the viewer. Far away they are small
  // and slow. At the shore their crests turn to follow the beach.
  vec2 q = p;
  float near = max(p.y - 0.40, 0.0);
  float land = p.y - shore(p.x); // below zero in the sea
  bool sea = uWater > 0.5 && uWater < 1.5;
  if (sea) near = 0.4 * clamp((p.y - 0.445) / (shore(p.x) - 0.445), 0.0, 1.1);
  float size = near + 0.05, row = log(size), side = (p.x - 0.5) / size;
  float pace = sea ? 40.0 : 24.0;
  float swell = loopNoise(vec2(side * 1.3, row * 24.0 - uPhase * pace), pace) - 0.5;
  float ripple = loopNoise(vec2(side * 3.1 + 9.0, row * 55.0 - uPhase * pace * 2.0), pace * 2.0) - 0.5;
  float slant = loopNoise(vec2(side * 2.3 + 40.0, row * 37.0 + side * 3.0 - uPhase * 30.0), 30.0) - 0.5;
  q += mask.r * size * vec2(0.014 * slant + 0.010 * ripple, 0.022 * swell + 0.012 * ripple);

  // The edge of the sea runs up the sand and slides back.
  if (sea) {
    float beat = 4.0 * t + p.x * 1.8;
    float surge = sin(beat + 0.45 * sin(beat)) + 0.35 * sin(3.0 * t - p.x * 4.0);
    q -= vec2(-0.25, 1.0) * 0.011 * surge * smoothstep(-0.11, -0.01, land) * (1.0 - smoothstep(0.0, 0.07, land));
  }

  // Leaves: slow gusts bend whole branches, the tips tremble a little.
  if (uWater < 1.5) {
    float gust = sin(4.0 * t + p.x * 5.0 + p.y * 3.0) + 0.5 * sin(7.0 * t + p.x * 9.0 - p.y * 7.0);
    q += mask.g * vec2(0.0034 * gust + 0.0009 * sin(17.0 * t + p.x * 31.0 + p.y * 23.0), 0.0011 * sin(5.0 * t + p.x * 11.0));
  }
  vec3 c = scene(q);
  c *= 1.0 + mask.r * (0.16 * swell + 0.14 * ripple + 0.08 * slant);

  // Falling water. The photo gives its shape and light, smoothed along the
  // flow; the strands that fall through it are drawn here.
  if (uWater > 1.5 && mask.g > 0.01) {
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
      // Stars: each glimmers in its own rhythm.
      float own = noise(p * vec2(54.0, 96.0)) * 25.0;
      float glimmer = 0.6 * sin(5.0 * t + own) + 0.4 * sin(11.0 * t + own * 1.7);
      // Only points brighter than the sky around them, not the glow near the horizon.
      vec3 around = scene(p + vec2(0.012, 0.0)) + scene(p - vec2(0.012, 0.0)) + scene(p + vec2(0.0, 0.007)) + scene(p - vec2(0.0, 0.007));
      float star = dot(c - around * 0.25, vec3(0.3, 0.6, 0.1));
      c *= 1.0 + mask.b * smoothstep(0.05, 0.2, star) * 0.6 * glimmer;
    } else {
      // Mist and light: two drifting layers take turns, always equally strong.
      float a = uPhase, b = fract(a + 0.5), w = abs(2.0 * a - 1.0);
      float even = 2.0 / sqrt(w * w + (1.0 - w) * (1.0 - w));
      if (uAir > 0.5) {
        // Beams spread from the sun between the trees and brighten in turn.
        vec2 ray = (p - SUN) * vec2(0.5625, 1.0);
        float angle = atan(ray.x, ray.y + 0.06);
        vec2 beam = vec2(angle * 9.0, length(ray) * 1.5);
        float n = mix(cloud(beam + vec2(0.0, -2.6 * a)) - 0.5, cloud(beam + vec2(31.0, 17.0 - 2.6 * b)) - 0.5, w) * even;
        c *= 1.0 + mask.b * 0.5 * n;
        // Dust floats through the light.
        for (int i = 0; i < 2; i++) {
          vec2 field = p * vec2(11.0, 19.5) * (1.0 + 0.6 * float(i)) + float(i) * 13.0;
          vec2 cell = floor(field);
          float h = hash(cell), turn = h * TAU;
          float laps = 1.0 + floor(hash(cell + 3.0) * 2.0);
          vec2 at = 0.5 + vec2(0.30 * sin(laps * t + turn), 0.30 * cos(t + turn * 3.0));
          float far = length(fract(field) - at);
          c += mask.b * vec3(0.42, 0.38, 0.27) * step(0.45, h) * (1.0 - smoothstep(0.008, 0.042, far)) * (0.5 + 0.5 * sin((2.0 + laps) * t + turn * 5.0));
        }
      } else {
        vec2 grain = p * vec2(4.0, 13.0), drift = vec2(2.2, 0.15);
        float n = mix(cloud(grain - drift * a) - 0.5, cloud(grain + 17.0 - drift * b) - 0.5, w) * even;
        c = mix(c, vec3(0.86, 0.89, 0.91), mask.b * 0.42 * clamp(n + 0.25, 0.0, 1.0));
      }
    }
  }
  color = vec4(clamp(c, 0.0, 1.0), 1.0);
}
