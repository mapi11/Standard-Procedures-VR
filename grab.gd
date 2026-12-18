extends Node
const ArmState=preload("res://arm_state.gd")
const ITEM=preload("res://objects/items/item.gd")
const HUMAN=preload("res://human/human.gd")
var vr
var query=PhysicsShapeQueryParameters3D.new()
var down=[false,false]
var waiting=[false,false]
var expire=[0,0]

var pending={}
const Motion=preload("res://hand_motion.gd")
var motion=[Motion.new(),Motion.new()]
var pilot=0
var reach_query=PhysicsShapeQueryParameters3D.new()
var reach_shape=CapsuleShape3D.new()
var reach_timer=[0,0]
var gestures=preload("res://gestures.gd").new()
var fallback=[false,false]
var logged=false

func _ready():
    process_physics_priority=15000
    var sphere=SphereShape3D.new()
    sphere.radius=0.125
    query.shape=sphere
    reach_shape.radius=0.16
    reach_query.shape=reach_shape
    reach_query.collide_with_bodies=false
    reach_query.collide_with_areas=true

func local_body():
    var net=get_node("/root/Network")
    var local=get_node("/root/Globals").get_player_by_id(net.steam_id)
    if is_instance_valid(local) and is_instance_valid(local.avatar) and local.avatar is HUMAN and local.avatar.authority:
        return local.avatar
    for ref in vr.hands.actors.values():
        var p=ref.get_ref()
        if p and p.camera==get_tree().root.get_camera_3d() and is_instance_valid(p.avatar) and p.avatar is HUMAN and p.avatar.authority:
            return p.avatar
    return null

