class_name Tale
extends Node
## The story: what Gran and the others say, what to do next, and the one in the glade.
var main: Node
var w: World
var life: Life
var uni: Steed
var uni_t := 0.0
var trust := 0.0
var fence: Array = []
func _init(m: Node) -> void: main = m; w = Game.world; life = m.life
var n: int:
	get: return Game.S.story
	set(v): Game.S.story = v; Game.dirty = true
const GOALS := ["Talk to Gran, in the yard", "Groom Biscuit, in the big barn", "Fetch feed for Biscuit from the feed room", "Get on Biscuit, and ride", "Ride to Willowmere Stud, or use the map", "Choose your foal at Willowmere", "Settle {foal} in: fetch some feed", "The day is done. Go to bed, in the house", "Enter a class at Thistlewick showground", "Win a rosette", "Look after {foal} every day until it is big enough to ride", "Ride {foal} for the first time", "Win a medal at National level", "Win a medal at World level", ""]
func foal() -> Dictionary:
	for q in Game.S.horses: if q.id != 1: return q      # Biscuit is always the first; a foal may well be given his name
	return {}
func goal() -> String:
	if n >= GOALS.size(): return ""
	return GOALS[n].replace("{foal}", foal().get("name", "your foal"))
func marks() -> Array:
	if not Game.set_.hints: return []
	var o := []; var b: Steed = life.herd.get(1); var f: Steed = life.herd.get(foal().get("id", -1)); var at := Vector3.INF
	match n:
		0: at = life.folk.gran.position + Vector3(0, 2.1, 0)
		1, 3: if b and main.pl.steed != b: at = b.position + Vector3(0, 2.4, 0)
		2: at = b.position + Vector3(0, 2.4, 0) if main.pl.hold != "" else spot("feed")
		4: at = life.folk.hettie.position + Vector3(0, 2.3, 0)
		5: at = life.folk.hettie.position + Vector3(0, 2.3, 0)
		6: if f: at = f.position + Vector3(0, 1.7, 0) if main.pl.hold != "" else spot("feed")
		7: at = spot("home")
		8, 9: at = spot("show")
		11: if f and main.pl.steed != f: at = f.position + Vector3(0, 2.4, 0)
	if at != Vector3.INF: o.append({"at": at, "col": Ui.GOLD, "fill": true})
	return o
func spot(k: String) -> Vector3:
	for q in w.places.spots: if q[0] == k: return q[1] + Vector3(0, 2.2, 0)
	return Vector3.INF
static func biscuit() -> Dictionary: var l := Horse.fresh(); l.merge({"breed": "cob", "coat": "palomino", "patch": 1, "patch_k": .42, "face": "Blaze", "socks": ["stocking", "stocking", "stocking", "stocking"], "mane": 1, "mane_len": 1.0, "seed": 12, "tack": Tack.bare()}, true); return l
func begin() -> void:
	practice()
	if Game.S.jobs.get("lost", []).size(): _lost()
	if Game.S.horses.is_empty():
		var l := biscuit(); var b = Game.add_horse("Biscuit", l, 1.0); b.bond = 55.0; b.clean = 38.0; b.food = 45.0; b.skill = {"speed": 12.0, "stamina": 20.0, "jump": 12.0, "agility": 14.0, "manners": 40.0}; b.gear = {"pad": "b8505f", "trim": "f6ead6", "leather": "chestnut"}; Game.S.on = 0; life.bring(b)
	if n == 0: await main.wait(2.0); main.hud.say_hint("{move} walk    {look} look round    {go} run", 9.0)
## horses an old version forgot: she says again what they are called
func _lost() -> void:
	await main.wait(1.5); await main.talk.say("", ["An older version of the game lost your horses' names and looks. I am so sorry.", "Please name them again. Here are 1500 coins, to make up for it a little."]); Game.earn(1500)
	while Game.S.jobs.lost.size():
		var q: Dictionary = Game.by_id(int(Game.S.jobs.lost.pop_front())); if q.is_empty(): continue
		main.menu.naming = q; main.menu.open("name"); while main.menu.is_open(): await get_tree().process_frame
	Game.S.jobs.erase("lost"); Game.dirty = true; Game.save_game()
