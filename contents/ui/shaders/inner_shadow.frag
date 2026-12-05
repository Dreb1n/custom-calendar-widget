#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 shadowColor;
    vec2 texelSize;
    float shadowSize;
};

layout(binding = 1) uniform sampler2D source;

// PhotoCraft-inspired Inner Shadow: inverted alpha offset + soft blur masked inside glyph alpha
void main()
{
    float centerAlpha = texture(source, qt_TexCoord0).a;
    if (centerAlpha <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    // Shift sample opposite light direction (top-left light -> shadow along top & left inside edges)
    vec2 baseUv = qt_TexCoord0 - vec2(shadowSize, shadowSize) * texelSize;
    float blurR = clamp(shadowSize * 0.65, 1.0, 6.0);
    float stepPx = max(1.0, ceil(blurR / 2.0));

    float sum = 0.0;
    float weightSum = 0.0;
    for (float dy = -blurR; dy <= blurR; dy += stepPx) {
        for (float dx = -blurR; dx <= blurR; dx += stepPx) {
            float d2 = dx * dx + dy * dy;
            if (d2 > blurR * blurR + 0.5)
                continue;
            float w = exp(-d2 / max(0.5, 2.0 * (blurR * 0.5) * (blurR * 0.5)));
            float sampleAlpha = texture(source, baseUv + vec2(dx, dy) * texelSize).a;
            sum += (1.0 - sampleAlpha) * w;
            weightSum += w;
        }
    }

    float innerShadow = weightSum > 0.0 ? (sum / weightSum) : 0.0;
    float finalAlpha = clamp(innerShadow * centerAlpha, 0.0, 1.0) * shadowColor.a * qt_Opacity;
    fragColor = vec4(shadowColor.rgb * finalAlpha, finalAlpha);
}
