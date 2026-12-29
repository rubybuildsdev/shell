#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D mask;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float angle;
    float maskScale;
};
void main() {
    vec2 c = (qt_TexCoord0 - 0.5) / maskScale;
    float s = sin(angle);
    float co = cos(angle);
    vec2 rc = vec2(c.x * co - c.y * s, c.x * s + c.y * co) + 0.5;
    float a = (rc.x < 0.0 || rc.x > 1.0 || rc.y < 0.0 || rc.y > 1.0) ? 0.0 : texture(mask, rc).a;
    vec4 col = texture(source, qt_TexCoord0);
    fragColor = col * a * qt_Opacity;
}
