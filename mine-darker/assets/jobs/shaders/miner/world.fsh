#version 120

uniform sampler2D uColor;
uniform sampler2D uDepth;
uniform vec2 uTexel;
uniform vec3 uTint;
uniform vec3 uDeathTint;
uniform float uNear;
uniform float uFar;
uniform float uTanHalf;
uniform float uAspect;
uniform float uRadius;
uniform float uScan;
uniform float uDeath;
uniform float uTime;
uniform float uAmbient;
uniform float uGrade;
uniform float uVignette;
uniform float uBloom;
uniform float uBurst;
uniform float uWave;
uniform vec3 uBurstColor;
uniform float uHaze;
uniform float uHazeSpeed;
uniform float uHazeDistance;
uniform float uCaustics;
uniform float uRays;
uniform float uEdge;
uniform vec3 uEdgeColor;
uniform vec3 uGradeTint;
uniform vec3 uCausticsColor;
uniform vec3 uRaysColor;
uniform vec3 uCamera;
uniform vec4 uInverse0;
uniform vec4 uInverse1;
uniform vec4 uInverse2;
uniform vec4 uInverse3;
uniform vec4 uShaft[6];
uniform vec2 uShaftY[6];

varying vec2 vTexCoord;

float linear(float depth) {
	float z = depth * 2.0 - 1.0;
	return 2.0 * uNear * uFar / (uFar + uNear - z * (uFar - uNear));
}

float distanceAt(vec2 uv) {
	float depth = texture2D(uDepth, uv).r;
	if (depth >= 0.99999) {
		return uFar;
	}
	vec2 ray = (uv * 2.0 - 1.0) * vec2(uTanHalf * uAspect, uTanHalf);
	return linear(depth) * length(vec3(ray, 1.0));
}

float noise(vec2 uv) {
	return fract(sin(dot(floor(uv), vec2(12.9898, 78.233))) * 43758.5453);
}

