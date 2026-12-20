extends RefCounted
const PICKUP=preload("res://objects/items/item.gd")

const DOOR=preload("res://objects/other/door/door.gd")
const SWITCH=preload("res://objects/interactable/switch.gd")
const MENU="human_user_interface/ui_canvas/hand_signal_menu"
const NAMES=["Wave","Point","Quiet","Follow me","Stop","Cancel"]
var doll:Sprite3D
var status
var slots=[]
var icons=[]
var funds=preload("res://funds.gd").new()
var vip=preload("res://vip.gd").new()
var selected=-1
var prompt
var wheel=[]

var chosen=5
var opened=false
var timer=0.0
var block=false
var query=PhysicsShapeQueryParameters3D.new()
var target
var next_scan=0
var was_use=false

func label(head,x,y,size):
    var n=Label3D.new()
    n.outline_render_priority=6
    n.font_size=40
    n.outline_size=10
    n.outline_modulate=Color("101010")
    n.pixel_size=size/40.0
    n.position=Vector3(x,y,-1.15)
    n.no_depth_test=true
    n.render_priority=10
    n.hide()
    head.add_child(n)
    return n

const SpecialItems=preload("res://gestures.gd")
const CUFFS=preload("res://objects/items/utility/equipment/handcuffs.gd")
const MEDICINE=preload("res://objects/items/medical/medicine.gd")
var treatment=[]

func setup_treatment(head):
    var image=Image.create(1,1,false,Image.FORMAT_RGBA8)
    image.fill(Color.WHITE)
    var white=ImageTexture.create_from_image(image)
    for i in 2:
        var title=label(head,0,-0.208,0.021)
        var bars=[]
        for layer in 2:
            var bar=Sprite3D.new()
            bar.texture=white
            bar.centered=false
            bar.pixel_size=0.001
            bar.no_depth_test=true
            bar.render_priority=11+layer
            bar.modulate=Color.WHITE if layer else Color(0.03,0.03,0.03,0.9)
            bar.scale=Vector3(250,9,1) if layer else Vector3(256,15,1)
            bar.position=Vector3(-0.125,-0.226,-1.15) if layer else Vector3(-0.128,-0.223,-1.15)
            bar.hide()
            head.add_child(bar)
            bars.append(bar)
        treatment.append([title,bars[0],bars[1]])

func draw_treatment(body):
    var values=[0.0,0.0]
    var names=["Applying","Applying"]
    if body and not opened and selected<0:
        for i in 2:
            var arm=body.armL_manager if i==0 else body.armR_manager
            var item=arm.attached_item if arm else null
            if is_instance_valid(item) and item is MEDICINE:
                values[i]=clampf(item.progress,0.0,1.0)
            elif is_instance_valid(item) and item is CUFFS:
                names[i]="Cuffing"
                values[i]=clampf(item.progress,0.0,1.0)
                if item.trying_to_use and item.use_time>0:
                    values[i]=maxf(values[i],clampf(item.total_time/item.use_time,0.0,1.0))
    var both=values[0]>0 and values[1]>0
    for i in treatment.size():
        var row=treatment[i]
        for node in row: node.visible=values[i]>0
        if values[i]<=0: continue
        var x=(i*2-1)*0.15 if both else 0.0
        row[0].position.x=x
        row[0].text=("L" if i==0 else "R")+"  ·  "+names[i]+"  %d%%" % floori(values[i]*100)
        row[1].position.x=x-0.128
        row[2].position.x=x-0.125
        row[2].scale.x=maxf(1,250*values[i])

var chat_rows=[]
var comms_label
var pager_id=0
var pager_text=""
var pager_until=0
var last_alert=false

func draw_comms(body):
    comms_label.hide()
    if not is_instance_valid(body.player) or head_hud_hidden(body): return
    var center=body.player.comms_center
    if not is_instance_valid(center): return
    if body.team!=1:
        pager_id=0
        if body.is_remote_comms_active:
            display(comms_label,"RADIO  ·  "+("Transmitting" if center.is_transmitting else "X + L3 to talk"))
        return
    # Use only the local game's filtered pager text, including its sender prefix.
    var line=center.pager_message_label
    if not is_instance_valid(line): return
    var now=Time.get_ticks_msec()
    var alert=is_instance_valid(body.pager_alert_sfx) and body.pager_alert_sfx.playing
    if pager_id!=line.get_instance_id():
        pager_id=line.get_instance_id()
        pager_until=0
        pager_text=""
        last_alert=false
    if line.text!=pager_text or (alert and not last_alert):
        pager_text=line.text
        pager_until=now+10000
    last_alert=alert
    if now<pager_until and ":" in pager_text:
        display(comms_label,"PAGER  ·  "+pager_text)

