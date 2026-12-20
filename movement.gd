extends RefCounted

var hint:Label3D
var pulse={}
var wheel=0
var repeat=0.0
var old_x=false
var used=false
var chosen=0
var recenter=false
var crouch_time=0.0
var suppress_b=false
var stick_time=0.0
var kick_pending=false
var kick_blocked=false

func setup(head):
    hint=Label3D.new()
    hint.outline_render_priority=6
    hint.render_priority=10
    hint.font_size=32
    hint.outline_size=8
    hint.pixel_size=0.00072
    hint.no_depth_test=true
    hint.modulate=Color.WHITE
    hint.position=Vector3(0,-0.22,-0.92)
    head.add_child(hint)
    hint.hide()

func clear(touch):
    for key in pulse: touch.action(key,false)
    pulse.clear()
    touch.hud.selected=-1
    stick_time=0.0
    kick_pending=false
    kick_blocked=false
    if is_instance_valid(hint): hint.hide()
    old_x=false
    used=false
    chosen=0
    wheel=0
    repeat=0
    recenter=false
    crouch_time=0

func tap(touch,key):
    if pulse.has(key): return
    touch.action(key,true)
    pulse[key]=0.065

func direction(stick):
    if abs(stick.y)>=abs(stick.x): return 1 if stick.y>0 else 3
    return 2 if stick.x>0 else 4

func turn_and_select(touch,body,stick,x,combo,dt):
    for key in pulse.keys():
        pulse[key]-=dt
        if pulse[key]<=0:
            touch.action(key,false)
            pulse.erase(key)
    if x:
        if not old_x:
            chosen=0
            used=false
        if combo: used=true
        if not used and stick.length()>0.62: chosen=direction(stick)
        touch.hud.selected=chosen if not used else -1
    elif old_x:
        touch.hud.selected=-1
        if not used:
            if chosen:
                tap(touch,"access_inv_slot"+str(chosen))
                print("SPVR hotbar ",chosen)
            else: tap(touch,"secondary_item_action")
        recenter=stick.length()>0.30
        chosen=0
    old_x=x
    if stick.length()<0.30: recenter=false
    if x or recenter:
        wheel=0
        return
    if abs(stick.x)>0.18 and abs(stick.x)>=abs(stick.y):
        touch.motion(Vector2(stick.x*dt*830.0*touch.options.speed,0),false)
    if abs(stick.y)<0.36:
        wheel=0
        return
    if abs(stick.y)<0.70 or abs(stick.y)<abs(stick.x): return
    var sign_y=1 if stick.y>0 else -1
    if wheel!=sign_y:
        wheel=sign_y
        repeat=0.38
    elif repeat>0:
        repeat-=dt
        if repeat>0: return
    else: return
    tap(touch,"increment_movement_mode" if wheel>0 else "decrement_movement_mode")
    print("SPVR wheel ",wheel)

func crouch(touch,body,b,lc,center,x,dt):
    if not b: suppress_b=false
    if x and b: suppress_b=true
    # The game binds G to toggle_flashlight, which calls Human.kick().
    if not lc or center or x: stick_time=0.0
    if center or x:
        kick_blocked=true
        kick_pending=false
    elif lc and not kick_blocked:
        kick_pending=true
        stick_time+=dt
        if stick_time>=0.65:
            kick_pending=false
            kick_blocked=true
            if body and body.alive and not body.is_ragdoll and not body.forced_ragdoll and not body.is_stunned and not body.frozen and body.consciousness>0:
                tap(touch,"force_ragdoll")
                print("SPVR ragdoll H")
    if not lc:
        kick_blocked=false
        if kick_pending:
            kick_pending=false
            tap(touch,"toggle_flashlight")
            print("SPVR kick G")
    var down=b and not suppress_b and not x
    if down and not touch.held.get("crouch",false):
        crouch_time=0.7 if body and (body.is_ragdoll or body.forced_ragdoll) else 0.18
        print("SPVR crouch")
    crouch_time=maxf(crouch_time-dt,0)
    touch.action("crouch",down or crouch_time>0)
