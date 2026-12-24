extends SceneTree

const Route := preload("res://scripts/river_map.gd")
const Profile := preload("res://scripts/trial_progress.gd")
var game
var failed := false

func _initialize():
    run.call_deferred()

func verify(ok: bool, label: String):
    if not ok:
        print("FAIL ",label)
        failed = true

func step(count: int):
    for i in count:
        await physics_frame

func press(action: String):
    Input.action_press(action)
    await step(2)
    Input.action_release(action)

func thumb(index: int, key: String, down: bool, canceled:=false):
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = game.ui.get_node(key).get_global_rect().get_center()
    event.pressed = down
    event.canceled = canceled
    root.push_input(event,true)

func glide(index: int, key: String, offset:=Vector2.ZERO):
    var event := InputEventScreenDrag.new()
    event.index = index
    event.position = game.ui.get_node(key).get_global_rect().get_center()+offset
    root.push_input(event,true)

func check_thumb():
    thumb(1,"jump",true)
    glide(1,"attack")
    verify(not Input.is_action_pressed("attack"),"No grounded roll")
    await step(9)
    verify(game.ui._can_fly and not game.ui._can_step,"Air hint before learning cloud step")
    var actor: Dictionary = game.fight.enemies[0]
    var previous_at: Vector2 = actor.at
    var button: Button = game.ui.get_node("attack")
    actor.at = game.get_viewport().canvas_transform.affine_inverse()*button.get_global_rect().get_center()+Vector2(0,64)
    game._hud()
    verify(button.modulate.a>=0.61 and button.modulate.a<0.7,"Ready fist remains visible over enemy")
    actor.at = previous_at
    glide(1,"skill")
    glide(1,"attack",Vector2(-58,0))
    verify(not Input.is_action_pressed("attack") and not Input.is_action_pressed("skill"),"No scroll or rim activation")
    var before: int = game.swing
    glide(1,"attack")
    glide(1,"jump")
    glide(1,"attack")
    verify(Input.is_action_pressed("attack") and not Input.is_action_pressed("jump"),"Thumb rolls only once")
    thumb(1,"attack",false,true)
    await step(5)
    verify(not Input.is_action_pressed("attack") and game.swing==before+1 and game.dash>0,"Cancellation releases transferred finger")
    await step(80)
    verify(game.player.sprite.scale==Vector2.ONE*0.5 and game.landing==0,"Landing recovers neutral pose")
    thumb(1,"jump",true)
    await step(6)
    thumb(2,"attack",true)
    glide(1,"attack")
    thumb(1,"jump",false)
    verify(Input.is_action_pressed("attack"),"No stealing another thumb")
    thumb(2,"attack",false)
    await step(4)