func draw_chat(body):
    var player=body.player
    var chat=player.chat if is_instance_valid(player) else null
    var box=chat.chat_message_vbox if is_instance_valid(chat) and chat.is_visible_in_tree() else null
    var center=player.comms_center if is_instance_valid(player) else null
    var system=center.system_messages_vbox if is_instance_valid(center) else null
    var used=0
    for source in [system,box]:
        if not is_instance_valid(source) or head_hud_hidden(body) or used>=chat_rows.size(): continue
        for i in range(source.get_child_count()-1,-1,-1):
            var line=source.get_child(i)
            if not line is Label or not line.visible or (source==box and not line.is_visible_in_tree()) or line.text.is_empty(): continue
            var row=chat_rows[used]
            var msg=line.text.replace("\n"," ")
            if msg.length()>90: msg=msg.left(89)+"…"
            display(row,msg,Color(1,1,1,line.modulate.a))
            used+=1
            if used==chat_rows.size(): break
    for i in range(used,chat_rows.size()): chat_rows[i].hide()

func head_hud_hidden(body):
    return body.get_node("/root/Globals").hud_hidden

func setup(head):
    comms_label=label(head,0,0.31,0.021)
    for i in 3:
        var row=label(head,-0.60,-0.068+i*0.055,0.016)
        row.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
        row.vertical_alignment=VERTICAL_ALIGNMENT_TOP
        row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        row.width=1120
        chat_rows.append(row)
    setup_treatment(head)
    doll=Sprite3D.new()
    doll.name="NativePaperdollVR"
    doll.position=Vector3(-0.43,-0.208,-1.15)
    doll.no_depth_test=true
    doll.shaded=false
    doll.render_priority=9
    doll.hide()
    head.add_child(doll)
    status=label(head,0,-0.305,0.026)
    vip.setup(head)
    for i in 4:
        slots.append(label(head,(i-1.5)*0.177,-0.403,0.019))
        var sprite=Sprite3D.new()
        sprite.position=Vector3((i-1.5)*0.177,-0.354,-1.15)
        sprite.shaded=false
        sprite.no_depth_test=true
        sprite.render_priority=9
        sprite.hide()
        head.add_child(sprite)
        icons.append(sprite)
    prompt=label(head,0,-0.156,0.027)
    for i in 6:
        var angle=TAU*i/5
        var v=Vector2(sin(angle)*0.235,cos(angle)*0.154) if i<5 else Vector2.ZERO
        wheel.append(label(head,v.x,v.y,0.031))
    var shape=SphereShape3D.new()
    shape.radius=2
    query.shape=shape
    query.collide_with_bodies=false
    query.collide_with_areas=true

func display(n,value,color=Color.WHITE):
    if n.text!=value: n.text=value
    n.modulate=color
    n.visible=not value.is_empty()

func hide():
    if not status: return
    doll.hide()
    comms_label.hide()
    for row in chat_rows: row.hide()
    draw_treatment(null)
    doll.texture=null
    status.hide()
    prompt.hide()
    for n in slots+wheel+icons: n.hide()

func clear():
    hide()
    target=null
    block=false
    opened=false
    timer=0
    was_use=false
    consumed=false

func send_gesture(body,index):
    var menu=body.get_node_or_null(MENU)
    if not menu or index>=5 or body.is_arrested or body.is_ragdoll or not body.alive or not menu.cooldown_timer.is_stopped(): return
    var e=InputEventAction.new()
    e.action="hand_signal_menu"
    e.pressed=true
    menu._input(e)
    menu.selected_action_index=index
    e.pressed=false
    menu._input(e)
    print("SPVR signal ",NAMES[index])

func commands(body,y,stick,dt):
    if block:
        block=stick.length()>0.35
        return true
    if y:
        timer+=dt
        if timer>=0.32:
            opened=true
            chosen=5
            if stick.length()>0.53:
                chosen=posmod(roundi(atan2(stick.x,stick.y)*5/TAU),5)
    elif opened:
        send_gesture(body,chosen)
        opened=false
        timer=0
        block=true
        return true
    else: timer=0
    return opened

func kind(point):
    if not is_instance_valid(point) or not point.is_inside_tree(): return ""
    var parent=point.get_parent()
    if parent is SWITCH: return "Light"
    if parent and parent.get_parent() and parent.get_parent().get_parent() is DOOR: return "Door"
    return ""

func visible_to(body,point):
    if not is_instance_valid(point) or not point.enabled or point.duration>0: return false
    var eye=body.pivot.interaction_point_area
    if eye.global_position.distance_to(point.global_position)>body.pivot.grab_area.get_parent().spring_length: return false
    eye.force_update_transform()
    point.human_check_cast.force_update_transform()
    return point.is_in_sight_of(eye)

func scan(body,head):
    var eye=body.pivot.interaction_point_area
    var native=body.pivot.closest_interaction_point
    query.collision_mask=body.pivot.grab_area.collision_mask
    query.transform=Transform3D(Basis.IDENTITY,eye.global_position)
    var best=null
    var score=0.955
    for hit in body.get_world_3d().direct_space_state.intersect_shape(query,48):
        var p=hit.collider
        if kind(p)=="": continue
        var v=p.global_position-head.global_position
        var s=-head.global_basis.z.dot(v.normalized())-v.length()*0.004
        if p==native: s+=0.012
        if s>score and visible_to(body,p):
            score=s
            best=p
    return best

