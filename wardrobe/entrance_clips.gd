extends RefCounted

# Seconds, root position, continuous yaw in degrees, chest and head Euler angles,
# then left/right wrist and boot marks. Turns can intentionally pass 360 degrees.
const CLIPS := {
	"original": [
		[0, Vector3(0.64, 0, -0.55), -58, Vector3(12, 10, -6), Vector3(0, 22, 0), "back", "drive", "stride", "toe"],
		[0.34, Vector3(0.37, 0.055, -0.35), -38, Vector3(9, -13, 5), Vector3(-4, 15, 2), "drive", "back", "toe", "stride"],
		[0.65, Vector3(0.1, -0.12, -0.08), -13, Vector3(13, 16, -5), Vector3(9, 6, 0), "pocket", "glasses", "plant", "brake"],
		[1.05, Vector3(0, 0, 0), -8, Vector3(-3, -5, 1), Vector3(1, 7, -5), "rest", "glasses", "stand", "stand"],
		[1.45, Vector3(0, 0, 0), 9, Vector3(0, 2, -2), Vector3(-7, -7, 4), "pocket", "wave", "stand", "stand"],
		[2, Vector3(0, 0, 0), 5, Vector3(0, 0, 0), Vector3(0, -4, 2), "pocket", "wave", "stand", "stand"]
	],
	"harbor": [
		[0, Vector3(-0.78, -0.18, -0.18), -65, Vector3(21, -25, 13), Vector3(5, 34, 3), "reach", "reach", "brace", "brake"],
		[0.62, Vector3(-0.49, -0.23, -0.1), -38, Vector3(-17, 29, -12), Vector3(-6, 18, 4), "drive", "chest", "brake", "brace"],
		[1.05, Vector3(-0.25, -0.1, 0), -25, Vector3(8, -16, 6), Vector3(2, 20, 0), "reach", "reach", "brace", "stride"],
		[1.5, Vector3(0, 0, 0), 1, Vector3(-9, 10, -3), Vector3(-10, -15, 0), "waist", "chest", "stand", "stand"],
		[1.88, Vector3(0, 0, 0), -9, Vector3(-3, 0, 0), Vector3(-8, 20, 0), "back", "salute", "stand", "stand"],
		[2.36, Vector3(0, 0, 0), -6, Vector3(-2, 0, 0), Vector3(-5, 14, 0), "back", "salute", "stand", "stand"]
	],
	"relay": [
		[0, Vector3(0.96, -0.48, -0.36), -74, Vector3(52, 3, 14), Vector3(0, 18, -8), "ground", "back", "fold", "lunge"],
		[0.34, Vector3(0.88, -0.5, -0.34), -72, Vector3(55, 0, 10), Vector3(-13, 15, 0), "ground", "back", "fold", "lunge"],
		[0.6, Vector3(0.55, 0.16, -0.26), -71, Vector3(29, -16, 9), Vector3(-17, 12, 1), "drive", "back", "high", "trail"],
		[0.83, Vector3(0.12, 0.13, -0.08), -51, Vector3(30, 21, -8), Vector3(-17, 20, 0), "back", "drive", "trail", "high"],
		[1.09, Vector3(-0.17, -0.27, 0), -35, Vector3(-13, 18, -17), Vector3(12, 9, 6), "side", "cross", "brake", "brace"],
		[1.61, Vector3(0, 0, 0), -9, Vector3(-5, -10, -4), Vector3(-10, 12, 0), "waist", "highfist", "stand", "stand"],
		[1.91, Vector3(0, 0, 0), 0, Vector3(0, 0, 0), Vector3(-4, 0, 0), "rest", "highfist", "stand", "stand"]
	],
	"rescue": [
		[0, Vector3(0.52, 1.38, -0.42), 30, Vector3(-18, -8, 12), Vector3(-15, -24, -5), "grip", "overhead", "high", "fold"],
		[0.54, Vector3(0.28, 0.68, -0.29), 20, Vector3(-25, 3, 14), Vector3(12, -12, 0), "grip", "highfist", "fold", "stride"],
		[0.88, Vector3(0.14, 0.36, -0.16), 8, Vector3(-17, -12, -5), Vector3(15, 0, 3), "overhead", "grip", "stride", "fold"],
		[1.23, Vector3(0, -0.32, 0), -7, Vector3(27, 10, 8), Vector3(8, -2, 0), "grip", "waist", "crouch", "brake"],
		[1.64, Vector3(0, -0.08, 0), -22, Vector3(13, 8, 2), Vector3(-3, 12, 0), "chest", "waist", "plant", "stand"],
		[2.01, Vector3(0, 0, 0), -9, Vector3(-5, 19, -4), Vector3(-11, 5, 0), "side", "cross", "stand", "stand"]
	],
	"ronin": [
		[0, Vector3(0.58, -0.29, -0.34), 115, Vector3(21, -27, -6), Vector3(11, -30, 0), "hilt", "cross", "brace", "crouch"],
		[0.57, Vector3(0.48, -0.22, -0.21), 90, Vector3(18, -35, -7), Vector3(7, -46, 0), "hilt", "cross", "brace", "plant"],
		[0.85, Vector3(-0.17, -0.29, 0.05), -42, Vector3(15, 42, 12), Vector3(-9, 11, -3), "back", "slash", "lunge", "brake"],
		[1.23, Vector3(-0.14, -0.23, 0.04), -36, Vector3(8, 34, 6), Vector3(-3, 15, -2), "back", "slash", "brace", "brake"],
		[1.68, Vector3(0, -0.06, 0), -2, Vector3(10, -9, -3), Vector3(14, 3, 1), "hilt", "cross", "plant", "stand"],
		[2.12, Vector3(0, 0, 0), -9, Vector3(4, -4, 0), Vector3(10, 0, 0), "hilt", "cross", "stand", "stand"]
	],
	"pilot": [
		[0, Vector3(-0.62, 0.94, -0.48), -41, Vector3(35, 10, -38), Vector3(-20, 21, 12), "wing", "wing", "trail", "fold"],
		[0.55, Vector3(-0.36, 0.72, -0.29), 9, Vector3(32, -8, 33), Vector3(-20, -10, -17), "wing", "wing", "fold", "trail"],
		[0.93, Vector3(-0.13, 0.34, -0.1), 29, Vector3(-8, -3, 9), Vector3(6, -22, -3), "overhead", "overhead", "high", "stride"],
		[1.18, Vector3(0, -0.34, 0), 7, Vector3(33, 0, -7), Vector3(-13, 0, 0), "bracehand", "side", "crouch", "crouch"],
		[1.69, Vector3(0, 0, 0), -12, Vector3(-3, 2, 0), Vector3(-4, 18, -4), "waist", "glasses", "stand", "stand"],
		[2.04, Vector3(0, 0, 0), -10, Vector3(0, 0, 0), Vector3(0, 12, 2), "waist", "glasses", "stand", "stand"]
	],
	"polar": [
		[0, Vector3(-0.5, -0.17, -0.28), 44, Vector3(24, -20, -8), Vector3(14, -19, -2), "back", "highfist", "plant", "stride"],
		[0.48, Vector3(-0.39, -0.29, -0.21), 32, Vector3(30, 11, 10), Vector3(17, -12, 3), "side", "lowgrip", "brace", "brake"],
		[0.88, Vector3(-0.19, 0.11, -0.11), 22, Vector3(15, 7, 6), Vector3(-4, -10, 0), "drive", "lowgrip", "high", "trail"],
		[1.25, Vector3(0, -0.13, 0), 5, Vector3(13, 0, -4), Vector3(-1, 0, 0), "side", "grip", "brake", "plant"],
		[1.78, Vector3(0, 0, 0), -10, Vector3(-6, -9, 0), Vector3(-10, -24, 0), "salute", "grip", "stand", "stand"],
		[2.25, Vector3(0, 0, 0), 0, Vector3(0, 6, 0), Vector3(-9, 26, 1), "salute", "grip", "stand", "stand"]
	],
	"noir": [
		[0, Vector3(0.13, 0, -0.22), 180, Vector3(2, -4, 1), Vector3(17, -7, 0), "pocket", "rest", "stand", "stand"],
		[0.49, Vector3(0.13, 0, -0.22), 177, Vector3(5, -6, 0), Vector3(23, -11, -5), "pocket", "brim", "stand", "stand"],
		[0.95, Vector3(0.12, -0.025, -0.18), 158, Vector3(6, -18, 2), Vector3(22, -26, -6), "pocket", "brim", "plant", "stand"],
		[1.45, Vector3(0.055, -0.045, -0.08), 77, Vector3(7, -25, -3), Vector3(17, -30, -5), "pocket", "brim", "pivot", "plant"],
		[1.88, Vector3(0, 0, 0), -12, Vector3(-3, 7, -4), Vector3(13, 10, -7), "pocket", "brim", "stand", "stand"],
		[2.29, Vector3(0, 0, 0), -10, Vector3(-4, 6, -3), Vector3(-8, 9, -2), "pocket", "brim", "stand", "stand"],
		[2.65, Vector3(0, 0, 0), -8, Vector3(-3, 4, -2), Vector3(-6, 6, 0), "pocket", "chest", "stand", "stand"]
	],
	"diver": [
		[0, Vector3(0.63, 0.72, -0.52), -61, Vector3(61, 12, -14), Vector3(-26, 16, 10), "reach", "reach", "trail", "fold"],
		[0.53, Vector3(0.39, 0.58, -0.36), -53, Vector3(70, -8, 19), Vector3(-29, 14, -10), "wing", "reach", "fold", "trail"],
		[0.94, Vector3(0.19, 0.41, -0.17), -32, Vector3(48, 17, -13), Vector3(-23, 20, 9), "reach", "wing", "trail", "fold"],
		[1.35, Vector3(0, -0.19, 0), -10, Vector3(19, -6, 1), Vector3(-5, 13, 0), "side", "side", "brake", "plant"],
		[1.83, Vector3(0, 0, 0), -5, Vector3(-3, 4, 0), Vector3(-6, 6, 1), "chest", "wave", "stand", "stand"],
		[2.2, Vector3(0, 0, 0), -5, Vector3(0, 0, 0), Vector3(-4, 5, 2), "chest", "wave", "stand", "stand"]
	],
	"rider": [
		[0, Vector3(0.82, -0.24, -0.4), -65, Vector3(37, -12, -26), Vector3(-20, 29, 15), "grip", "grip", "saddle", "saddle"],
		[0.56, Vector3(0.32, -0.3, -0.22), -48, Vector3(27, 13, -30), Vector3(-12, 22, 15), "grip", "grip", "saddle", "slide"],
		[1, Vector3(-0.11, -0.27, -0.04), -24, Vector3(19, 15, 17), Vector3(-8, 21, -6), "grip", "grip", "brake", "saddle"],
		[1.42, Vector3(-0.1, 0.11, 0.03), -4, Vector3(14, -25, 6), Vector3(-4, 10, -4), "grip", "side", "fold", "high"],
		[1.69, Vector3(0, -0.16, 0), 7, Vector3(22, 10, 1), Vector3(-10, 5, 0), "back", "side", "brake", "plant"],
		[2.13, Vector3(0, 0, 0), -12, Vector3(-5, 12, -5), Vector3(-2, 8, 1), "cross", "cross", "stand", "stand"]
	],
	"signal": [
		[0, Vector3(-0.85, -0.13, -0.36), 52, Vector3(23, -9, 5), Vector3(-11, -16, 0), "drive", "back", "stride", "brake"],
		[0.43, Vector3(-0.45, 0.38, -0.23), 40, Vector3(42, -18, -24), Vector3(-18, -13, 11), "ground", "side", "fold", "high"],
		[0.8, Vector3(-0.12, 0.7, -0.1), 4, Vector3(15, 24, -35), Vector3(-9, -8, 18), "side", "overhead", "high", "fold"],
		[1.12, Vector3(0.12, -0.23, 0.02), -29, Vector3(29, 18, 5), Vector3(-9, 19, -3), "back", "waist", "brake", "plant"],
		[1.55, Vector3(0, 0, 0), -12, Vector3(-6, 9, -4), Vector3(-16, 9, 0), "pocket", "overhead", "stand", "stand"],
		[2.05, Vector3(0, 0, 0), -5, Vector3(0, -3, 0), Vector3(-3, 4, 0), "pocket", "chest", "stand", "stand"]
	],
	"festival": [
		[0, Vector3(-0.42, -0.12, -0.25), -69, Vector3(12, -22, 13), Vector3(1, 18, -8), "side", "cross", "plant", "brake"],
		[0.53, Vector3(-0.24, 0.15, -0.13), 24, Vector3(-9, 22, 15), Vector3(-12, 17, -11), "wing", "highfist", "fold", "toe"],
		[0.99, Vector3(-0.06, 0.22, -0.05), 177, Vector3(0, 19, -9), Vector3(-3, 31, 4), "wing", "overhead", "toe", "fold"],
		[1.39, Vector3(0.08, 0.06, 0), 312, Vector3(10, 25, -9), Vector3(-9, 19, 4), "side", "slash", "pivot", "stride"],
		[1.73, Vector3(0, -0.15, 0), 365, Vector3(19, 6, 8), Vector3(-7, -8, -7), "waist", "side", "brake", "plant"],
		[2.17, Vector3(0, 0, 0), 358, Vector3(-5, -7, -4), Vector3(-5, -5, 0), "side", "salute", "stand", "stand"]
	],
	"regent": [
		[0, Vector3(0.45, 0, -0.27), 68, Vector3(-8, -4, 4), Vector3(4, -20, 0), "back", "grip", "stride", "toe"],
		[0.52, Vector3(0.19, 0.06, -0.12), 29, Vector3(-7, -13, -7), Vector3(-9, -15, 4), "side", "slash", "pivot", "fold"],
		[0.96, Vector3(0, 0, 0), -6, Vector3(-9, 13, 3), Vector3(-8, 9, 1), "wing", "highfist", "stand", "stand"],
		[1.34, Vector3(0, -0.035, 0), -8, Vector3(35, 3, -6), Vector3(16, 3, 0), "back", "cross", "plant", "stand"],
		[1.8, Vector3(0, -0.04, 0), -8, Vector3(42, 0, -6), Vector3(15, 0, 0), "back", "cross", "plant", "stand"],
		[2.19, Vector3(0, 0, 0), 0, Vector3(-5, 1, 0), Vector3(-6, 2, -2), "side", "grip", "stand", "stand"]
	],
	"frontier": [
		[0, Vector3(1, 0.55, -0.32), -67, Vector3(10, 8, -5), Vector3(-3, 22, 2), "rein", "rope", "saddle", "saddle"],
		[0.49, Vector3(0.55, 0.63, -0.26), -65, Vector3(3, 0, 7), Vector3(-7, 24, -3), "rein", "rope", "saddle", "saddle"],
		[1.05, Vector3(-0.03, 0.56, -0.2), -61, Vector3(-3, 9, -4), Vector3(-5, 22, 3), "rein", "rope", "saddle", "saddle"],
		[1.44, Vector3(-0.26, 0.56, -0.17), -57, Vector3(12, 12, 9), Vector3(9, 22, -3), "rein", "rope", "saddle", "saddle"],
		[1.77, Vector3(-0.14, 0.78, -0.02), -40, Vector3(24, 17, -20), Vector3(6, 17, 8), "lowgrip", "side", "saddle", "over"],
		[2.08, Vector3(0.2, 0.39, 0.26), -21, Vector3(9, 21, -12), Vector3(-7, 12, 4), "side", "side", "fold", "stride"],
		[2.34, Vector3(0.25, -0.24, 0.28), -8, Vector3(26, 6, 7), Vector3(8, -1, -4), "back", "lowgrip", "brake", "plant"],
		[2.82, Vector3(0.06, 0, 0.06), -15, Vector3(-3, 7, -4), Vector3(12, 13, -6), "waist", "brim", "stand", "stand"],
		[3.22, Vector3(0, 0, 0), -8, Vector3(-3, 2, -1), Vector3(-6, 6, -1), "waist", "brim", "stand", "stand"]
	]
}
