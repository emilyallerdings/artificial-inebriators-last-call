// Shared by everything that belongs to the ground breaking (parts/seismic.gd). All of it is worked out from `age`, on the graphics card.
uniform float age = 0.0; // Seconds since the blow.
uniform float life = 4.0; // When all of it is gone.
uniform float radius = 5.0;
uniform float power = 0.5;
uniform float seed = 0.0;
uniform vec3 down = vec3(0.0, -1.0, 0.0); // Which way things fall, as seen from the broken surface.
uniform sampler2D ground : filter_linear, repeat_disable; // r: height of the surface there, g: 1 where there is one. 1.3 radii each way.

float h1(float n) { return fract(sin(n * 12.9898 + seed * 7.13) * 43758.5453); }
vec3 h3(float n) { return vec3(h1(n), h1(n + 17.3), h1(n + 41.7)); }
vec2 land(vec2 unit) { return textureLod(ground, unit / 2.6 + 0.5, 0.0).rg; }
// How far the blow has run outward, in radii.
float front(float t) { return 1.35 * (1.0 - exp(-t * mix(11.0, 6.0, power))); }
float when(float d) { return -log(max(1.0 - d / 1.35, 0.02)) / mix(11.0, 6.0, power); }