func _physics_process(dt):
    if not vr or not vr.enabled or not vr.head or (vr.panel.visible and not vr.touch.inventory) or get_tree().paused:
        reset()
        return
    var body=local_body()
    if not body or not body.alive or body.is_bound or body.is_arrested or body.is_stunned or body.frozen or body.consciousness<=0:
        reset()
        return
    if pilot!=body.get_instance_id():
        reset()
        pilot=body.get_instance_id()
        print("SPVR physical hands: local authority, native skeleton")
    for id in pending.keys():
        if pending[id]<Time.get_ticks_msec(): pending.erase(id)
    var pads=vr.touch.pads
    for i in 2:
        var pad=pads[i]
        var arm=body.armL_manager if i==0 else body.armR_manager
        if not pad.get_has_tracking_data() and pad.get_is_active() and not fallback[i]:
            pad.pose="default"
            fallback[i]=true
            print("SPVR using aim pose fallback ",i)
        if not pad.get_has_tracking_data() or not arm or arm.hand.disabled or arm.forearm.disabled or arm.upper_arm.disabled or body.severed_groups.get("arm"+arm.direction,false):
            waiting[i]=false
            gestures.pulls[i]={}
            motion[i].clear()
            down[i]=true
            continue
        var pose=pad.global_transform
        var aim=vr.touch.aims[i]
        if aim.get_has_tracking_data(): pose.basis=aim.global_basis
        var palm=arm.hand.to_global(Vector3(0,0.11,0))
        if not pose.is_finite():
            motion[i].clear()
            continue
        if body.is_ragdoll and is_instance_valid(body.get("grabbed_object_"+arm.direction)):
            motion[i].clear()
            waiting[i]=false
            gestures.pulls[i]={}
            down[i]=true
            continue
        if vr.touch.inventory:
            motion[i].clear()
            down[i]=true
            waiting[i]=false
            gestures.pulls[i]={}
            if ArmState.available(arm) and not arm.is_throwing: drive(arm,pose,dt,body.clamped_consciousness)
            continue
        var pressed=pad.get_float("grip")>(0.30 if down[i] else 0.48) or pad.is_button_pressed("grip_click")
        var tracker=motion[i]
        tracker.sample(arm.attached_item,pad.position,pad.get_parent().global_basis,dt)
        var trigger=pad.get_float("trigger")>0.42 or pad.is_button_pressed("trigger_click")
        tracker.melee(arm,trigger and ArmState.available(arm) and not arm.is_throwing and not arm.is_actively_throwing)
        var released=not pressed and down[i]
        var edge=pressed and not down[i]
        down[i]=pressed
        if not pressed or pads[0].is_button_pressed("ax_button"):
            if Time.get_ticks_msec()>expire[i] or pads[0].is_button_pressed("ax_button"):
                if waiting[i]: print("SPVR no eligible item in palm ",arm.direction)
                waiting[i]=false
            gestures.pulls[i]={}
            edge=false
        if pads[0].is_button_pressed("ax_button"): tracker.armed=0
        if released and tracker.armed:
            var params=tracker.release(arm)
            if ArmState.available(arm) and is_instance_valid(arm.attached_item):
                if params and not arm.is_throwing and not arm.is_actively_throwing:
                    get_node("/root/Network").send(0,arm.attached_item,"RPC_detach",params)
                    print("SPVR throw ",arm.direction," charge ",params[0])
                    pulse(pad,0.6)
                else: release_arm(body,arm)
            tracker.clear()
            continue
        if edge:
            waiting[i]=false
            expire[i]=Time.get_ticks_msec()+220
            reach_timer[i]=0
            print("SPVR grip ",arm.direction," palm error cm ",roundi(palm.distance_to(pose.origin)*100))
            if vr.touch.hud.funds.grip(arm,pose.origin,palm):
                tracker.armed=0
                continue
            if gestures.start(arm,pose.origin,palm,i):
                pulse(pad,0.32)
                continue
            waiting[i]=not arm.attached_item
            if arm.attached_item and ArmState.available(arm):
                tracker.begin(arm.attached_item)
        if gestures.pulls[i] and gestures.update(arm,pose.origin,i):
            pulse(pad,0.65)
            continue
        if body.is_ragdoll and not ArmState.available(arm):
            reach_prone(arm,pose,dt)
            continue
        if not ArmState.available(arm) or arm.is_throwing or arm.is_actively_throwing: continue
        drive(arm,pose,dt,body.clamped_consciousness)
        if waiting[i] and not arm.attached_item:
            var item=nearest(body,pose.origin,palm) if palm.distance_to(pose.origin)<0.24 else null
            if not item and Time.get_ticks_msec()>=reach_timer[i]:
                item=from_floor(body,pose,palm)
                if not item:
                    var point=body.pivot.closest_interaction_point
                    if is_instance_valid(point) and point.get_parent() is ITEM and vr.touch.hud.visible_to(body,point):
                        var obj=point.get_parent()
                        if obj.interaction_point==point and not obj.is_attached and not obj.interactions_disabled:
                            item=obj
                    elif vr.touch.hud.kind(vr.touch.hud.target)=="Door" and pressed:
                        var door=vr.touch.hud.target
                        if vr.touch.hud.visible_to(body,door): door.interacted_with.emit(body,false)
                        waiting[i]=false
                reach_timer[i]=Time.get_ticks_msec()+65
            if item and pick(body,arm,item):
                waiting[i]=false
                pulse(pad,0.45)
    if not logged and body.skeleton_manager and body.skeleton_manager.start_networking:
        print("SPVR native skeleton sending enabled")
        logged=true

func pulse(pad,power):
    pad.trigger_haptic_pulse("haptic",0,power,0.055,0)

func reset():
    if pilot==0: return
    gestures.reset()
    for tracker in motion: tracker.clear()
    pilot=0
    waiting=[false,false]
    down=[true,true]
    pending.clear()

func reach_prone(arm,pose,dt):
    if arm.is_throwing or arm.is_actively_throwing: return
    if is_instance_valid(arm.human.get("grabbed_object_"+arm.direction)): return
    if arm.attached_item and not ArmState.available(arm): return
    drive(arm,pose,dt,arm.human.clamped_consciousness)

func wrist_target(pose,shoulder):
    # Local +Y along fingers and barrel, +Z up. The grasp volume is 11 cm in front of the wrist.
    pose.basis=pose.basis.orthonormalized()*Basis(Vector3.RIGHT,-PI/2)
    pose.origin-=pose.basis.y*0.11
    pose.origin=shoulder+(pose.origin-shoulder).limit_length(0.76)
    return pose

func drive(arm,pose,dt,strength):
    pose=wrist_target(pose,arm.upper_arm.global_position)
    arm.ik_target.global_transform=pose
    var hand=arm.hand
    if hand.freeze: return
    var factor=clampf(strength,0,1)
    var v=(pose.origin-hand.global_position).limit_length(0.35)*28.5
    var root_velocity=arm.upper_arm.linear_velocity.limit_length(4.0)
    hand.linear_velocity=hand.linear_velocity.lerp(v+root_velocity,clampf(dt*81.0*factor,0.0,1.0))
    get_node("/root/Physics").align_rotation(hand,pose,27.0*factor)
    hand.angular_velocity=hand.angular_velocity.limit_length(22.5)

