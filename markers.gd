extends RefCounted

const POINT=preload("res://objects/interaction_point.gd")
const CAPTURE=preload("res://levels/mechanics/capture_point.gd")
const VR_EXCLUDE=1<<18
var captures={}
var prompts={}
var tags={}
var binding=RegEx.new()

func setup(parent,viewport):
    viewport.canvas_cull_mask=viewport.canvas_cull_mask & ~VR_EXCLUDE
    binding.compile("\\[\\s*[^\\]]+\\s*\\]")
    var tree=parent.get_tree()
    tree.node_added.connect(track)
    for n in tree.root.find_children("*","Area3D",true,false): track(n)

func track(n):
    if not (n is POINT or n is CAPTURE): return
    if n.is_node_ready(): register(n)
    else: n.ready.connect(register.bind(n),CONNECT_ONE_SHOT)

func register(n):
    var id=n.get_instance_id()
    if n is CAPTURE:
        captures[id]=n
        n.tree_exiting.connect(remove_capture.bind(id),CONNECT_ONE_SHOT)
    elif is_instance_valid(n.interface):
        var cb=visibility.bind(n)
        if not n.interface.visibility_changed.is_connected(cb):
            n.interface.visibility_changed.connect(cb)
        visibility(n)

func visibility(point):
    var id=point.get_instance_id()
    if point.interface.is_visible_in_tree(): prompts[id]=point
    else: prompts.erase(id)

func remove_capture(id):
    captures.erase(id)
    if tags.has(id):
        if is_instance_valid(tags[id]): tags[id].queue_free()
        tags.erase(id)

func vr_text(text):
    if not "[" in text: return text
    var rows=text.split("\n")
    for i in rows.size():
        var row=rows[i]
        var key="X + Grip"
        if "Pick up" in row: key="Grip"
        elif "Pull" in row: key="X + Left Grip"
        elif "Push" in row: key="Grip"
        elif "Toggle" in row: key="X"
        rows[i]=binding.sub(row,key,true)
    return "\n".join(rows)

func new_tag(head):
    var tag=Label3D.new()
    tag.outline_render_priority=6
    tag.layers=1<<19
    tag.font_size=42
    tag.outline_size=11
    tag.modulate=Color.WHITE
    tag.outline_modulate=Color("101010")
    tag.render_priority=8
    tag.no_depth_test=true
    tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    head.add_child(tag)
    return tag

func update(body,head,shown):
    for id in prompts.keys():
        var p=prompts[id]
        if not is_instance_valid(p):
            prompts.erase(id)
            continue
        for label in [p.description_label,p.title_label]:
            if is_instance_valid(label) and "[" in label.text:
                label.text=vr_text(label.text)
    var visible=shown and body and body.alive and not head.get_node("/root/Globals").hud_hidden
    for id in captures:
        var point=captures[id]
        var marker=point.dynamic_label
        var alert=visible and body.team!=1 and point.activity_reported and marker.enabled
        if not visible or not point.active or (not alert and (body.team!=1 or not marker.enabled)):
            if tags.has(id): tags[id].hide()
            continue
        if not tags.has(id):
            tags[id]=new_tag(head)
            # Keep desktop markers in the original viewport only.
            marker.info.visibility_layer=VR_EXCLUDE
            for child in marker.info.find_children("*","Control",true,false):
                child.visibility_layer=VR_EXCLUDE
        var tag=tags[id]
        var delta=head.to_local(marker.global_position)
        var meters=head.global_position.distance_to(point.global_position)
        var flat=Vector2(delta.x,delta.z).length()
        var yaw=atan2(delta.x,-delta.z)
        var pitch=atan2(delta.y,flat)
        var x=clampf(yaw,-0.51,0.51)
        var y=clampf(pitch,-0.32,0.32)
        var arrow="◇"
        if abs(yaw)>0.51: arrow="←" if yaw<0 else "→"
        elif abs(pitch)>0.32: arrow="↑" if pitch>0 else "↓"
        var dist=clampf(delta.length(),1.7,12.0)
        tag.position=Vector3(sin(x)*cos(y),sin(y),-cos(x)*cos(y))*dist
        tag.pixel_size=0.00052*dist
        var title="VIP · %d m" % roundi(meters)
        if body.is_vip and meters<1.6: title="VIP · Nearby"
        if alert: title="Unauthorized activity · %d m" % roundi(meters)
        tag.text=arrow+"  "+title
        tag.show()
