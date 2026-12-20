extends Node
const MELEE=preload("res://objects/items/melee/melee.gd")
var options=preload("res://vr_options.gd").new()
var comms_combo=false
var hud=preload("res://hud.gd").new()
var pack=preload("res://pack.gd").new()
var controls=preload("res://movement.gd").new()
var pads=[]
var aims=[]
var inv_down=[false,false]
var beams=[]
var tips=[]
var hits=[null,null]
var owner_hand=-1
var hover_hand=1
var prev_buttons=[false,false]
var held={}
var cursor=Vector2.ZERO

var flat=true
var inventory=false

var last_y=false
var wait_y_release=false

var swap_combo=false
var pressed_ui=false
var locked=false
var centered_sticks=false
var swap_pending=false
var last_click=0
var last_pos=Vector2.ZERO
var prev_track=""
var body_id=0
const Gestures=preload("res://gestures.gd")
const Navigator=preload("res://levels/mechanics/security_camera_navigator.gd")
var gl_hand=0
var mount_down=false
var buy_down=false
var back_down=false
var place_panel=false
var navigating=false
var scroll_wait=0.0

class PixelCursor:
    extends Control
    const WIDTHS=[3,5,7,7,7,5,3]
    func _draw():
        for border in [1,0]:
            for y in WIDTHS.size():
                var w=WIDTHS[y]
                draw_rect(Rect2(8-w-border,1+y*2-border,2*w+2*border,2+2*border),Color.BLACK if border else Color.WHITE)

func setup(origin):
    var overlay=CanvasLayer.new()
    overlay.layer=125
    add_child(overlay)
    pack.setup(overlay)
    for side in ["left_hand","right_hand"]:
        var pad=XRController3D.new()
        pad.tracker=side
        pad.pose="grip"
        origin.add_child(pad)
        pads.append(pad)
        var ray_node=XRController3D.new()
        ray_node.tracker=side
        ray_node.pose="aim"
        origin.add_child(ray_node)
        aims.append(ray_node)
        var beam=MeshInstance3D.new()
        beam.mesh=BoxMesh.new()
        beam.layers=1<<19
        beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var mat=StandardMaterial3D.new()
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color=Color.WHITE
        mat.no_depth_test=true
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.render_priority=123
        beam.material_override=mat
        beam.hide()
        ray_node.add_child(beam)
        beams.append(beam)
        var tip=PixelCursor.new()
        tip.size=Vector2(16,16)
        tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
        tip.hide()
        overlay.add_child(tip)
        tips.append(tip)

func launcher_input(body,x,rt,lt,swap):
    var gl_right=body and body.armR_manager and body.armR_manager.attached_item is Gestures.GL
    var gl_left=body and body.armL_manager and body.armL_manager.attached_item is Gestures.GL
    if (gl_hand==1 and not rt) or (gl_hand==2 and not lt): gl_hand=0
    if not gl_hand and x:
        if gl_right and rt and not held.get("primary_item_action",false): gl_hand=1
        elif gl_left and lt and not held.get("alt_primary_item_action",false): gl_hand=2
    return gl_hand!=0 or (swap and not ((gl_right and rt) or (gl_left and lt)))

func action(a,down):
    if held.get(a,false)==down: return
    held[a]=down
    if down: Input.action_press(a)
    else: Input.action_release(a)

func release_all(transition=false):
    comms_combo=false
    hud.funds.cancel_drag()
    gl_hand=0
    pack.reset()
    owner_hand=-1
    for beam in beams: beam.hide()
    for tip in tips: tip.hide()
    if hud.funds.inspecting and not transition:
        click(false,MOUSE_BUTTON_RIGHT)
        hud.funds.inspecting=false
    hud.clear()
    controls.clear(self)
    swap_pending=false
    for a in held.keys():
        if transition and a in ["menu","show_buy_menu"]: continue
        action(a,false)
    if pressed_ui: click(false)

func _exit_tree():
    release_all()

