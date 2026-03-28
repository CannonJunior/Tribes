# StarterDeck.gd
# Provides a balanced 20-card starter deck for both players.
# Cards are constructed in code rather than loaded from .tres files,
# so the starter deck works before the card editor/registry is populated.
# Card IDs match .tres files in src/data/cards/ for consistency.
#
# Card taxonomy (ensuring variety):
#   4× Warrior       UNIT      2/3  cost 2   reliable fighter
#   3× Ranger        UNIT      3/1  cost 2   glass cannon
#   3× Healer        UNIT      0/2  cost 2   sustain
#   2× Watch Tower   STRUCTURE 0/4  cost 3   regen accelerator
#   4× Fireball      SPELL     —    cost 3   direct damage
#   2× Battle Cry    SPELL     —    cost 2   board buff
#   2× Mend          SPELL     —    cost 2   hero heal
class_name StarterDeck

static func build() -> Array[CardData]:
	var deck: Array[CardData] = []
	for _i in range(4): deck.append(_warrior())
	for _i in range(3): deck.append(_ranger())
	for _i in range(3): deck.append(_healer())
	for _i in range(2): deck.append(_watch_tower())
	for _i in range(4): deck.append(_fireball())
	for _i in range(2): deck.append(_battle_cry())
	for _i in range(2): deck.append(_mend())
	return deck

static func _warrior() -> CardData:
	var c := CardData.new()
	c.id = "warrior_01"
	c.display_name = "Warrior"
	c.description = "A steadfast melee fighter."
	c.resource_cost = 2.0
	c.card_type = CardData.CardType.UNIT
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = 2
	c.health = 3
	c.synergizes_with = ["battle_cry"]  # Battle Cry gets a discount after a Warrior
	return c

static func _ranger() -> CardData:
	var c := CardData.new()
	c.id = "ranger_01"
	c.display_name = "Ranger"
	c.description = "Strikes hard but falls quickly."
	c.resource_cost = 2.0
	c.card_type = CardData.CardType.UNIT
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = 3
	c.health = 1
	return c

static func _healer() -> CardData:
	var c := CardData.new()
	c.id = "healer_01"
	c.display_name = "Healer"
	c.description = "Restores 2 HP to your hero on play."
	c.resource_cost = 2.0
	c.card_type = CardData.CardType.UNIT
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = 0
	c.health = 2
	var heal := HealEffect.new()
	heal.amount = 2
	heal.target_mode = CardData.TargetMode.FRIENDLY_PLAYER
	c.effects.append(heal)
	return c

static func _watch_tower() -> CardData:
	var c := CardData.new()
	c.id = "watch_tower_01"
	c.display_name = "Watch Tower"
	c.description = "A structure that boosts your resource income."
	c.resource_cost = 3.0
	c.card_type = CardData.CardType.STRUCTURE
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = 0
	c.health = 4
	var regen := ResourceEffect.new()
	regen.amount = 0.5
	regen.target_player = -1  # Owner
	c.effects.append(regen)
	return c

static func _fireball() -> CardData:
	var c := CardData.new()
	c.id = "fireball_01"
	c.display_name = "Fireball"
	c.description = "Deal 3 damage to the enemy hero."
	c.resource_cost = 3.0
	c.card_type = CardData.CardType.SPELL
	c.play_zone = CardData.ZoneType.IMMEDIATE
	c.synergizes_with = ["fireball_01"]  # Back-to-back fireballs chain at a discount
	var dmg := DamageEffect.new()
	dmg.amount = 3
	dmg.target_mode = CardData.TargetMode.ENEMY_PLAYER
	c.effects.append(dmg)
	return c

static func _battle_cry() -> CardData:
	var c := CardData.new()
	c.id = "battle_cry"
	c.display_name = "Battle Cry"
	c.description = "All friendly units gain +1 Attack."
	c.resource_cost = 2.0
	c.card_type = CardData.CardType.SPELL
	c.play_zone = CardData.ZoneType.IMMEDIATE
	var buff := BuffEffect.new()
	buff.stat = BuffEffect.StatTarget.ATTACK
	buff.amount = 1
	buff.duration = 0.0       # Permanent buff
	buff.target_mode = CardData.TargetMode.ALL_FRIENDLIES
	c.effects.append(buff)
	return c

static func _mend() -> CardData:
	var c := CardData.new()
	c.id = "mend_01"
	c.display_name = "Mend"
	c.description = "Restore 4 HP to your hero."
	c.resource_cost = 2.0
	c.card_type = CardData.CardType.SPELL
	c.play_zone = CardData.ZoneType.IMMEDIATE
	var heal := HealEffect.new()
	heal.amount = 4
	heal.target_mode = CardData.TargetMode.FRIENDLY_PLAYER
	c.effects.append(heal)
	return c