func run():
    change_scene_to_file("res://scenes/main/river.tscn")
    await scene_changed
    game = current_scene
    verify(game.letter.visible and game.letter.page=="start" and paused,"Opening letter")
    await step(15)
    verify(game.elapsed==0,"Story excluded from time")
    game.letter.finish()
    await step(12)
    var hero = game.player
    verify(hero.is_on_floor() and game.dash_ready, "Start on rock")
    await check_thumb()
    game.enter(Route.BANK)
    await step(12)
    var floor_y: float = hero.position.y
    game.slow = 0.06
    await press("jump")
    await step(25)
    var short_height: float = floor_y-hero.position.y
    verify(short_height>75 and short_height<130, "Short jump queued in hit stop")
    await step(40)
    Input.action_press("jump")
    await step(30)
    Input.action_release("jump")
    verify(floor_y-hero.position.y>170 and hero.position.y<floor_y-short_height-40, "Hold for high jump")
    await step(45)
    game.slow = 0.06
    var swing_before: int = game.swing
    Input.action_press("move_left")
    await press("attack")
    Input.action_release("move_left")
    await step(20)
    verify(game.swing==swing_before+1, "Hit stop buffers exactly one punch")
    verify(game.facing==-1, "Buffered strike keeps the intended direction")
    Input.action_press("move_right")
    await step(2)
    Input.action_release("move_right")
    await press("jump")
    await step(18)
    var x: float = hero.position.x
    await press("attack")
    await step(13)
    verify(hero.position.x-x>205 and not game.dash_ready, "Air strike")
    await press("attack")
    verify(game.dash==0, "Cannot reuse dash")
    await step(65)
    verify(game.dash_ready and hero.is_on_floor(), "Landing refresh")
    var start: float = game.elapsed
    game._action("pause")
    await step(20)
    verify(game.elapsed==start and paused,"Pause freezes")
    game.menu._select(2)
    game.menu._select(0)
    verify(game.letter.visible and game.letter.page=="album","Open album from bag")
    game.letter.finish()
    verify(game.menu.mode=="pause" and paused and game.elapsed==start,"Album returns to pause")
    game.menu._select(0)
    await step(6)
    # Optional challenge must be reversible, including a cold start partway in.
    var before: Vector2 = hero.position
    game._visit_poem(0)
    await step(7)
    var interrupted := Profile.new()
    interrupted.read(game.profile.file)
    verify(interrupted.data.has("river") and interrupted.data.river.zone==Route.BANK, "Pocket cannot strand a save")
    game._action("pause")
    game.menu._select(1)
    await step(5)
    verify(game.zone==Route.BANK and game.paper==0 and hero.position.distance_to(before)<2,"Leave pocket without reward")
    game._visit_poem(0)
    game._leave_poem(true)
    await step(5)
    verify(game.page_count()==1 and game._poem_at_feet()<0,"First poem award")
    hero.position.y=820
    await step(4)
    verify(game.saved_by_cloud and game.hits==0 and hero.health==5, "One cloud rescue")
    game.enter(Route.FORK)
    verify(game.locked(Route.RIDGE) and not game.locked(Route.SKY) and not game.locked(Route.CAVE),"Branch choice")
    game.arts = Route.CLOUD
    verify(game.locked(Route.RIDGE) and game.locked(Route.SKY),"Partial key")
    game.enter(Route.SKY)
    await step(8)
    game._read_stone(1)
    verify(game.verse_step==0,"Wrong stone cannot skip the first phrase")
    game._read_stone(0)
    game._read_stone(0)
    verify(game.verse_step==1,"Duplicate stone cannot skip a phrase")
    game._stand()
    verify(game.verse_step==0 and not game.sailing,"Verse reset on respawn")
    var mask: Dictionary = game.fight.enemies[0]
    hero.position = Vector2(1180,351)
    await step(6)
    verify(mask.phase=="crouch" and mask.face==-1,"Mask telegraphs direction")
    hero.position = Vector2(1510,351)
    await step(36)
    verify(mask.phase=="lunge" and mask.at.x<mask.home,"Mask rush locks aim")
    await step(26)
    verify(mask.phase=="retreat","Mask has recovery")
    game.enter(Route.CAVE)
    await step(10)
    var enemy: Dictionary = game.fight.enemies[0]
    game.fight.shots.append({"pos":hero.position+Vector2(90,-62),"vx":-270,"team":-1,"life":2.0,"source":enemy})
    await press("attack")
    verify(game.fight.counters==1 and game.fight.shots[0].team==1,"Punch reflects")
    # Exercise the detour with missing health, then revisit its trigger.
    game.enter(Route.CAVE)
    hero.position = Vector2(2090,247)
    hero.health = 2
    await step(10)
    verify(hero.health==5 and game.flag==1 and game.spawn==Vector2(2040,571), "High path unlocks safe lower checkpoint")
    hero.health = 3
    await step(3)
    verify(hero.health==3 and game.taken.count("cave_light")==1, "No repeat healing")
    game._stand()
    await step(8)
    verify(hero.is_on_floor() and hero.position.y>560,"Return to lower path")
    hero.health = game.MAX_HP  # Returning through a bell gate restores health.
    game.arts = 3
    game.paper = 0
    game.enter(Route.RIDGE,1)
    await step(8)
    verify(hero.position.x==2520 and hero.is_on_floor(),"Ridge flag")
    hero.position.y = 815
    await step(8)
    verify(game.falls==1 and hero.position.x==2520 and hero.health==4,"Water retry")
    game._action("pause")
    var saved := Profile.new()
    saved.read(game.profile.file)
    verify(saved.data.has("river") and saved.data.river.flag==1 and saved.data.river.arts==3, "River persistence")
    if saved.data.has("river"):
        saved.data.river.zone = 99
        verify(not Profile._valid_river(saved.data.river),"Reject missing room")
    game.menu._select(0)
    reload_current_scene()
    await scene_changed
    game = current_scene
    hero = game.player
    await step(8)
    verify(not game.letter.visible and game.album==1,"Resume preserves verse without replay")
    verify(game.zone==Route.RIDGE and game.flag==1 and game.arts==3 and hero.health==4,"Reload restores route")
    hero.position = Vector2(5130,547)
    await step(8)
    verify(game.flag==3 and game.spawn.x==5130,"Later lamp works without middle lamp")
    game._fall()
    await step(5)
    verify(hero.position.x==5130,"Kite lamp recovery")
    verify(game.falls==2,"Count missed landing")
    hero.position = Vector2(5550,247)
    hero.velocity = Vector2.UP*100
    await step(2)
    game.dash = 0.1
    game._gather()
    verify(game.kite_step==1,"First kite starts relay")
    await step(76)
    verify(hero.is_on_floor() and hero.position.x>5440 and hero.position.x<5720 and game.kite_step==0,"Bridge catches missed relay")
    verify(not "sky_kites" in game.taken and game.falls==2,"No reward or retry on bridge")
    game.enter(Route.RIDGE,3)
    await step(5)
    hero.position = Vector2(5960,247)
    hero.velocity = Vector2.UP*100
    await step(2)
    game.dash = 0.1
    game._gather()
    verify(game.kite_step==0,"Cannot start with second kite")
    for i in 3:
        hero.position = Vector2(game.area.kites[i][0],247)
        game.dash = 0
        game._gather()
        verify(game.kite_step==i,"Touch alone does not strike kite")
        game.dash = 0.1
        game._gather()
        verify(game.kite_step==i+1 and game.dash_ready and game.dash==0,"Kite resets dash")
    reload_current_scene()
    await scene_changed
    game = current_scene
    hero = game.player
    await step(8)
    verify(game.flag==3 and "sky_kites" in game.taken and not game.kite_guard,"Reload kite reward at fork")
    game.enter(Route.BEAST)
    await step(10)
    game.hurt(1)
    verify(game.kite_guard,"Spawn protection takes priority")
    game.shield = 0
    var initial: int = hero.health
    var old_hits: int = game.hits
    game.hurt(1)
    verify(not game.kite_guard and hero.health==initial and game.hits==old_hits,"Kite absorbs first hit")
    game.shield = 0
    game.hurt(1)
    verify(hero.health==initial-1 and game.hits==old_hits+1,"No second free hit")
    game.enter(Route.BEAST)
    verify(game.kite_guard,"Kite guard resets for new encounter")
    game.taken.erase("sky_kites")
    game.enter(Route.BEAST)
    await step(10)
    game.dew = 0
    hero.health = 2
    hero.position = Vector2(545,458)
    await step(9)
    verify(game.bells.size()==1 and hero.health==2,"First bell only once")
    hero.position = Vector2(1077,458)
    await step(9)
    verify(game.bells.size()==2 and hero.health==4 and game.shield>3,"Bell pair heals")
    hero.health = 3
    hero.position = Vector2(545,458)
    await step(9)
    verify(hero.health==3,"No repeated heal")
    game.enter(Route.BEAST)
    await step(10)
    verify(game.bells.is_empty(),"Fresh bells on retry")
    var lion: Dictionary = game.fight.enemies[0]
    lion.phase = "rush"
    game.facing = 1
    verify(not game.fight.parry(),"No distant parry")
    lion.at.x = hero.position.x+250
    game.facing = -1
    verify(not game.fight.parry(),"No backwards parry")
    game.facing = 1
    hero.position.y -= 155
    verify(not game.fight.parry(),"No upper terrace parry")
    hero.position.y += 155
    game.cooldown = 0
    await press("attack")
    verify(not game.hit_marks.is_empty() and game.hit_marks[-1].big,"Heavy contact mark")
    verify(lion.phase=="open" and lion.hp==11 and game.fight.shots.is_empty(),"Ground counter replaces projectile")
    verify(game.fight.parries==1 and not game.fight.parry(),"Single counter per rush")
    lion.phase = "rush"
    lion.face = 1
    lion.at.x = hero.position.x-185
    game.facing = -1
    game.strong = true
    verify(game.fight.parry() and lion.hp==7 and lion.phase=="roar","Charged reverse parry triggers second style")
    verify(not game.fight.parry(),"No parry during roar")
    game.strong = false
    game.enter(Route.BEAST)
    await step(10)
    lion = game.fight.enemies[0]
    verify(game.fight.parries==0 and game.hit_marks.is_empty(),"Reset parry and hit feedback")
    game.fight._damage(lion,99,true)
    verify(game.fight.phase_two and lion.hp==7 and game.fight.guarded(),"Mandatory second style")
    game.shield = 0
    var before_wave: int = hero.health
    await step(48)
    verify(lion.phase=="roar" and hero.health==before_wave,"Roar telegraphs before damage")
    await step(85)
    verify(game.fight.surge_hit and hero.health==before_wave-1,"Ground wave hits once")
    game.enter(Route.FLOOD)
    await step(10)
    verify(not game.fight.surge_hit and not game.wave_started,"Encounter reset")
    var wall_start: float = game.wall
    await step(40)
    verify(game.wall==wall_start,"Wait safely before chase")
    game.wall = 2040
    hero.position = Vector2(2480,503)
    hero.velocity = Vector2.DOWN*100
    await step(4)
    verify(game.drum_wind and game.wall<1880 and hero.velocity.y<0,"Red drum pushes tide away")
    game.wall = 1830
    hero.position = Vector2(2480,503)
    hero.velocity = Vector2.DOWN*100
    await step(4)
    verify(game.wall>=1830,"Drum cannot farm distance")
    game.enter(Route.FLOOD)
    await step(8)
    verify(not game.drum_wind and game.chase_stage==0,"Restart clears drum and phase")
    for phase in [1,2,3]:
        hero.position.x = [0,500,1810,3200][phase]
        game.wall = hero.position.x-420
        game.wave_grace = 0
        var old_wall: float = game.wall
        game._chase(0.1)
        verify(game.chase_stage==phase and is_equal_approx(game.wall-old_wall,game.TIDE_SPEED[phase]*0.1),"Chase pace")
    hero.position.x = 1700
    game.wall = 1100
    game._chase(0.1)
    verify(game.chase_stage==3,"No stage regression")
    hero.position = Vector2(3500,337)
    game._gather()
    verify(game.tide_braked and game.wave_grace>0.8,"Wind pearl buys time")
    var before_freeze: float = game.wall
    await step(8)
    verify(game.wall==before_freeze and game.wave_grace<0.88,"Wave stops but timer runs")
    game.spent.clear()
    game.wave_grace = 0
    game._gather()
    verify(game.wave_grace==0,"No repeat tide freeze")
    game.enter(Route.FLOOD)
    await step(10)
    verify(game.chase_stage==0 and not game.drum_wind and not game.tide_braked and not game.tide_close,"Chase retry clears warning")
    game.wall = hero.position.x-230
    await step(2)
    verify(game.tide_close,"Warn before contact")
    game.wall = hero.position.x-325
    await step(2)
    verify(game.tide_close,"Avoid warning flicker")
    game.wall = hero.position.x-450
    await step(2)
    verify(not game.tide_close,"Clear warning after escape")
    game.wall = hero.position.x
    await step(6)
    verify(game.zone==Route.FLOOD and game.falls==3 and not game.wave_started,"Flood local retry")
    game.fight.send(hero.position,1,false)
    game._win()
    verify(game.fight.shots.is_empty(),"No frozen attacks at arrival")
    verify(game.finished and game.profile.data.river.best>0 and not game.profile.data.river.has("zone"),"Final save")
    var result_time: float = game.elapsed
    var release := InputEventScreenTouch.new()
    release.pressed = true
    game._input(release)
    verify(not game.letter.visible,"Ignore boarding tap")
    await step(25)
    release.pressed = false
    game._input(release)
    verify(not game.letter.visible and game.arrival>0.25 and game.elapsed==result_time,"Arrival stops timer")
    var tap := InputEventScreenTouch.new()
    tap.pressed = true
    game._input(tap)
    verify(game.letter.visible and game.letter.page=="end","Skip arrival to letter")
    var final_save := Profile.new()
    final_save.read(game.profile.file)
    verify(final_save.data.river.album==1 and not final_save.data.river.has("zone"),"Album survives delivery")
    var legacy: Dictionary = final_save.data.river.duplicate()
    legacy.erase("album")
    verify(Profile._valid_river(legacy),"Legacy save without album")
    legacy.album = 16.0
    verify(not Profile._valid_river(legacy),"Reject invalid album")
    game.letter.finish()
    game.menu._select(2)
    verify(game.letter.visible and game.letter.page=="album","Read album")
    game.letter.finish()
    game.menu._select(0)
    await scene_changed
    game = current_scene
    await step(5)
    verify(game.album==1 and game.paper==0 and not game.letter.visible,"New run keeps album only")
    print("River checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)
