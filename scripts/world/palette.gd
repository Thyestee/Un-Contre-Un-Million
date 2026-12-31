class_name Palette
## The twelve colours of the whole game. Everything else is a lighter, darker or mixed version of
## these: muted for the scenery, saturated for what matters (enemies, weapons, loot).

const INK := Color("1d1826")
const BONE := Color("f1e6ca")
const STONE := Color("8d8a94")
const STEEL := Color("66758c")
const WOOD := Color("7d5236")
const FLESH := Color("d79a72")
const MOSS := Color("6f8455")
const GREEN := Color("6fb63a")
const RED := Color("d9452f")
const GOLD := Color("f7b93b")
const CYAN := Color("55c8e8")
const VIOLET := Color("8a55b8")

const ALL := [INK, BONE, STONE, STEEL, WOOD, FLESH, MOSS, GREEN, RED, GOLD, CYAN, VIOLET]
# What spurts out of goblins, orcs, ogres, skeletons and zombies.
const BLOOD := [Color("8f1210"), Color("7a0f0d"), Color("96140f"), Color("d8cba6"), Color("4b5a1c")]