float smoothNoise(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 local = fract(uv);
	local = local * local * (3.0 - 2.0 * local);
	float a = noise(cell);
	float b = noise(cell + vec2(1.0, 0.0));
	float c = noise(cell + vec2(0.0, 1.0));
	float d = noise(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

vec3 relativeAt(vec2 uv, float depth) {
	vec4 point = mat4(uInverse0, uInverse1, uInverse2, uInverse3) * vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
	return point.xyz / point.w;
}

float caustic(vec2 position, float time) {
	vec2 point = mod(position, 6.28318) - 250.0;
	vec2 iterate = point;
	float sum = 1.0;
	for (int index = 0; index < 4; index++) {
		float step = time * (1.0 - 3.5 / float(index + 1));
		iterate = point + vec2(cos(step - iterate.x) + sin(step + iterate.y), sin(step - iterate.y) + cos(step + iterate.x));
		sum += 1.0 / length(vec2(point.x / (sin(iterate.x + step) / 0.005), point.y / (cos(iterate.y + step) / 0.005)));
	}
	sum /= 4.0;
	sum = 1.17 - pow(sum, 1.4);
	return pow(abs(sum), 8.0);
}

vec2 shafts(vec3 origin, vec3 direction, float scene, vec3 relative) {
	float light = 0.0;
	float pool = 0.0;
	float planar = dot(direction.xz, direction.xz);
	for (int index = 0; index < 6; index++) {
		vec4 shaft = uShaft[index];
		if (shaft.w > 0.0) {
			float floorY = uShaftY[index].x;
			float ceilingY = uShaftY[index].y;
			float radius = shaft.z;
			float span = max(ceilingY - floorY, 1.0);
			vec2 offset = origin.xz - shaft.xy;
			float bound = radius * 3.2;
			float outside = dot(offset, offset) - bound * bound;
			float enter = 0.0;
			float leave = outside > 0.0 ? 0.0 : scene;
			if (planar > 0.000001) {
				float middle = dot(offset, direction.xz);
				float reach = middle * middle - planar * outside;
				float root = sqrt(max(reach, 0.0));
				enter = max(enter, (-middle - root) / planar);
				leave = reach > 0.0 ? min(scene, (root - middle) / planar) : 0.0;
			}
			if (abs(direction.y) > 0.000001) {
				float low = (floorY - origin.y) / direction.y;
				float high = (ceilingY - origin.y) / direction.y;
				enter = max(enter, min(low, high));
				leave = min(leave, max(low, high));
			} else if (origin.y < floorY || origin.y > ceilingY) {
				leave = 0.0;
			}
			if (leave > enter) {
				float stride = (leave - enter) / 12.0;
				float density = 0.0;
				for (int slice = 0; slice < 12; slice++) {
					vec3 point = origin + direction * (enter + (float(slice) + 0.5) * stride);
					float height = clamp((point.y - floorY) / span, 0.0, 1.0);
					float width = radius * (1.15 - 0.3 * height);
					vec2 spread = point.xz - shaft.xy;
					float fade = smoothstep(0.0, 1.5, point.y - floorY) * (1.0 - smoothstep(ceilingY - 1.2, ceilingY + 0.2, point.y));
					density += exp(-dot(spread, spread) / (width * width)) * fade * (0.45 + 0.55 * height);
				}
				light += density * stride * shaft.w;
			}
			float ground = length(relative.xz - shaft.xy);
			float onFloor = 1.0 - smoothstep(0.15, 1.1, abs(relative.y - floorY));
			pool += exp(-ground * ground / (radius * radius * 1.5)) * onFloor * shaft.w;
		}
	}
	return vec2(light * 0.75 / (1.0 + light * 0.75), pool);
}

vec3 ambience(vec3 color, vec2 uv, float dist) {
	float luminance = dot(color, vec3(0.299, 0.587, 0.114));
	float sceneDepth = texture2D(uDepth, uv).r;
	vec3 relative = relativeAt(uv, min(sceneDepth, 0.99999));
	vec3 origin = relativeAt(uv, 0.0);
	vec3 direction = normalize(relativeAt(uv, 1.0) - origin);
	float scene = sceneDepth >= 0.99999 ? uFar : length(relative - origin);

	if (uCaustics > 0.0 && dist < uFar * 0.98) {
		vec3 world = uCamera + relative;
		float pattern = min(caustic(world.xz * 0.45 + vec2(world.y * 0.25), uTime * 0.5), 1.0);
		float near = 1.0 - smoothstep(8.0, 28.0, scene);
		color += uCausticsColor * pattern * uCaustics * near * (0.25 + 0.5 * luminance) * 0.6;
	}

	if (uRays > 0.0) {
		vec2 shaft = shafts(origin, direction, scene, relative);
		vec3 lit = uRaysColor * (shaft.x * 0.6 + shaft.y * 0.4) * uRays;
		color += lit / (1.0 + max(max(lit.r, lit.g), lit.b)) * 0.080;
	}

	if (uBloom > 0.0) {
		vec3 glow = vec3(0.0);
		vec3 halo = vec3(0.0);
		float total = 0.0;
		for (int tap = 0; tap < 8; tap++) {
			float angle = float(tap) * 0.785398 + 0.2;
			vec3 around = texture2D(uColor, uv + vec2(cos(angle) / uAspect, sin(angle)) * 0.045).rgb;
			halo += around * smoothstep(0.84, 1.0, dot(around, vec3(0.299, 0.587, 0.114)));
		}
		color += halo / 8.0 * mix(vec3(1.0), uRaysColor, 0.5) * uBloom * 0.4 * (1.0 - 0.8 * luminance);
		for (int ring = 1; ring <= 3; ring++) {
			float weight = 1.0 / float(ring);
			for (int tap = 0; tap < 8; tap++) {
				float angle = (float(tap) + float(ring) * 0.5) * 0.785398;
				vec3 around = texture2D(uColor, uv + vec2(cos(angle) / uAspect, sin(angle)) * float(ring) * 0.0055).rgb;
				glow += around * smoothstep(0.78, 1.0, dot(around, vec3(0.299, 0.587, 0.114))) * weight;
				total += weight;
			}
		}
		glow /= total;
		color += glow * uBloom * (1.0 - 0.6 * luminance) * 1.6;
	}

	vec3 graded = color * (0.55 + uGradeTint * 0.75) + uGradeTint * 0.035 * (1.0 - luminance);
	color = mix(color, graded, uGrade);
	float edgeDistance = length((uv - 0.5) * vec2(uAspect, 1.0));
	color *= 1.0 - uVignette * smoothstep(0.45, 1.15, edgeDistance);
	if (uEdge > 0.0) {
		float beat = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(uTime * 4.2), 2.0);
		float rim = smoothstep(0.12, 0.9, edgeDistance + 0.08 * sin(atan(uv.y - 0.5, uv.x - 0.5) * 7.0 + uTime * 1.5));
		color *= 1.0 - 0.55 * rim * uEdge * beat;
		color = mix(color, uEdgeColor * (0.6 + 0.6 * luminance), clamp(rim * uEdge * beat, 0.0, 0.85));
	}
	return color;
}

float edge(vec2 uv, float center) {
	float north = distanceAt(uv + vec2(0.0, uTexel.y));
	float south = distanceAt(uv - vec2(0.0, uTexel.y));
	float east = distanceAt(uv + vec2(uTexel.x, 0.0));
	float west = distanceAt(uv - vec2(uTexel.x, 0.0));
	float laplace = abs(north + south + east + west - 4.0 * center);
	return clamp(laplace * 6.0 / max(center, 1.0), 0.0, 1.0);
}

void main() {
	float dist = distanceAt(vTexCoord);
	vec2 uv = vTexCoord;
	vec2 chroma = vec2(0.0);
	if (uWave >= 0.0) {
		vec2 offset = (uv - 0.5) * vec2(uAspect, 1.0);
		float radius = length(offset);
		float ring = exp(-pow((radius - uWave) / 0.09, 2.0)) * (1.0 - clamp(uWave / 1.4, 0.0, 1.0));
		vec2 push = normalize(offset + vec2(0.0001)) / vec2(uAspect, 1.0);
		uv -= push * ring * 0.045;
		chroma = push * (ring * 0.012 + 0.006 * (1.0 - clamp(uWave / 0.6, 0.0, 1.0)));
	}
	if (uHaze > 0.0) {
		vec3 world = uCamera + relativeAt(vTexCoord, min(texture2D(uDepth, vTexCoord).r, 0.99999));
		float shimmer = uHaze * uAmbient * clamp((dist - uHazeDistance) / 18.0, 0.0, 1.0) * 0.0025;
		float rise = world.y * 2.2 - uTime * 2.6 * uHazeSpeed;
		uv += vec2(sin(rise + world.x * 1.3 + world.z * 0.7), cos(rise * 1.3 + world.z * 1.1)) * shimmer;
	}
	vec3 color = texture2D(uColor, uv).rgb;
	if (uWave >= 0.0) {
		color = vec3(texture2D(uColor, uv + chroma).r, color.g, texture2D(uColor, uv - chroma).b);
	}
	if (uEdge > 0.0) {
		float beat = pow(0.5 + 0.5 * sin(uTime * 4.2), 3.0);
		vec2 split = (uv - 0.5) * (0.008 + 0.014 * beat) * uEdge;
		color = vec3(texture2D(uColor, uv + split).r, texture2D(uColor, uv).g, texture2D(uColor, uv - split).b);
		float gray = dot(color, vec3(0.299, 0.587, 0.114));
		color = mix(color, vec3(gray), 0.45 * uEdge);
	}
	if (uAmbient > 0.0) {
		color = mix(color, ambience(color, vTexCoord, dist), uAmbient);
	}

	if (uScan > 0.0) {
		float lines = edge(vTexCoord, dist);
		float delta = dist - uRadius;
		float ring = exp(-pow(delta / 1.6, 2.0));
		float ahead = smoothstep(-0.5, 1.5, delta);
		float trail = clamp(1.0 - (uRadius - dist) / 14.0, 0.0, 1.0) * (1.0 - ahead);
		float grid = 0.5 + 0.5 * sin(dist * 3.14159 * 1.6 - uTime * 6.0);
		vec3 hidden = color * 0.03 + uTint * lines * 0.35 * smoothstep(uRadius + 48.0, uRadius, dist);
		vec3 revealed = color + uTint * (lines * 0.6 + grid * 0.05) * trail;
		vec3 scanned = mix(revealed, hidden, ahead) + uTint * ring * (0.45 + 0.35 * lines);
		color = mix(color, scanned, uScan);
	}

	if (uDeath > 0.0) {
		float gray = dot(color, vec3(0.299, 0.587, 0.114));
		vec3 washed = gray * vec3(0.55, 0.62, 0.85) * 0.8;
		float vignette = smoothstep(0.3, 1.05, length((vTexCoord - 0.5) * vec2(uAspect, 1.0)));
		float pulse = 0.5 + 0.5 * sin(uTime * 1.8);
		color = mix(color, washed, uDeath * 0.85);
		color = mix(color, uDeathTint, vignette * (0.7 + 0.1 * pulse) * uDeath);
	}

	if (uBurst > 0.0) {
		float radius = length((vTexCoord - 0.5) * vec2(uAspect, 1.0));
		float core = exp(-radius * radius * 4.0);
		color += uBurstColor * uBurst * (0.12 + 0.45 * core);
		color = mix(color, vec3(1.0), uBurst * uBurst * 0.12 * core);
	}

	gl_FragColor = vec4(color, 1.0);
}