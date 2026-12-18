extends RefCounted
const MED=preload("res://objects/items/medical/medicine.gd")

var labels=[]

func setup(parent):
    for i in 2:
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