func motion(d,absolute):
    var size=get_viewport().get_visible_rect().size
    cursor=(cursor+d).clamp(Vector2.ZERO,size-Vector2.ONE) if absolute else size*0.5
    if absolute and inventory: return
    var e=InputEventMouseMotion.new()
    e.position=cursor
    e.global_position=cursor
    e.relative=d
    e.screen_relative=d
    if pressed_ui: e.button_mask=MOUSE_BUTTON_MASK_LEFT
    get_viewport().push_input(e,true)

func click(down,button=MOUSE_BUTTON_LEFT):
    var e=InputEventMouseButton.new()
    if button==MOUSE_BUTTON_LEFT:
        pressed_ui=down
        if down:
            var now=Time.get_ticks_msec()
            e.double_click=now-last_click<320 and cursor.distance_to(last_pos)<12
            last_click=now
            last_pos=cursor
    e.position=cursor
    e.global_position=cursor
    e.button_index=button
    e.pressed=down
    if pressed_ui: e.button_mask=MOUSE_BUTTON_MASK_LEFT
    get_viewport().push_input(e,true)
    if down and button==MOUSE_BUTTON_LEFT:
        var c=get_viewport().gui_get_hovered_control()
        print("SPVR UI press ",cursor," target ",c.get_class() if c else "none")

func point_on_panel(panel,i):
    var aim=aims[i]
    if not panel or not panel.visible: return null
    if not aim.get_has_tracking_data(): return null
    var local=panel.global_transform.affine_inverse()*aim.global_transform
    var dir=-local.basis.z
    if dir.z>=-0.01: return null
    var dist=-local.origin.z/dir.z
    if dist<0: return null
    var hit=local.origin+dir*dist
    var uv=Vector2(hit.x,-hit.y)/panel.mesh.size+Vector2(0.5,0.5)
    if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv): return null
    var beam=beams[i]
    beam.scale=Vector3(0.002,0.002,maxf(dist,0.001))
    beam.position.z=-dist*0.5
    beam.show()
    return uv*get_viewport().get_visible_rect().size

func aim_ui(dt,vr,lt,rt,a):
    var buttons=[lt,rt]
    var captured=owner_hand>=0
    for i in 2:
        hits[i]=point_on_panel(vr.panel,i)
    if not captured and hits[hover_hand]==null and hits[1-hover_hand]!=null: hover_hand=1-hover_hand
    if not captured and not locked and not hud.funds.inspecting and not hud.vip.wait_release:
        for i in 2:
            if buttons[i] and not prev_buttons[i] and hits[i]!=null:
                owner_hand=i
                hover_hand=i
                break
    prev_buttons=buttons
    var dst=hits[hover_hand]
    if dst!=null:
        var factor=1.0 if (not captured and owner_hand>=0) or cursor.distance_to(dst)>70 else 1.0-exp(-65.0*dt)
        motion((dst-cursor)*factor,true)
    for i in 2:
        if hits[i]==null: continue
        var pressed=buttons[i] or (a and i==hover_hand)
        var shade=Color("858585") if pressed else Color.WHITE
        beams[i].material_override.albedo_color=shade
        tips[i].modulate=shade
        tips[i].position=((cursor if i==hover_hand else hits[i])-tips[i].size*0.5).round()
        tips[i].show()
    var select=a and dst!=null
    if owner_hand>=0:
        select=buttons[owner_hand]
        if not select or (dst==null):
            if dst==null:
                pack.reset()
                hud.funds.cancel_drag()
                if pressed_ui: motion(Vector2(-1,-1)-cursor,true)
            owner_hand=-1
            select=false
            if lt or rt: locked=true
    if locked: return lt or rt or a
    return select