func contacts(space,pos):
    query.transform=Transform3D(Basis.IDENTITY,pos)
    var hits={}
    for hit in space.intersect_shape(query,48):
        hits[hit.collider_id]=hit.collider
    return hits

func nearest(body,pos,palm):
    body.pivot.interaction_point_area.force_update_transform()
    var space=body.get_world_3d().direct_space_state
    var at_hand=contacts(space,palm)
    var best=null
    var score=INF
    for obj in contacts(space,pos).values():
        if not obj is ITEM or not at_hand.has(obj.get_instance_id()) or pending.has(obj.get_instance_id()): continue
        if obj.is_attached or obj.interactions_disabled: continue
        var point=obj.interaction_point
        if not point or not point.enabled or point.duration>0: continue
        point.human_check_cast.force_update_transform()
        var dist=pos.distance_squared_to(point.global_position)
        if dist<score and point.is_in_sight_of(body.pivot.interaction_point_area):
            best=obj
            score=dist
    return best

func pick(body,arm,item):
    if arm.attached_item or not ArmState.available(arm): return false
    var id=item.get_instance_id()
    if pending.has(id): return false
    pending[id]=Time.get_ticks_msec()+900
    var pref=item.preferred_hand
    item.preferred_hand=arm.direction
    item.interaction_point.interacted_with.emit(body,arm.direction=="L")
    if is_instance_valid(item): item.preferred_hand=pref
    print("SPVR contact ",arm.direction," pickup requested")
    return true

func release_arm(body,arm):
    if arm.is_throwing or arm.is_actively_throwing: return
    var prev=body.throwing_arm
    var old=body.input_swap_arm_priority
    body.input_swap_arm_priority=arm.direction=="R"
    body.drop_item()
    body.input_swap_arm_priority=old
    if body.throwing_arm==arm: body.release_drop_item()
    body.throwing_arm=prev






# Allow a short downward reach from the controller, bounded by the native
# grab distance. Both the eye and the controller must have a clear path.
func from_floor(body,pose,palm):
    var aim=-pose.basis.z.normalized()
    if aim.y> -0.32: return null
    var eye=body.pivot.interaction_point_area
    eye.force_update_transform()
    var start=pose.origin
    var length=0.96 if body.input_is_crouching else 0.66
    var max_reach=body.pivot.grab_area.get_parent().spring_length
    if start.y>eye.global_position.y+0.12 or start.distance_to(eye.global_position)>1.24: return null
    var space=body.get_world_3d().direct_space_state
    reach_query.collision_mask=body.pivot.grab_area.collision_mask
    reach_shape.height=length+reach_shape.radius*2.0
    reach_query.transform=Transform3D(Basis(Quaternion(Vector3.UP,aim)),start+aim*length*0.5)
    var score=INF
    var best=null
    for hit in space.intersect_shape(reach_query,32):
        var point=hit.collider
        var item=point.get_parent()
        if not item is ITEM or item.interaction_point!=point: continue
        if not point.enabled or point.duration>0 or item.is_attached or item.interactions_disabled or pending.has(item.get_instance_id()): continue
        var pos=point.global_position
        var rel=pos-start
        var along=rel.dot(aim)
        if along<0.0 or along>length or rel.y>0.015 or pos.y>eye.global_position.y-0.42: continue
        if eye.global_position.distance_to(pos)>max_reach or palm.distance_to(pos)>length+0.32: continue
        var side=(rel-aim*along).length()
        if side>0.17 or side+along*0.10>=score: continue
        point.human_check_cast.force_update_transform()
        if not point.is_in_sight_of(eye): continue
        var ray=PhysicsRayQueryParameters3D.create(start,pos,point.human_check_cast.collision_mask,[item.get_rid()])
        ray.hit_from_inside=true
        if not space.intersect_ray(ray).is_empty(): continue
        score=side+along*0.10
        best=item
    if best: print("SPVR downward pickup ",best.id)
    return best

func _exit_tree():
    for tracker in motion: tracker.clear()
