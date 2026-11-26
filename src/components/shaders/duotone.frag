// duotone.frag: Kiri's skin for app icons (ADR 0009). Maps each pixel's lightness onto the
// range from `dark` to `light`, through a smooth curve between `low` and `high` that firms
// up mid-tone icons, and keeps the icon's own shape (its alpha). Compiled to
// duotone.frag.qsb with `qsb --qt6` (scripts/check verifies the compiled file is current).
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 dark;
    vec4 light;
    float low;
    float high;
};

layout(binding = 1) uniform sampler2D source;

// Rec. 601 luma weights: lightness as the eye weighs red, green and blue.
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void main() {
    vec4 c = texture(source, qt_TexCoord0);
    // Qt's textures are premultiplied; lightness is read from the straight colour.
    vec3 rgb = c.a > 0.0 ? c.rgb / c.a : vec3(0.0);
    float t = smoothstep(low, high, dot(rgb, LUMA));
    fragColor = vec4(mix(dark.rgb, light.rgb, t) * c.a, c.a) * qt_Opacity;
}
