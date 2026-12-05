#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform Glass {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 lensSize;
    vec2 sceneSize;
    vec2 lensOrigin;
    vec2 light;
    float dispersion;
};

layout(binding = 1) uniform sampler2D source;

float roundedBox(vec2 point, vec2 halfSize, float radius)
{
    vec2 shell = abs(point) - halfSize + radius;
    return min(max(shell.x, shell.y), 0.0) + length(max(shell, 0.0)) - radius;
}

void main()
{
    vec2 local = (qt_TexCoord0 - 0.5) * lensSize;
    vec2 halfSize = lensSize * 0.5 - 2.0;
    float distance = roundedBox(local, halfSize, 27.0);
    float coverage = 1.0 - smoothstep(-1.0, 0.5, distance);
    vec2 normal = normalize(vec2(dFdx(distance), dFdy(distance)) + vec2(0.0001));
    float bevel = exp(-abs(distance + 4.0) / 10.0);
    vec2 surface = lensOrigin + qt_TexCoord0 * lensSize;
    vec2 bend = local * 0.14 - normal * bevel * 22.0;
    vec2 uv = (surface + bend) / sceneSize;
    vec3 glass = texture(source, uv).rgb;
    if (dispersion > 0.0) {
        vec2 spectralOffset = normal * bevel * dispersion / sceneSize;
        glass.r = texture(source, uv + spectralOffset).r;
        glass.b = texture(source, uv - spectralOffset).b;
    }
    vec2 incident = normalize(light - surface + vec2(0.0001));
    float facing = max(dot(normal, incident), 0.0);
    float glint = pow(facing, 4.0) * exp(-length(light - surface) / 165.0);
    float edge = exp(-abs(distance + 1.7) / 1.4);
    vec3 rgb = glass * 0.92 + vec3(0.038, 0.049, 0.038);
    rgb += vec3(0.83, 0.96, 0.76) * (bevel * 0.035 + edge * (0.13 + glint * 0.73));
    float alpha = coverage * qt_Opacity;
    fragColor = vec4(clamp(rgb, 0.0, 1.0) * alpha, alpha);
}
