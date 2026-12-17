extends RefCounted

const PHONE=preload("res://objects/items/utility/mission/vip_phone.gd")
var arm
var active=false
var wait_release=false
var previous_b=false
var opened_by_combo=false
var guide
var digit=4
var stick_down=false
var clicked=false
var erase=false
var canvas
var original=Transform2D.IDENTITY

func layout(phone):
    var next=phone.contents_canvas if active else null
    if is_instance_valid(canvas) and canvas!=next: canvas.transform=original
    if not next:
        canvas=null
        return
    if canvas!=next:
        canvas=next
        original=canvas.transform
    var size=canvas.get_viewport().get_visible_rect().size
    var rect=phone.button_container.get_global_rect()
    if not rect.has_area(): return
    # Keep the original keypad and the adjacent note together, with space for hints.
    var factor=clampf(size.y/485.0,1.0,3.5)
    var center=Vector2(size.x*0.44,size.y*0.455)
    canvas.transform=Transform2D(0.0,Vector2.ONE*factor,0.0,center-rect.get_center()*factor)

func setup(head):
    guide=Label3D.new()
    guide.position=Vector3(0,-0.43,-1.15)
    guide.layers=1<<19
    guide.font_size=36
    guide.pixel_size=0.00072
    guide.outline_size=9
    guide.no_depth_test=true
    guide.render_priority=125
    guide.modulate=Color("82ffea")
    guide.hide()
    head.add_child(guide)

func find_arm(body):
    if not body or not body.is_vip or not body.alive: return null
    for side in [body.armR_manager,body.armL_manager]:
        if side and side.attached_item is PHONE: return side
    return null

func update(body,popup,combo,b,select):
    arm=find_arm(body)
    if guide: guide.hide()
    var phone=arm.attached_item if arm else null
    var edge=combo and not opened_by_combo
    opened_by_combo=combo
    var back=b and not previous_b
    previous_b=b
    if not select: wait_release=false
    active=false
    if not phone or popup or body.is_ragdoll or body.is_stunned or body.is_arrested:
        layout(null)
        return false
    var shown=phone.contents_canvas.visible
    if (edge and not phone.is_held_to_ear) or (shown and back):
        phone.mount_item.emit(arm,arm.other_arm)
        wait_release=true
    active=phone.contents_canvas.visible
    layout(phone)
    if not shown and active:
        clicked=true
        digit=4
        erase=false
        stick_down=false
    if guide and active:
        guide.text="Стик — цифра   RT / A — ввод   LT — очистить   B — закрыть" if phone.is_in_capture_point else "Нет сигнала  ·  B — закрыть"
        if phone.number_dialed: guide.text="Номер набран  ·  B — закрыть, затем удерживай триггер руки с телефоном"
        guide.show()
    return shown or active or edge

func hint(body):
    var side=find_arm(body)
    if not side: return ""
    var phone=side.attached_item
    if not phone.is_in_capture_point: return "VIP   ·   Подойди к точке связи"
    if phone.is_held_to_ear:
        return "Не отпускай триггер   ·   %.1f с" % phone.respond_timer.time_left
    if phone.number_dialed:
        return "Звонок   ·   Удерживай "+("правый" if side==body.armR_manager else "левый")+" триггер"
    return "VIP   ·   X + A — набрать номер"

func keypad(touch,stick,press,clear_key):
    var phone=arm.attached_item
    if stick.length()<0.34: stick_down=false
    if stick.length()>0.62 and not stick_down:
        stick_down=true
        if abs(stick.y)>abs(stick.x):
            if digit==9: digit=7 if stick.y>0 else 1
            elif stick.y>0: digit=digit-3 if digit>=3 else 9
            else: digit=digit+3 if digit<6 else 9
        elif digit!=9:
            digit=digit-digit%3+posmod(digit%3+(1 if stick.x>0 else -1),3)
    var key=phone.button_container.get_child(digit)
    touch.cursor=key.get_global_transform_with_canvas()*(key.size*0.5)
    touch.pointer.position=touch.cursor-Vector2(6,6)
    touch.pointer.show()
    if not wait_release and phone.is_in_capture_point and not phone.number_dialed:
        if press and not clicked and not key.disabled: key.pressed.emit()
        elif clear_key and not erase and not phone.clear_button.disabled: phone.clear_button.pressed.emit()
        var line=""
        for num in phone.phone_numbers:
            if not phone.answered_phone_numbers.has(num): line+=num+"   "
        guide.text=line.strip_edges()+"\n"+phone.current_entered_numbers+"   [ "+str((digit+1)%10)+" ]\nСтик — цифра   RT / A — ввод   LT — очистить   B — закрыть"
        guide.position.y=-0.32
    clicked=press
    erase=clear_key
