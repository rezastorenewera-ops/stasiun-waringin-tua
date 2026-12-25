extends RefCounted
## Timings taken over from the film: [seconds, value] pairs.
# the lamp over the door gives up, as somebody walks under it
const DOOR := [[5.95, 1.0], [5.99, 0.35], [6.05, 0.92], [6.12, 1.0], [6.38, 1.0], [6.42, 0.18], [6.50, 0.62], [6.55, 0.12], [6.62, 0.85], [6.70, 0.95], [6.78, 0.10], [6.92, 0.07], [7.02, 0.34], [7.08, 0.07], [7.6, 0.05], [8.72, 0.03], [8.76, 0.12], [8.84, 0.025], [10.0, 0.010], [12.5, 0.006], [14.10, 0.006], [14.16, 0.075], [14.22, 0.02], [14.34, 0.10], [14.62, 0.085], [14.68, 0.03], [14.74, 0.11], [15.10, 0.10], [15.16, 0.045], [15.9, 0.03], [16.6, 0.006]]
# the flashlight's cell loses contact, and finds it again
const CELL := [[13.05, 1.0], [13.09, 0.45], [13.17, 0.80], [13.22, 1.0], [13.52, 1.0], [13.55, 0.22], [13.61, 0.30], [13.65, 0.95], [13.80, 0.80], [13.86, 0.0], [15.51, 0.0], [15.53, 0.65], [15.57, 0.08], [15.63, 0.10], [15.66, 1.0]]
const CELL_DEAD := 13.9
static func at(k: Array, t: float) -> float:
	if t <= k[0][0]: return k[0][1]
	for i in range(1, k.size()):
		if t < k[i][0]: return lerpf(k[i - 1][1], k[i][1], clampf((t - k[i - 1][0]) / (k[i][0] - k[i - 1][0]), 0.0, 1.0))
	return k[-1][1]
static func smooth(u: float) -> float: u = clampf(u, 0.0, 1.0); return u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
