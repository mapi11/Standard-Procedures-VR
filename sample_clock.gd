extends RefCounted

# Per-hand tracking-space samples. Never change the native simulation rate.
var last=Transform3D.IDENTITY
var stamp=-1
var interval=0.0
var valid=0
var vel=Vector3.ZERO
var spin=Vector3.ZERO
var steady=Vector3.ZERO
var strength=0.0
var applied=0.0

func clear():
    stamp=-1
    valid=0
    strength=0.0
    applied=0.0
    vel=Vector3.ZERO
    steady=Vector3.ZERO
    spin=Vector3.ZERO

func sample(pose,now):
    if not pose.is_finite():
        clear()
        return
    if stamp<0:
        last=pose
        stamp=now
        return
    var dt=(now-stamp)*0.000001
    if dt<0.003: return
    var dp=pose.origin-last.origin
    var q=(pose.basis*last.basis.transposed()).get_rotation_quaternion()
    if q.w<0: q=-q
    if dt>0.022223 or dp.length()>0.16 or q.get_angle()>0.70:
        clear()
        last=pose
        stamp=now
        return
    if dp.length_squared()<1e-12 and q.get_angle()<0.0001: return
    last=pose
    stamp=now
    interval=dt if valid==0 else lerpf(interval,dt,0.22)
    valid+=1
    var raw=(dp/dt).limit_length(5.0)
    var omega=(q.get_axis()*q.get_angle()/dt).limit_length(15.0)
    var alpha=1.0-exp(-dt*95.0)
    vel=raw if raw.dot(vel)<0 else vel.lerp(raw,alpha)
    spin=omega if omega.dot(spin)<0 else spin.lerp(omega,alpha)
    steady=steady.lerp(vel,1.0-exp(-dt*20.0))
    var hz=1.0/interval
    strength=0.0 if valid<3 else clampf((hz-40.0)/50.0,0.0,1.0)

func predict(local,base,now):
    applied=0.0
    if strength<=0 or stamp!=now: return base
    applied=strength
    var speed=vel.length()
    var target=local
    applied*=1.0-smoothstep(0.7,1.35,speed)
    var stable=smoothstep(0.03,0.075,steady.dot(vel.normalized()))
    var factor=maxf(smoothstep(0.035,0.22,speed),stable*0.50)
    target.origin+=(vel*0.022*factor).limit_length(0.055)
    var turn=spin.length()
    if turn>0.08:
        target.basis=Basis(spin/turn,minf(turn*0.018,0.14))*local.basis
    return base.interpolate_with(target,applied)
