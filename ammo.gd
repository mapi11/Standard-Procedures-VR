extends RefCounted
const MED=preload("res://objects/items/medical/medicine.gd")

var labels=[]
var rings=[]

func ring_texture():
    var img=Image.create(17,17,false,Image.FORMAT_RGBA8)
    img.fill(Color.TRANSPARENT)
    for y in 17:
        for x in 17:
            var r=Vector2(x-8,y-8).length()
            if r>=5.5 and r<7.0: img.set_pixel(x,y,Color.WHITE)
            elif r>=4.5 and r<8.0: img.set_pixel(x,y,Color(0,0,0,0.42))
    return ImageTexture.create_from_image(img)

func mark_reload(body,head,grip,shown):
    for i in rings.size():
        var ring=rings[i]
        ring.hide()
        if not shown or not is_instance_valid(body) or not body.alive or body.is_bound or body.is_arrested or body.is_stunned or body.frozen or body.consciousness<=0 or grip.recovery_time>0: continue
        var main=body.armL_manager if i==0 else body.armR_manager
        var point=grip.gestures.reload_point(main)
        if not is_instance_valid(point) or not point.is_inside_tree(): continue
        var delta=point.global_position-head.global_position
        if not delta.is_finite() or delta.dot(-head.global_basis.z)<0.12 or delta.length_squared()>2.25: continue
        ring.global_position=point.global_position
        ring.pixel_size=clampf(delta.length()*0.003,0.0007,0.002)
        ring.show()

func setup(parent):
    var texture=ring_texture()
    for i in 2:
        var ring=Sprite3D.new()
        ring.texture=texture
        ring.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
        ring.billboard=BaseMaterial3D.BILLBOARD_ENABLED
        ring.modulate=Color(1,1,1,0.27)
        ring.no_depth_test=true
        ring.render_priority=5
        ring.layers=1<<19
        ring.hide()
        parent.add_child(ring)
        rings.append(ring)
        var label=Label3D.new()
        label.outline_render_priority=6
        label.name="VRMagazineLeft" if i==0 else "VRMagazineRight"
        label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
        label.font_size=42
        label.outline_size=10
        label.outline_modulate=Color("101010")
        label.no_depth_test=true
        label.render_priority=8
        label.hide()
        parent.add_child(label)
        labels.append(label)

func update(body,head,show_in_world):
    if not show_in_world:
        for ring in rings: ring.hide()
    for i in labels.size():
        var label=labels[i]
        var item=null
        if show_in_world and is_instance_valid(body) and body.alive:
            var arm=body.armL_manager if i==0 else body.armR_manager
            if is_instance_valid(arm): item=arm.attached_item
        if not is_instance_valid(item) or not (item.is_in_group("magazine") or item is MED) or item.max_bullets<=0:
            label.hide()
            continue
        var count=maxi(item.bullets_left,0)
        var capacity=int(item.max_bullets)
        var value=str(count)+" / "+str(capacity)
        if label.text!=value:
            label.text=value
            label.modulate=Color("ff6558") if count==0 else (Color("ffc65a") if count*4<=capacity else Color.WHITE)
        var side=-1.0 if i==0 else 1.0
        var eye=head.global_transform
        var pos=item.global_position+eye.basis.y*0.102+eye.basis.x*(0.059*side)
        var offset=pos-eye.origin
        if not offset.is_finite() or offset.dot(-eye.basis.z)<0.075:
            label.hide()
            continue
        label.global_position=pos
        label.pixel_size=clampf(offset.length()*0.00112,0.00032,0.00105)
        label.show()
