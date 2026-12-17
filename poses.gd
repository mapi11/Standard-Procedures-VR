extends Node
const CHANNEL=48319
const TAG="spvr_pose1"
var actors={}
var peers={}
var poses={}
var lobby=0
var refresh=0.0
var send_time=0.0
var share=OS.get_environment("SPVR_SHARE")=="1"
var steam=Engine.get_singleton("Steam")
var net
var reported=false

func _ready():
    net=get_node_or_null("/root/Network")
    get_tree().node_added.connect(track)
    for n in get_tree().root.find_children("*","Node",true,false): track(n)

func track(n):
    if n.get_script() and n.get_script().resource_path=="res://player/player.gd":
        actors[n.get_instance_id()]=weakref(n)
        n.tree_exiting.connect(func(): actors.erase(n.get_instance_id()))

func discover():
    peers.clear()
    if not share or not steam or not net or not net.lobby_id or net.is_offline_lobby:
        lobby=0
        poses.clear()
        return
    if lobby!=net.lobby_id:
        lobby=net.lobby_id
        poses.clear()
        steam.setLobbyMemberData(lobby,TAG,"1")
    for i in steam.getNumLobbyMembers(lobby):
        var id=steam.getLobbyMemberByIndex(lobby,i)
        if id!=net.steam_id and steam.getLobbyMemberData(lobby,id,TAG)=="1":
            peers[id]=true

func encode(pair):
    var buf=PackedByteArray()
    buf.resize(64)
    buf.encode_u64(0,lobby)
    for i in 2:
        var t:Transform3D=pair[i]
        var q=t.basis.orthonormalized().get_rotation_quaternion()
        var values=[t.origin.x,t.origin.y,t.origin.z,q.x,q.y,q.z,q.w]
        for j in 7: buf.encode_float(8+i*28+j*4,values[j])
    return buf

func decode(buf):
    if not buf is PackedByteArray or buf.size()!=64 or buf.decode_u64(0)!=lobby: return []
    var result=[]
    for i in 2:
        var k=8+28*i
        var p=Vector3(buf.decode_float(k),buf.decode_float(k+4),buf.decode_float(k+8))
        var q=Quaternion(buf.decode_float(k+12),buf.decode_float(k+16),buf.decode_float(k+20),buf.decode_float(k+24))
        if not p.is_finite() or not q.is_finite() or p.length()>1.5 or abs(q.length_squared()-1)>0.01: return []
        result.append(Transform3D(Basis(q.normalized()),p))
    return result

func exchange(pair):
    for id in peers:
        steam.sendMessageToUser(id,encode(pair) if pair else PackedByteArray([1]),0,CHANNEL)
    for msg in steam.receiveMessagesOnChannel(CHANNEL,32):
        var id=msg.get("identity",msg.get("remote_steam_id",msg.get("steam_id",0)))
        if not reported:
            print("SPVR pose fields ",msg.keys())
            reported=true
        if not peers.has(id): continue
        var data=decode(msg.get("payload"))
        if data: poses[id]=[Time.get_ticks_msec(),data]

func apply_pose(body,frame,pair):
    if not is_instance_valid(body) or not body.get("armL_manager"): return
    for i in 2:
        var arm=body.armL_manager if i==0 else body.armR_manager
        if not is_instance_valid(arm) or not is_instance_valid(arm.ik_target): continue
        var target:Transform3D=frame*pair[i]
        var shoulder:Vector3=arm.upper_arm.global_position
        target.origin=shoulder+(target.origin-shoulder).limit_length(0.78)
        arm.ik_target.global_transform=target

func tick(dt,vr):
    refresh-=dt
    if refresh<=0:
        discover()
        refresh=1.5
    var pair=[]
    if vr.enabled and not vr.panel.visible and vr.touch.pads[0].get_has_tracking_data() and vr.touch.pads[1].get_has_tracking_data():
        for pad in vr.touch.pads:
            pair.append(vr.head.global_transform.affine_inverse()*pad.global_transform)
    send_time-=dt
    if share and peers and send_time<=0:
        send_time=0.05
        exchange(pair)
    for ref in actors.values():
        var player=ref.get_ref()
        if not player or not is_instance_valid(player.avatar): continue
        var body=player.avatar
        if pair and player.camera==get_tree().root.get_camera_3d():
            continue
        elif peers.has(player.id) and poses.has(player.id) and Time.get_ticks_msec()-poses[player.id][0]<300:
            apply_pose(body,body.camera_target.global_transform.orthonormalized(),poses[player.id][1])