func menu_input(dt,left,select,body):
    if select!=pressed_ui: motion(Vector2.ZERO,true)
    if hud.vip.wait_release: return
    if locked:
        if not select: locked=false
    elif hud.funds.opened:
        hud.funds.drag_wallet(body,cursor,select)
    elif inventory:
        if pack.update(body,cursor,select):
            pads[hover_hand].trigger_haptic_pulse("haptic",0,0.35,0.045,0)
    elif select!=pressed_ui: click(select)
    scroll_wait-=dt
    if not navigating and abs(left.y)>0.65 and scroll_wait<=0 and not pressed_ui and not inventory:
        var code=MOUSE_BUTTON_WHEEL_UP if left.y>0 else MOUSE_BUTTON_WHEEL_DOWN
        click(true,code)
        click(false,code)
        scroll_wait=0.14

func tick(dt,vr,body):
    for beam in beams: beam.hide()
    for tip in tips: tip.hide()
    var l=pads[0]
    var r=pads[1]
    var tracking=str([l.get_has_tracking_data(),r.get_has_tracking_data()])
    if prev_track!=tracking:
        print("SPVR grip tracking L/R ",tracking)
        prev_track=tracking
    var id=body.get_instance_id() if body else 0
    if id!=body_id:
        release_all()
        inventory=false
        body_id=id
        vr.centered=false
    if not r.get_is_active() and not l.get_is_active():
        release_all()
        flat=not vr.enabled
        inventory=false
        return
    var x=l.is_button_pressed("ax_button")
    var y=l.is_button_pressed("by_button")
    var a=r.is_button_pressed("ax_button")
    var b=r.is_button_pressed("by_button")
    var left=l.get_vector2("primary")
    var right=r.get_vector2("primary")
    var lc=l.is_button_pressed("primary_click")
    var rc=r.is_button_pressed("primary_click")
    var center=lc and rc
    if center and not centered_sticks:
        vr.centered=false
        place_panel=true
        centered_sticks=true
        swap_pending=false
    if not lc and not rc: centered_sticks=false
    center=centered_sticks
    var lt=l.get_float("trigger")>0.42 or l.is_button_pressed("trigger_click")
    var rt=r.get_float("trigger")>0.42 or r.is_button_pressed("trigger_click")
    var lg=l.get_float("grip")>0.55
    var rg=r.get_float("grip")>0.55
    var p=body.player if body else null
    var popup=p and (p.pause_menu.visible or p.buy_menu_active or p.admin_menu_active or p.is_typing)
    var phone_ui=hud.vip.update(body,popup or inventory,x and a,b,rt or a or lt)
    var wallet_ui=hud.funds.update(self,body,popup or inventory or phone_ui or hud.vip.arm!=null or not vr.enabled or hud.opened,x and a,b,lg)
    if phone_ui or wallet_ui:
        controls.suppress_b=true
        controls.used=true
        controls.old_x=false
        hud.selected=-1
    # Consume both buttons until released so a radio toggle cannot also open
    # inventory, select a slot or issue the secondary action.
    var can_swap=body and body.alive and vr.enabled and not (popup or phone_ui or wallet_ui or inventory or body.free_mouse_override)
    if can_swap and x and y and not comms_combo and not hud.opened:
        comms_combo=true
        if body.team!=1: controls.tap(self,"change_communication_mode")
    if comms_combo:
        comms_combo=x or y
        controls.old_x=false
        controls.used=true
        controls.chosen=0
        hud.selected=-1
        hud.timer=0
        last_y=false
        x=false
        y=false
    var command=false
    if not y: wait_y_release=false
    if body and not wallet_ui and not phone_ui and not popup and not body.free_mouse_override and not inventory and vr.enabled and not wait_y_release:
        var short_y=last_y and not y and not hud.opened and hud.timer>0
        command=hud.commands(body,y,right,dt) or y
        if short_y: inventory=true
    elif inventory and y and not last_y:
        inventory=false
        wait_y_release=true
    else:
        hud.timer=0
        hud.opened=false
    last_y=y
    if b and (inventory or popup or not body): controls.suppress_b=true
    if not body or popup or (inventory and b): inventory=false
    var ui=wallet_ui or phone_ui or not vr.enabled or inventory or popup or (body and body.free_mouse_override)
    if not inventory and (pack.drag or pack.select_down): pack.reset()
    if ui!=flat:
        release_all(true)
        flat=ui
        cursor=get_viewport().get_visible_rect().size*0.5
        locked=rt or lt or a
    if cursor==Vector2.ZERO: cursor=get_viewport().get_visible_rect().size*0.5
    # Keep a continuous press across UI transitions. B from X+B is not Back.
    if not b: buy_down=false
    if not ui and x and b and not back_down: buy_down=true
    var back=b and not buy_down and not x and (popup or not vr.enabled)
    var menu=l.is_button_pressed("menu_button") or (back and (not back_down or held.get("menu",false)))
    back_down=b
    action("menu",menu)
    action("show_buy_menu",buy_down and x and b)
    var mount=x and a and not hud.vip.arm and not hud.funds.find_arm(body)
    var mount_edge=mount and not mount_down
    mount_down=mount
    var nav=false
    if not body:
        var local=get_node("/root/Globals").get_player_by_id(get_node("/root/Network").steam_id)
        nav=is_instance_valid(local) and local.avatar is Navigator and not local.pause_menu.visible
    if navigating or nav:
        action("forward",nav and left.y>0.32)
        action("back",nav and left.y< -0.32)
        action("left",nav and left.x< -0.32)
        action("right",nav and left.x>0.32)
        action("increment_movement_mode",nav and rg)
        action("decrement_movement_mode",nav and lg)
    navigating=nav
    action("show_inventory",inventory)
    var select=aim_ui(dt,vr,lt,rt,a) if ui else false
    for i in 2:
        var squeezed=lg if i==0 else rg
        if squeezed and not inv_down[i] and inventory and not pressed_ui and not rt and not lt and not a:
            if hits[i]!=null: pack.grip(body,i,hits[i])
        inv_down[i]=squeezed
    if ui:
        menu_input(dt,left,select and not hud.funds.inspecting,body)
        return
    if locked and not (rt or a): locked=false
    action("forward",left.y>0.32)
    action("back",left.y< -0.32)
    action("left",left.x< -0.32)
    action("right",left.x>0.32)
    if command:
        controls.used=true
        controls.old_x=false
        if is_instance_valid(controls.hint): controls.hint.hide()
        right=Vector2.ZERO
        x=false
    var contextual=not command and not x and controls.old_x and not controls.used and not controls.chosen and is_instance_valid(hud.target)
    if contextual: controls.used=true
    # The native AKS launcher checks swap_arm_priority on the trigger edge.
    # Latch until release so releasing X first cannot start automatic rifle fire.
    var gl_modifier=launcher_input(body,x and not (a or b or locked or hud.vip.wait_release),rt,lt,lg and not rg)
    controls.turn_and_select(self,body,right,x,a or b or lg or rg or rc or lc or gl_hand!=0,dt)
    action("swap_arm_priority",gl_modifier)
    var use=contextual or (x and (lg or rg))
    var handled=hud.interact(body,vr.head,use,lg and not rg)
    action("grab",use and not handled and not contextual)
    # Physical swings are handled in grab.gd. Avoid the desktop swing input.
    if body:
        if body.armR_manager and body.armR_manager.attached_item is MELEE: rt=false
        if body.armL_manager and body.armL_manager.attached_item is MELEE: lt=false
    action("primary_item_action",rt and not locked and not hud.vip.wait_release)
    action("alt_primary_item_action",lt and not hud.vip.wait_release)
    action("jump",a and not locked and not x)
    controls.crouch(self,body,b,lc,center,x,dt)
    if center or x or command or swap_combo:
        swap_pending=false
    elif rc:
        swap_pending=true
    elif swap_pending:
        swap_pending=false
        controls.tap(self,"convenience_slot")
        print("SPVR convenience Z")

    action("mount_item",mount and x and not Gestures.special(body,mount_edge))
    if x and rc and not center and not controls.pulse.has("swap_items") and not swap_combo:
        controls.tap(self,"swap_items")
    swap_combo=rc and (x or swap_combo)
    action("transmit_voice",x and lc and not center)
