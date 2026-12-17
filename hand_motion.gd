extends RefCounted

const MELEE=preload("res://objects/items/melee/melee.gd")
var points=[]
var target
var prior=0
var armed=0
var since=0
var swing=0.0
var speed=Vector3.ZERO

func clear():
    if is_instance_valid(target) and target is MELEE:
        target.process_physics_priority=prior
        target.held_direction=Vector2.ZERO
    target=null
    points.clear()
    armed=0
    swing=0
    speed=Vector3.ZERO

func sample(item,pos,basis,dt):
    if not is_instance_valid(item):
        clear()
        return
    if not is_instance_valid(target) or target!=item:
        clear()
        target=item
        if item is MELEE:
            prior=item.process_physics_priority
            item.process_physics_priority=15001
    if not pos.is_finite() or dt>0.1 or (points and points.back()[0].distance_to(pos)>0.42):
        clear()
        return
    var t=points.back()[1]+dt if points else 0.0
    points.append([pos,t])
    while points.size()>2 and t-points[1][1]>=0.065: points.pop_front()
    var span=t-points[0][1]
    if span<0.028: return
    speed=(basis*((pos-points[0][0])/span)).limit_length(7.0)
    if item is MELEE:
        swing=maxf(0,swing-dt)
        if speed.length()>1.55: swing=0.105

func melee(arm,allow):
    if not is_instance_valid(target) or not target is MELEE or arm.attached_item!=target: return
    if not allow: swing=0.0
    if not allow or target.is_resting or swing<=0:
        target.held_direction=Vector2.ZERO
        return
    var local=arm.human.pivot.global_basis.inverse()*speed
    var direction=Vector2(local.x,-local.y)
    target.held_direction=direction.normalized() if direction.length()>0.1 else Vector2(0,1)
    # The game's own hurtcast, velocity threshold, armor and hit cooldown decide damage.
    if speed.length()>target.damage_speed_threshold and target.linear_velocity.length()<speed.length():
        target.linear_velocity=speed.limit_length(6.5)

func begin(item):
    armed=item.get_instance_id()
    since=Time.get_ticks_msec()

func release(arm):
    var id=armed
    armed=0
    var item=arm.attached_item
    if not is_instance_valid(item) or item.get_instance_id()!=id or item!=target or item.anchor_master!=arm or not item.is_attached: return []
    if Time.get_ticks_msec()-since<145 or speed.length()<0.85: return []
    # Match the maximum magnitude of the native 2.0 charge with a (1.8, 0.6) vector.
    var strength=minf(speed.length()/2.0,2.0)
    return [strength,speed.normalized()*1.89]