func interact(body,head,use,alt):
    var edge=use and not was_use
    was_use=use
    if not body or not head or not status: return false
    if Time.get_ticks_msec()>=next_scan or edge:
        target=scan(body,head)
        next_scan=Time.get_ticks_msec()+65
    if edge:
        consumed=is_instance_valid(target)
        if consumed and body.alive and not body.is_stunned and not body.is_arrested and not body.is_ragdoll and not body.is_bound and visible_to(body,target):
            print("SPVR interact ",kind(target)," alt ",alt)
            target.interacted_with.emit(body,alt)
    if not use: consumed=false
    return consumed

var consumed=false

func draw(body,show_ui):
    if not status: return
    if not show_ui or not body or not body.alive:
        hide()
        return
    # Reuse the live injury viewport, including the native bone materials.
    draw_comms(body)
    draw_chat(body)
    draw_treatment(body)
    var ui=body.user_interface
    var source=ui.paperdoll if is_instance_valid(ui) else null
    var tex=source.texture if is_instance_valid(source) else null
    if doll.texture!=tex:
        doll.texture=tex
        if tex:
            doll.pixel_size=0.212/maxf(1,tex.get_width())
            doll.flip_h=source.flip_h
            doll.flip_v=source.flip_v
    doll.visible=tex!=null
    var info=""
    var preview=body.inventory.inventory_item_preview
    if preview and preview.inventory_item and is_instance_valid(preview.inventory_item.item):
        var ammo=preview.inventory_item.item
        if ammo.is_in_group("magazine"): info="R3  Mag %d/%d" % [ammo.bullets_left,ammo.max_bullets]
    display(status,info,Color.WHITE)
    for i in 4:
        var cap=body.inventory.get("inventory_item_capture_slot_"+str(i+1))
        var icon=cap.inventory_item
        var source_icon=icon.item_icon_sprite if is_instance_valid(icon) and icon.item else null
        var tex_icon=source_icon.texture if source_icon else null
        var sprite=icons[i]
        if sprite.texture!=tex_icon:
            sprite.texture=tex_icon
            if tex_icon:
                sprite.pixel_size=minf(0.134/maxf(1,tex_icon.get_width()),0.065/maxf(1,tex_icon.get_height()))
        sprite.visible=tex_icon!=null
        var active=selected==i+1
        var xy=[Vector2(0,0.12),Vector2(0.19,0),Vector2(0,-0.12),Vector2(-0.19,0)][i] if selected>=0 else Vector2((i-1.5)*0.177,-0.354)
        sprite.position=Vector3(xy.x,xy.y,-1.15)
        slots[i].position=sprite.position+Vector3(0,-0.05,0)
        sprite.modulate=Color("999999") if active else Color.WHITE
        display(slots[i],("[ %d ]" if active else "%d") % (i+1),sprite.modulate if tex_icon or active else Color("989898"))
    for i in 6:
        if opened: display(wheel[i],NAMES[i],Color("999999") if i==chosen else Color.WHITE)
        else: wheel[i].hide()
    if opened:
        var menu=body.get_node_or_null(MENU)
        if menu and not menu.cooldown_timer.is_stopped():
            display(wheel[5],"Wait  %.1f" % menu.cooldown_timer.time_left,Color("ffc05c"))
        prompt.hide()
        return
    var title=kind(target)
    var msg=""
    if title=="Door": msg="Door   ·   Grip — Push\nX + Left Grip — Pull"
    elif title=="Light": msg="Light   ·   X — Toggle"
    else:
        var point=body.pivot.closest_interaction_point
        if is_instance_valid(point) and point.enabled:
            msg=str(point.title)+"   ·   X + Grip"
            if point.get_parent() is PICKUP: msg=str(point.title)+"   ·   Grip"
            if point.duration>0: msg+="  (hold)"
        if ui and ui.grab_interaction_progressbar.visible:
            msg=ui.grab_interaction_label.text.replace("[ E ]","X + Grip")+"  "+str(roundi(ui.grab_interaction_progressbar.ratio*100))+"%"
    var phone_hint=vip.hint(body)
    var native=target if is_instance_valid(target) else body.pivot.closest_interaction_point
    if is_instance_valid(native) and is_instance_valid(native.interface) and native.interface.is_visible_in_tree():
        msg=""
    if msg=="" and (not is_instance_valid(native) or Time.get_ticks_msec()<funds.until): msg=funds.hint(body)
    if phone_hint!="": msg=phone_hint
    for arm in [body.armL_manager,body.armR_manager]:
        if arm and msg=="": msg=SpecialItems.hint(arm.attached_item)
        if arm and arm.attached_item is CUFFS:
            msg="Handcuffs · Hold "+("Left" if arm==body.armL_manager else "Right")+" Trigger near target"
    if selected>=0: msg=""
    display(prompt,msg,Color.WHITE)
