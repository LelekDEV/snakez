// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Midnight Table Press
// License: MIT
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

// Pixel Torch Light & Dithered Glow (2D)
// Put this on a ColorRect drawn above your scene. It darkens the scene to the
// ambient color and adds a flickering, banded torch glow with optional Bayer
// dithering between bands. Everything is computed on a pixel grid.

shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;

uniform vec2 light_position = vec2(0.5, 0.5); // 0..1 across this ColorRect
uniform float radius : hint_range(4.0, 512.0, 1.0) = 84.0; // in art pixels
uniform vec4 light_color : source_color = vec4(1.0, 0.58, 0.22, 1.0);
uniform vec4 ambient_color : source_color = vec4(0.20, 0.22, 0.40, 1.0);
uniform float energy : hint_range(0.0, 3.0, 0.01) = 0.8;
uniform int bands : hint_range(1, 8, 1) = 4;
uniform bool dither = true;
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 1.0;
uniform float falloff : hint_range(0.5, 4.0, 0.05) = 2.0;
uniform bool flicker = true;
uniform float flicker_amount : hint_range(0.0, 0.5, 0.01) = 0.12;
uniform float flicker_speed : hint_range(0.1, 30.0, 0.1) = 9.0;
uniform float core_glow : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform vec2 canvas_size = vec2(480.0, 320.0); // size of this ColorRect in pixels

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = y * 4 + x;
	int v = 0;
	if (i == 0) v = 0; else if (i == 1) v = 8; else if (i == 2) v = 2; else if (i == 3) v = 10;
	else if (i == 4) v = 12; else if (i == 5) v = 4; else if (i == 6) v = 14; else if (i == 7) v = 6;
	else if (i == 8) v = 3; else if (i == 9) v = 11; else if (i == 10) v = 1; else if (i == 11) v = 9;
	else if (i == 12) v = 15; else if (i == 13) v = 7; else if (i == 14) v = 13; else v = 5;
	return (float(v) + 0.5) / 16.0;
}

void fragment() {
	vec2 px = floor(UV * canvas_size / pixel_size);
	vec2 snapped_uv = (px * pixel_size + vec2(pixel_size * 0.5)) / canvas_size;
	vec3 scene = texture(screen_tex, SCREEN_UV + (snapped_uv - UV)).rgb;

	vec2 size_px = canvas_size;
	vec2 lp = floor(light_position * size_px / pixel_size) * pixel_size + vec2(pixel_size * 0.5);
	vec2 p = px * pixel_size + vec2(pixel_size * 0.5);
	float dist = distance(p, lp);

	float flick = 1.0;
	if (flicker) {
		flick += sin(TIME * flicker_speed) * flicker_amount * 0.6;
		flick += sin(TIME * flicker_speed * 2.37 + 1.7) * flicker_amount * 0.4;
	}
	float r = radius * flick;
	float v = pow(clamp(1.0 - dist / r, 0.0, 1.0), falloff);

	float fb = float(max(bands, 1));
	float q;
	if (dither && bands > 1) {
		// Clean bands with a narrow Bayer transition at each band edge.
		float t = v * fb;
		float k = ceil(t - 0.001);
		float w = clamp(fwidth(t) * 1.5, 0.02, 0.3);
		float above = t - (k - 1.0);
		if (k >= 1.0 && above < w) {
			float tt = 0.5 + 0.5 * above / w;
			q = (k - 1.0 + (tt > bayer4(px) ? 1.0 : 0.0)) / fb;
		} else {
			q = k / fb;
		}
	} else {
		q = ceil(v * fb - 0.001) / fb;
	}
	q = clamp(q, 0.0, 1.0) * energy * flick;

	// EDITED BY ME: make ambient_color support transparency
	// vec3 lit = scene * ambient_color.rgb + light_color.rgb * q;
	vec3 base_scene = mix(scene, scene * ambient_color.rgb, ambient_color.a);
	vec3 lit = base_scene + light_color.rgb * q;

	// Warm core so the flame itself reads as the light source.
	float core = smoothstep(pixel_size * 6.0, 0.0, dist) * core_glow;
	lit = mix(lit, vec3(1.0, 0.88, 0.48), core);
	COLOR = vec4(min(lit, vec3(1.0)), 1.0);
}
