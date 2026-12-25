class_name DragonLink
extends Enemy
## One link of Ninelink, the bone dragon (bone_dragon.gd): a great rib-caged vertebra that
## follows the head along its trail. It is a target of its own with its own share of the
## dragon's health: break it and it bursts like a firecracker, and the body closes up behind
## it. The dragon places it every frame; it never walks.

const RED := Color(1.0, 0.36, 0.16)

var dragon: BoneDragon
var place := 0          # 0 right behind the head, counting back
var back := 0.0         # how far behind the head it hangs now, metres (eases to its place)
var h := 1.0            # its height now
var legs: MeshInstance3D
var tail: MeshInstance3D
var _k := 1.0


func _setup() -> void:
	die_sound = "crack"
	init_health(40.0)
	move_speed = 0.0
	contact_damage = 10.0
	drop_chance = 0.0
	knockback_scale = 0.0


## Called by the dragon right after it is made.
func dress(d: BoneDragon, i: int, k: float) -> void:
	dragon = d
	place = i
	_k = k
	radius = 0.5 * k
	center_height = 1.0
	var skin := LanternDress.sheet(false, "dragon")
	var parts := [[BoneDragon.part("Link"), skin, Vector3.ZERO, k]]
	if i == 1 or i == 5:
		parts.append([BoneDragon.part("Legs"), skin, Vector3.ZERO, k])
	visual = PartVisual.new()
	visual.outline_me = true
	visual.foe = true
	add_child(visual)
	var made := (visual as PartVisual).wear(parts)
	if made.size() > 1:
		legs = made[1]
	_add_blob()


## The dragon's tail fin hangs on the last link left.
func wear_tail() -> void:
	if tail != null or visual == null or dead:
		return
	tail = MeshInstance3D.new()
	tail.mesh = BoneDragon.part("Tail")
	tail.material_override = LanternDress.sheet(false, "dragon")
	tail.position = Vector3(0, 0.05, -0.62) * _k
	tail.scale = Vector3.ONE * _k * 1.1
	visual._model.add_child(tail)
	(visual as PartVisual).refit()


func display_name() -> String:
	return "Dragon Link"


## Dec 25 2026: a link is a twelfth of the dragon's health, not a skeleton. One Meteor broke
## seven of them at once and took 70% of the dragon before its first move.
func one_shots() -> bool:
	return false


func chunk_col() -> Color:
	return Color(0.96, 0.88, 0.7)


func coin_value() -> int:
	return 2


func ready_to_fight() -> bool:
	return dragon != null and is_instance_valid(dragon) and dragon.ready_to_fight() and BoneDragon.inside(global_position)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_STEP)
	if dead or dragon == null or not is_instance_valid(dragon):
		return
	_slow_left -= delta
	var hero := Game.hero
	if Game.state == Game.State.PLAYING and hero != null and not hero.dead and ready_to_fight() and dragon.awake():
		_touch(hero, delta)


func _touch(hero: Hero, delta: float) -> void:
	_contact_cooldown -= delta
	if _contact_cooldown > 0.0 or h > 2.3 or not hero.can_be_hit():
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	var reach := radius + hero.radius * 0.8
	if d.length_squared() < reach * reach:
		_contact_cooldown = 0.9
		Game.hit_source = BoneDragon.DISPLAY_NAME
		hero.take_damage(contact_damage, d, 8.0)


## A blow on a link is a blow on the dragon: several links struck by one swing count once in
## full (BoneDragon.share).
func take_damage(amount: float, direction: Vector3, _push: float, crit := false) -> void:
	if not can_be_hit():
		return
	if amount < Actor.KILL and dragon != null and is_instance_valid(dragon):
		amount *= dragon.share(self)
	var before := health
	var fallen := _crumbling   # (its own death sets it too)
	super.take_damage(amount, direction, 0.0, crit)
	if dragon != null and is_instance_valid(dragon) and not fallen:
		dragon.link_hurt(before - health)


## The head's hits wear the last link down; at nothing left it bursts too.
func drain(amount: float) -> float:
	if dead:
		return 0.0
	var took := minf(amount, health)
	health -= took
	if health <= 0.05:
		snap_off()
	return took


func snap_off() -> void:
	if dead:
		return
	health = 0.0
	dead = true
	_on_death()
	died.emit(self)


func freeze_solid(seconds: float) -> void:
	chill(seconds)


func stagger(_seconds: float) -> void:
	pass


func _on_death() -> void:
	var was_crumbling := _crumbling
	_crumbling = true   # (it bursts where it is; no thrown body)
	burst()
	super._on_death()
	if not was_crumbling and dragon != null and is_instance_valid(dragon):
		dragon.link_broke(self)


## A red paper firecracker of a bang: bones, embers and gold sparks.
func burst(big := 1.0) -> void:
	var at := global_position + Vector3.UP * maxf(h, 0.5)
	Fx.bone_chunks(at, int(9 * big), chunk_col())
	Fx._burst(at, int(16 * big), Color(1.0, 0.3, 0.12, 0.95), 0.26, 6.0, 0.7, 5.0)
	Fx._burst(at, int(12 * big), Color(1.0, 0.82, 0.35, 0.95), 0.18, 7.5, 0.9, 6.0)
	Fx.hit_burst(at, 2.4 * big, Color(1.0, 0.62, 0.25))
	Fx.shockwave(global_position, RED, 2.6 * big, 0.35)
	Sfx.play("boom", 0.6, 1.25)
	Sfx.play("crack", 0.8, 0.9 + randf() * 0.2)


## The dragon has fallen: the links go off one after another, tail first.
func crumble() -> void:
	if dead:
		return
	dead = true
	_crumbling = true
	Game.alive_enemies = maxi(0, Game.alive_enemies - 1)
	var wait := 0.12 + 0.11 * maxi(0, (dragon.links_left() if dragon != null and is_instance_valid(dragon) else 1) - 1 - place)
	get_tree().create_timer(wait, true, false, true).timeout.connect(func():
		if not is_instance_valid(self):
			return
		burst(1.1)
		if visual:
			visual.crumble()
		if _blob:
			_blob.visible = false
		queue_free())
