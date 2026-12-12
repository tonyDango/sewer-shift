// Fast lid drop, slower recovery. Both corneas and both lid rolls use the same phase.
float closure(float t) {
	float phase = mod(t, 12.3);
	float offset = min(min(abs(phase - 5.34), abs(phase - 7.93)), abs(phase - 10.21));
	return 1.0 - smoothstep(0.013, 0.109, offset);
}
