class_name Progression
## Experiência e nível do herói (Módulo 9, RF-85). O nível não é salvo: sai da
## experiência por esta tabela, então mudar a tabela não estraga um save.

## Experiência mínima de cada nível (o índice 0 é o nível 1).
const LEVELS := [0, 40, 100, 180, 280, 400, 540, 700, 880, 1080]
## Teto da experiência no save.
const MAX_XP := 100000
## Experiência da vitória por tipo de duelo.
const DUEL_XP := {"rival": 30, "guardian": 60}
const BASE_ENERGY := 10
const ENERGY_PER_LEVEL := 2


static func level_of(xp: int) -> int:
	var level := 1
	for i in LEVELS.size():
		if xp >= LEVELS[i]:
			level = i + 1
	return level


static func max_level() -> int:
	return LEVELS.size()


## Energia máxima do herói no nível [param level].
static func max_energy(level: int) -> int:
	return BASE_ENERGY + ENERGY_PER_LEVEL * (clampi(level, 1, max_level()) - 1)


## Experiência que falta para o próximo nível (0 no último).
static func to_next(xp: int) -> int:
	var level := level_of(xp)
	if level >= max_level():
		return 0
	return LEVELS[level] - xp


static func clamp_xp(xp: int) -> int:
	return clampi(xp, 0, MAX_XP)