## a few poles in the arena at home, for whoever wants to try a jump
func practice() -> void:
	for q in [["rail", 34, 60, 0, .5], ["rail", 50, 72, 0, .65], ["planks", 34, 78, 0, .75], ["oxer", 50, 54, 0, .8], ["pole", 42, 66, 90, .16]]: var o := Hurdle.new(w, q[0], Vector2(q[1], q[2]), deg_to_rad(q[3]), q[4], .5 if q[0] == "oxer" else 0.0, 3.4, fence.size() + 1, 0); o.set_meta("practice", true); main.add_child(o); fence.append(o); o.over.connect(func(s: Steed, clean: bool): if s == main.pl.steed and main.contest == null: life.train(s, "jump", .5 if clean else .2); Game.S.jumped += 1; get_tree().create_timer(6.0).timeout.connect(o.mend))
var hint_ride := 0
## something was done: does the story go on?
func step(what: String, x: Variant = null) -> void:
	var b = x is Steed and x.D.id == 1; var mine = x is Steed and x.D == foal()
	match what:
		"groom": if n == 1 and b: n = 2; await say("gran", ["There, he looks like a horse again! Now his breakfast. The feed room is at the end of the barn.", "Hay for every day, oats for hard work. Carry it to him and he'll do the rest."])
		"feed":
			if n == 2 and b: n = 3; await say("gran", ["Lovely. He's yours to ride whenever you like, until you have one of your own. Which is what I wanted to talk about…", "Off you go, get on. Try him round the yard and over the poles in the arena."])
			elif n == 6 and mine: n = 7; await say("gran", ["Look at that. {foal} already knows who brings the food.", "Water, feed, a brush, clean straw, and a bit of a walk on the rope. Do that every day and you'll have a friend for life. Now off to bed with you."])
		"ride":
			if hint_ride == 0: hint_ride = 1; main.hud.say_hint("{move} ride that way    {go} canter, all the way for a gallop    {slow} slower    {jump} jump", 14.0); main.hud.say_hint("{alt} pat    {trick} show off    {mount} get off", 8.0)
			if n == 3 and b: n = 4; await main.wait(1.2); await say("gran", ["Now ride over to Willowmere and see Hettie. She has foals this spring, and I've had a word with her.", "One of them is for you. Follow the gold mark, or look at the map if you want to be there quickly."]); main.hud.say_hint("{map} map: go anywhere you know", 9.0)
			if n == 11 and mine: n = 12; await main.wait(2.0); await say("gran", ["Oh, love. I'm not crying, it's the hay.", "Your first ride on a horse you raised yourself. Now go and show the whole country."])
		"sleep":
			if n == 7: n = 8; await main.wait(3.0); await say("gran", ["Good morning! There's a show at Thistlewick today, and there is one every day until autumn.", "Biscuit knows the job. And they have a class for young ones on the rope, too."])
			if n == 10 and foal().size() and foal().look.age >= .68: n = 11; await main.wait(3.0); await say("gran", ["Have you looked at {foal} lately? All grown legs and big eyes.", "Strong enough for a saddle now. Shall we?"])
		"class":
			if n == 8: n = 9
			if n == 9 and x.medal > 0: n = 11 if foal().size() and foal().look.age >= .68 else 10; if "cress" not in Game.S.seen: Game.S.seen.append("cress"); pending = ["cressida", ["You're the girl from Larkmead. On *that*?", "Hm. A rosette is a rosette, I suppose. The next one is mine."]]
			if n == 12 and won_at() >= 2: n = 13; pending = ["cressida", ["All right. I've been practising since I was four, and you came out of a barn with a pony.", "I'd like to shake your hand. And then I'd like to beat you at the World."]]
			elif n == 13 and won_at() >= 4: n = 14; pending = ["gran", ["The World. My girl, at the World!", "Your grandfather always said Larkmead would have a champion one day. He thought it would be a horse. It was both of you."]]
## the highest level with a medal, whenever it was won: one from before the story asked for it counts too
func won_at() -> int:
	var b := -1
	for k in Game.S.medals:
		for i in Game.S.medals[k].size(): if Game.S.medals[k][i] > 0: b = maxi(b, i)
	return b
var pending := []
## after the results are closed
func after() -> void: if pending.size(): var p := pending; pending = []; await main.wait(.9); await say(p[0], p[1])
func say(k: String, l: Array) -> void: var f: Folk = life.folk[k]; await main.talk.say(f.name_, l.map(func(q): return q.replace("{foal}", foal().get("name", "Your foal"))), f if f.position.distance_to(main.pl.at()) < 12.0 else null)

