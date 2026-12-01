#version 120

uniform sampler2D uStill;
uniform sampler2D uLight;
uniform sampler2D uFlow;
uniform sampler2D uDepth;
uniform sampler2D uSparkle;
uniform vec2 uScreen;
uniform float uStillFrames;
uniform float uFlowFrames;
uniform float uSparkleFrames;
uniform float uStillFrame;
uniform float uFlowFrame;
uniform float uTime;
uniform float uNear;
uniform float uFar;
uniform int uKind;
uniform int uFog;
uniform int uThickness;

varying vec2 vSurface;
varying vec3 vFlow;
varying vec4 vData;
varying vec2 vLight;
varying vec3 vEye;
varying vec3 vUp;
varying vec3 vWorld;

float linear(float depth) {
	float z = depth * 2.0 - 1.0;
	return 2.0 * uNear * uFar / (uFar + uNear - z * (uFar - uNear));
}

vec4 sheet(sampler2D image, vec2 uv, float frames, float frame) {
	vec2 cell = clamp(uv, 0.0, 0.99999);
	return texture2D(image, vec2(cell.x, (frame + cell.y) / frames));
}

vec3 fog(vec3 color) {
	if (uFog == 0) {
		return color;
	}
	float range = length(vEye);
	float factor = 1.0;
	if (uFog == 1) {
		factor = (gl_Fog.end - range) * gl_Fog.scale;
	} else if (uFog == 2) {
		factor = exp(-gl_Fog.density * range);
	} else {
		factor = exp(-pow(gl_Fog.density * range, 2.0));
	}
	return mix(gl_Fog.color.rgb, color, clamp(factor, 0.0, 1.0));
}

void main() {
	bool lava = uKind == 2;
	bool toxic = uKind == 1;
	bool side = vData.r > 0.5;
	vec4 texel = vFlow.z > 0.5 ? sheet(uFlow, vSurface, uFlowFrames, uFlowFrame) : sheet(uStill, vSurface, uStillFrames, uStillFrame);
	float luma = dot(texel.rgb, vec3(0.299, 0.587, 0.114));
	vec3 light = texture2D(uLight, vLight).rgb * vData.a;
	float level = max(max(light.r, light.g), light.b);
	vec3 normal = side ? normalize(cross(dFdx(vEye), dFdy(vEye))) : vUp;
	float fresnel = pow(1.0 - abs(dot(normal, normalize(-vEye))), 4.0);

	if (lava) {
		float heat = smoothstep(0.4, 0.6, luma) - vData.g * 0.2;
		vec3 color = mix(vec3(0.2, 0.06, 0.03), vec3(0.95, 0.3, 0.04), smoothstep(0.0, 0.4, heat));
		color = mix(color, vec3(1.0, 0.7, 0.22), smoothstep(0.4, 0.85, heat));
		color = mix(color, vec3(1.0, 0.94, 0.66), smoothstep(0.85, 1.0, heat) * 0.6);
		color += vec3(0.55, 0.2, 0.05) * fresnel * (1.0 - smoothstep(0.0, 0.4, heat)) * 0.5;
		color *= mix(0.82, 1.0, vData.a);
		gl_FragColor = vec4(fog(color), 1.0);
		return;
	}

	float thickness = 1.5;
	if (uThickness == 1) {
		float scene = texture2D(uDepth, gl_FragCoord.xy * uScreen).r;
		thickness = scene >= 0.99999 ? 8.0 : max(0.0, linear(scene) - linear(gl_FragCoord.z));
	}
	float absorb = 1.0 - exp(-thickness * (toxic ? 0.450 : 0.45));
	float detail = smoothstep(0.29, 0.38, luma);
	vec3 shallow = toxic ? vec3(0.52, 0.9, 0.16) : vec3(0.22, 0.58, 0.74);
	vec3 deep = toxic ? vec3(0.17, 0.4, 0.05) : vec3(0.04, 0.16, 0.27);
	vec3 bright = toxic ? vec3(0.84, 1.0, 0.6) : vec3(0.8, 0.93, 1.0);
	vec3 color = mix(shallow, deep, absorb * 0.75);
	color = mix(color * 0.8, mix(color, bright, 0.35), detail);
	float alpha = toxic ? mix(0.420, 0.880, absorb) : mix(0.42, 0.88, absorb);
	if (side) {
		alpha = toxic ? 0.720 : 0.72;
		color = mix(color, bright, detail * (vData.b > 0.5 ? 0.35 : 0.2));
	}
	if (toxic) {
		color = mix(color, vec3(0.7, 0.88, 0.52), 0.2);
	}

	vec3 lit = toxic ? max(light, vec3(0.42)) : light;
	color *= lit;
	if (toxic) {
		color += shallow * (0.05 + 0.08 * detail);
	}
	color += bright * fresnel * 0.3 * max(level, 0.25);
	vec4 sparkle = side ? vec4(0.0) : texture2D(uSparkle, vec2(fract(vWorld.x), (mod(floor(uTime * 6.0), uSparkleFrames) + fract(vWorld.z)) / uSparkleFrames));
	color += bright * sparkle.a * 0.3 * level;
	alpha = clamp(max(alpha, sparkle.a * 0.8) + fresnel * 0.2, 0.0, 1.0);
	if (toxic) {
		color = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, 0.600) * 0.300;
	}
	gl_FragColor = vec4(fog(color), alpha);
}