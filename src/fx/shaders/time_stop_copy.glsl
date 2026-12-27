#[compute]
#version 450
// Puts the picture back where it belongs.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D from;
layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D to;
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (all(lessThan(at, imageSize(to)))) imageStore(to, at, imageLoad(from, at));
}
