#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 strokeColor;
    vec2 texelSize;
    float strokeRadius;
};

layout(binding = 1) uniform sampler2D source;

// PhotoCraft-inspired Euclidean distance-outside-alpha ("dist_outside_by") outer-only stroke
void main()
{
    float centerAlpha = texture(source, qt_TexCoord0).a;
    if (centerAlpha >= 0.999) {
        fragColor = vec4(0.0);
        return;
    }

    float rMax = max(0.5, strokeRadius);
    float searchR = rMax + 1.5;
    float stepPx = max(1.0, ceil(searchR / 10.0));
    float minDist = 1e6;

    for (float dy = -searchR; dy <= searchR; dy += stepPx) {
        for (float dx = -searchR; dx <= searchR; dx += stepPx) {
            float d = length(vec2(dx, dy));
            if (d > searchR || d >= minDist)
                continue;
            float a = texture(source, qt_TexCoord0 + vec2(dx, dy) * texelSize).a;
            if (a > 0.15) {
                // Sub-pixel edge refinement along alpha=0.5 boundary
                float refined = max(0.0, d - clamp((a - 0.5) * 1.5, -0.75, 0.75));
                minDist = min(minDist, refined);
            }
        }
    }

    float strokeAlpha = 1.0 - smoothstep(max(0.0, rMax - 0.75), rMax + 0.75, minDist);
    float outerOnlyAlpha = strokeAlpha * (1.0 - centerAlpha);
    float finalAlpha = outerOnlyAlpha * strokeColor.a * qt_Opacity;
    fragColor = vec4(strokeColor.rgb * finalAlpha, finalAlpha);
}
