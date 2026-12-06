#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform GlassControl {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 layerSize;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D source;
void main()
{
    vec2 p = (qt_TexCoord0 - 0.5) * layerSize;
    vec2 q = abs(p) - max(layerSize * 0.5 - 10.0, vec2(0.0));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 9.0;
    float coverage = 1.0 - smoothstep(-1.0, 0.5, d);
    float bevel = exp(-abs(d + 4.0) / 7.0);
    vec2 bend = normalize(p + vec2(0.01)) * bevel * 6.0 / max(layerSize, vec2(1.0));
    vec3 surface = mix(texture(source, qt_TexCoord0 - bend).rgb, tint.rgb, 0.90);
    surface += 0.06 * exp(-abs(d + 1.8)) * (1.0 - qt_TexCoord0.y);
    float a = coverage * qt_Opacity;
    fragColor = vec4(surface * a, a);
}
