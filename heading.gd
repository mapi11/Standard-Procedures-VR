extends RefCounted

# Keep the XR tracking space stationary when the avatar turns to follow the HMD.
# Stick rotations still turn the whole tracking space.
var followed=0.0
var last_heading=0.0
var base=Basis.IDENTITY
var actor=0

func update(body,tracked,dt,center,allow):
    var z=tracked.z.normalized()
    if Vector2(z.x,z.z).length_squared()>0.03:
        last_heading=atan2(z.x,z.z)
    if center or actor!=body.get_instance_id():
        followed=last_heading
        actor=body.get_instance_id()
        base=Basis(Vector3.UP,body.pivot.global_rotation.y+PI-followed)
    if body.is_ragdoll or not body.alive or body.is_stunned or body.frozen: return base
    if allow and body.authority and not body.input_holding_freelook and not body.input_holding_blindfire:
        var err=wrapf(last_heading-followed,-PI,PI)
        var slack=deg_to_rad(10.0)
        var gap=err-clampf(err,-slack,slack)
        var limit=deg_to_rad(240.0)*dt
        var turn=clampf(gap*(1.0-exp(-11.0*dt)),-limit,limit)
        var pivot=body.pivot
        pivot.rotation.y=wrapf(pivot.rotation.y+turn,-PI,PI)
        followed=wrapf(followed+turn,-PI,PI)
        # Native +Z forward is opposite the local OpenXR camera direction.
        var pitch=clampf(asin(clampf(z.y,-1.0,1.0)),deg_to_rad(-75),deg_to_rad(75))
        pivot.rotation.x=lerpf(pivot.rotation.x,pitch,1.0-exp(-12.0*dt))
    base=Basis(Vector3.UP,body.pivot.global_rotation.y+PI-followed)
    return base