const CHAT := {
	"gran": [["Biscuit was born in that very stall, you know. The night of the big storm.", "He's afraid of nothing but umbrellas."], ["A horse remembers who was kind to it. So do people, mostly."], ["When I was your age I rode to school. Uphill, both ways, and the pony was in a mood."], ["They say there's something white in the old glade, on clear nights. Your grandfather saw it once.", "He took an apple, and he walked. He never ran."], ["Don't gallop all the way. A tired horse jumps nothing."], ["If the straw is dirty the coat gets dirty. Do the stall first, then the brush."]],
	"hettie": [["Ears forward means happy. Ears flat back means: go away.", "It works for people too, if you look closely."], ["Thistle ponies turn on a coin. Thoroughbreds need a whole field, and an apology."], ["Come back when you have a few coins saved. I always have something nice in the back."]],
	"bramble": [["Bronze at any level opens the next one. We are not monsters."], ["In show jumping: look at the next fence before you've landed from this one."], ["Dressage is a conversation. Try not to shout."], ["On the racecourse, save something for the last bend. Everybody forgets, and then everybody complains."]],
	"cressida": [["My saddle cost more than your barn. I still fell off this morning."], ["You turn too late. I shouldn't be telling you that."], ["Do you ever just… ride? For no reason? I should like to try it."]],
	"dev": [["I do the fences, the roof and the tractor. The horses do the rest."], ["If you whistle, your horse comes. Give it a moment, it's thinking about it."], ["The round pen's good for young ones. Walk them round on the rope and they learn manners."], ["The river's shallow at the ford, below the bridge. Horses love it."]]}
func meet(f: Folk) -> void:
	if main.talk.on: return
	var k := f.key; var first: bool = not k in Game.S.met; if first: Game.S.met.append(k); Game.dirty = true
	if k == "gran" and n == 0:
		await main.talk.say("Gran", ["There you are, {me}! Up with the larks. That's how the farm got its name.", "I've been thinking. You've been mucking out other people's horses since you could hold a fork. It's time you had one of your own.", "But first show me you can still look after one. Biscuit's in the barn, and he's been rolling in something. Give him a good brush."], f); n = 1; main.hud.say_hint("{use} to do whatever the words offer", 8.0); return
	if k == "hettie" and n < 4: await main.talk.say("Hettie", ["You're up early! Your gran was asking for you. See her first, and then come back and see me."], f); return
	if k == "hettie" and n in [4, 5]:
		n = 5; await main.talk.say("Hettie", ["So you're the one! Your gran has talked about nothing else.", "They're all in here. Take your time. You don't choose a foal, really. One of them looks at you, and that's that."], f); main.menu.open("foals"); return
	if k == "hettie":
		var i: int = await main.talk.ask("Hettie", "Come to look, or to chat?", ["See the horses for sale", "A foal from one of mine", "Just a chat", "Goodbye"], f)
		if i == 0: main.menu.open("foals"); return
		if i == 1:
			if Game.S.jobs.has("due"): await main.talk.say("Hettie", ["One at a time! " + life.due_text() + ". Go home and get the straw ready."], f); return
			else: main.menu.open("pair"); return
		if i == 3: return
	if k == "bramble":
		if first: await main.talk.say("Mr Bramble", ["Welcome to Thistlewick. I am the steward: I ring the bell, I count the faults, and I am never wrong.", "Fifteen kinds of class, five levels each, from the village green to the World. Win a medal at one level and the next will have you."], f)
		var i: int = await main.talk.ask("Mr Bramble", "What can I do for you?", ["See today's classes", "Any advice?", "Goodbye"], f)
		if i == 0: main.menu.open("classes"); return
		if i == 2: return
	if k == "dev" and first: await main.talk.say("Dev", ["Morning! I'm Dev. If it creaks, leaks or falls over, it's mine."], f); return
	if k == "cressida" and first: await main.talk.say("Cressida", ["Cressida Vane. You'll have seen the name on the winners' board. Several times."], f); return
	var l: Array = CHAT[k]; var c: int = Game.S.jobs.get("chat_" + k, 0); Game.S.jobs["chat_" + k] = c + 1; await main.talk.say(f.name_, l[c % l.size()], f)
func meet_dog() -> void:
	life.dog.fuss(); await main.talk.say("", ["Black and white, one ear up, and a tail that won't stop. No collar, no name."]); await main.talk.say("Gran", ["Oh, that one! He walked in behind the hay lorry a week ago and has been guarding the porch ever since.", "I think he's been waiting for you. You'd better give him a name."]); main.menu.naming = {"dog": true, "name": ""}; main.menu.open("name")
func dog_named() -> void: life.dog.dress(); life.dog.fuss(); life.dog.bark(2); main.hud.note("%s comes with you now" % Game.S.dog.name, "A collar and a coat of your choice: in the house")
func born(q: Dictionary) -> void:
	var s: Steed = life.herd[q.id]; await main.wait(2.6); await say("gran", ["Wake up, wake up! Come and see what's in the barn!", "All legs, and looking about as if it owns the place. Born an hour before the sun."]); Sound.play("nicker", Vector3.INF, -4.0); main.menu.naming = q; life.seen_ = s; main.menu.open("name"); step("sleep")
