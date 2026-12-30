class_name Waves
## Wave sizes, difficulty curves and composition.

const LAST := 50
const FIRST_COUNT := 10
const LAST_COUNT := 1_000_000


## 10 enemies in wave 1, exactly 1,000,000 in wave 50. Growth is steepest at the start.
static func count(wave: int) -> int:
	if wave >= LAST:
		return LAST_COUNT
	return roundi(FIRST_COUNT * pow(float(LAST_COUNT) / FIRST_COUNT, pow((wave - 1.0) / (LAST - 1.0), 0.72)))


## Wave n is worth n souls: 1 for the first, 2 for the second...
static func souls(waves_done: int) -> int:
	@warning_ignore("integer_division")
	return waves_done * (waves_done + 1) / 2


static func hp_mult(wave: int) -> float:
	return pow(1.18, wave - 1)


static func dmg_mult(wave: int) -> float:
	return pow(1.065, wave - 1)


static func speed_mult(wave: int) -> float:
	return 1.0 + 0.35 * (wave - 1.0) / (LAST - 1.0)


## Prices follow the gold a wave brings in, a little more slowly.
static func price_mult(wave: int) -> float:
	return pow(count(mini(wave, LAST)) / float(FIRST_COUNT), 0.74)


## How many enemies of each class the wave holds. The sum is exactly count(wave).
static func compose(wave: int, run_seed: int) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, wave])
	var unlocked: Array[int] = []
	var picked: Array[int] = []
	for id in Bestiary.LIST.size():
		if Bestiary.LIST[id].wave <= wave:
			unlocked.append(id)
			if Bestiary.LIST[id].wave == wave:
				picked.append(id) # newcomers always show up in their first wave
	@warning_ignore("integer_division")
	var wanted := unlocked.size() if wave >= LAST else mini(unlocked.size(), 3 + wave / 5)
	# A front-line class guarantees that no wave is only specialists.
	var front := unlocked.filter(func(i): return Bestiary.LIST[i].weight >= 0.8)
	var first: int = front[rng.randi() % front.size()]
	if not first in picked:
		picked.append(first)
	while picked.size() < wanted:
		var id: int = unlocked[rng.randi() % unlocked.size()]
		if not id in picked:
			picked.append(id)

	var total := count(wave)
	var weights := 0.0
	var share := {}
	for id in picked:
		share[id] = Bestiary.LIST[id].weight * rng.randf_range(0.7, 1.4)
		if Bestiary.LIST[id].wave == wave:
			share[id] = maxf(share[id], 0.12)
		weights += share[id]
	var result := PackedInt32Array()
	result.resize(Bestiary.LIST.size())
	var used := 0
	for id in picked:
		result[id] = mini(maxi(1, int(total * share[id] / weights)), total - used)
		used += result[id]
	result[first] += total - used
	return result