func offer(l: Array, p: Vector3) -> void:
	if n >= 5 and main.here == "stud": for f in life.foals: if f[1].front.distance_to(p) < 1.7: life.add(l, "use", "Look at this one", func(): main.menu.remember.foal = life.foals.find(f); main.menu.open("foals")); return
	if uni and uni.position.distance_to(p) < 2.9 and trust > .5: life.add(l, "use", "Hold out your hand", _friend)

# --- the glade, on a clear night ----------------------------------------------------------------------
func _process(dt: float) -> void:
	if main.phase != "play" or main.contest: return
	if main.here == "stud" and life.foals.is_empty() and n >= 4: life.make_foals()
	var glade: Vector3 = w.places.at(-330, -560); var d: float = main.pl.at().distance_to(glade); var night = w.dark() > .75 and life.rain < .1 and n >= 8 and not Game.S.unicorn
	if uni == null:
		if night and d < 95.0 and d > 26.0 and uni_t <= 0.0:
			uni = Steed.new(w, unicorn_look(1.0)); main.add_child(uni); uni.put(glade, PI * .3); uni.set_meta("own_mind", true); trust = 0.0; main.hud.note("Something white is standing in the glade", "", ); Sound.play("shimmer", glade, 0.0, 1.0, 80.0)
		uni_t -= dt; return
	var pl: Player = main.pl; var o := uni.position.distance_to(pl.at()); var loud := pl.mode == "ride" and pl.steed.speed > 2.4 or pl.speed > 3.4; uni.graze = 1.0 if o > 14.0 else 0.0; uni.h.anim.ears = Vector2(1, 1); var t := pl.at() - uni.position; var a := wrapf(atan2(-t.x, -t.z) - uni.yaw, -PI, PI); uni.h.anim.neck_yaw = clampf(a, -.9, .9) if o < 14.0 else 0.0; uni.drive(dt, Vector2.ZERO); if fmod(main.clock, .5) < dt: Fx.burst("shine", uni.position + Vector3(0, 1.2, 0), Vector3.UP, .4)
	if o < 16.0 and loud: gone += dt * 1.6
	else: gone = maxf(0.0, gone - dt * .3)
	if o < 5.0 and not loud: trust += dt * .35; if pl.speed < .2 and Input.get_connected_joypads().size() and fmod(main.clock, 1.0) < dt: main.ctl.rumble(.1, .0, .1)
	if o < 12.0 and "uni" not in Game.S.tips: Game.S.tips.append("uni"); main.hud.say_hint("Slowly…", 5.0)
	if gone > 1.0 or not night and w.dark() < .5 or d > 130.0: Fx.burst("shine", uni.position + Vector3(0, 1.2, 0), Vector3.UP, 2.0); if gone > 1.0: main.hud.note("It was gone before you could blink", "Another night, on foot, and slowly"); Sound.play("shimmer", uni.position, -4.0, .8)
	if gone > 1.0 or not night and w.dark() < .5 or d > 130.0: uni.queue_free(); uni = null; gone = 0.0; uni_t = 40.0
var gone := 0.0
static func unicorn_look(age: float) -> Dictionary: var l := Horse.fresh(); l.merge({"breed": "unicorn", "coat": "unicorn", "face": "None", "mane": 1, "mane_len": 1.0, "eye": "violet", "horn": true, "age": age, "seed": 77, "tack": Tack.bare()}, true); return l
func _friend() -> void:
	Sound.sting("sting"); Sound.play("shimmer", uni.position, 2.0); Fx.burst("shine", uni.position + Vector3(0, 1.4, 0), Vector3.UP, 2.4); var at := uni.position; var y := uni.yaw; uni.queue_free(); uni = null; Game.S.unicorn = true; await main.talk.say("", ["It puts its nose into your hand, warm as bread. And when you turn to go, it comes with you."]); var q = Game.add_horse("Moonlight", unicorn_look(1.0), 1.0); q.bond = 60.0; q.clean = 100.0; for k in q.skill: q.skill[k] = 25.0
	q.gear = {"pad": "8a6fd0", "trim": "f4efe2", "leather": "white", "glitter": true}; var s := life.bring(q); s.put(at, y); s.busy = "wait"; Game.S.on = Game.S.horses.size() - 1; main.menu.naming = q; main.menu.open("name")
