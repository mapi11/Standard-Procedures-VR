extends RefCounted
const ArmState=preload("res://arm_state.gd")
const WEAPON=preload("res://objects/items/weapons/weapon.gd")
const GRENADE=preload("res://objects/items/utility/grenades/grenade.gd")
const SAW=preload("res://objects/items/utility/powertools/circular_saw.gd")
const BELT=preload("res://objects/items/weapons/weapon_belt_fed.gd")

const MASK=preload("res://objects/items/utility/equipment/gasmask.gd")
const CASE=preload("res://objects/items/utility/equipment/beer_case.gd")
const BEER=preload("res://objects/items/utility/equipment/beer.gd")
const GL=preload("res://objects/items/weapons/weapon_launcher.gd")
const RPG=preload("res://objects/items/weapons/weapon_rpg.gd")
const MOLOTOV=preload("res://objects/items/utility/grenades/molotov.gd")
const REVOLVER=preload("res://objects/items/weapons/weapon_revolver.gd")

static func drum(item):
    return item is REVOLVER and item.id=="rg"

static func round_matches(item,ammo):
    if not is_instance_valid(ammo): return false
    if item is GL: return str(ammo.id).contains(item.launcher_ammo_id)
    return drum(item) and str(ammo.id).contains("vog_grenade")

static func load_round(main,off):
    var item=main.attached_item
    if not round_matches(item,off.attached_item): return false
    if item is GL:
        if item.launcher_loaded: return false
        item.insert_launcher_ammo(main,off)
    else:
        if not item.open or not item.can_load or item.bullets_left>=item.max_bullets: return false
        item.mount_item.emit(main,off)
    return true

static func use_gear(main,off):
    var item=main.attached_item
    if item is MASK:
        if not main.human.has_gasmask: item.do_primary_action.emit(main,off)
    elif item is CASE:
        if not item.grabbing_in_progress and item.beer_index<item.all_beer_meshes.size():
            item.mount_item.emit(main,off)
    elif item is BEER and item.can_uncap and not item.opened:
        item.mount_item.emit(main,off)

static func hint(item):
    if item is MASK: return "Gas mask · Trigger to equip"
    if item is CASE:
        return "Beer case · Empty" if item.beer_index>=item.all_beer_meshes.size() else "Beer case · Free hand Grip or X + A"
    if item is BEER:
        if not item.opened: return "Beer · Grip cap or X + A"
        if item.empty: return "Beer · Empty"
        return "Beer · Hold Trigger and tilt up · %d%%" % roundi(item.contents*100)
    if item is GL: return "GL · X + Trigger" if item.launcher_loaded else "GL · Load VOG with Grip or X + A"
    if drum(item):
        if item.open: return "RG · Grip VOG at drum · Empty Grip to close"
        return "RG · Grip drum to open"
    if item is RPG: return "RPG · Pull pin with Grip or X + A" if not item.primed else ""
    if item is MOLOTOV: return "Molotov · Grip wick or X + A" if not item.primed else "Molotov · Release Grip during swing"
    return ""

static func special(body,edge):
    for main in [body.armR_manager,body.armL_manager]:
        if not is_instance_valid(main): continue
        var item=main.attached_item
        var off=main.other_arm
        if not off: continue
        var round_ready=round_matches(item,off.attached_item)
        var gear=item is MASK or ((item is CASE or item is BEER) and not off.attached_item)
        var prepare=(item is RPG or item is MOLOTOV or drum(item)) and not off.attached_item
        if not (item is SAW or item is BELT or prepare or round_ready or gear): continue
        if not edge or not body.alive or body.is_bound or body.is_arrested or body.is_stunned or body.frozen or body.consciousness<=0: return true
        if not ArmState.available(main) or not ArmState.available(off): return true
        if not body.player or not body.player.input_queue_cooldown.is_stopped(): return true
        if gear:
            use_gear(main,off)
            return true
        if round_ready:
            load_round(main,off)
            return true
        if prepare:
            if drum(item): item.do_secondary_action.emit(main,off)
            elif not item.primed: item.mount_item.emit(main,off)
            return true
        if off.attached_item and (item is SAW or not item.is_cover_raised): return true
        item.mount_item.emit(main,off)
        print("SPVR special mount ",item.name," ",main.direction)
        return true
    return false

var pulls=[{},{}]

func reset():
    pulls=[{},{}]

func close_to(point,pos,palm,radius):
    return is_instance_valid(point) and point.global_position.distance_to(pos)<radius and point.global_position.distance_to(palm)<radius+0.08

const MAG_OUT=0.22
const MAG_IN=0.23
const RACK=0.20
const COVER=0.21
const ROUND=0.23
const BOLT=preload("res://objects/items/weapons/weapon_bolt_action.gd")
const BARREL=preload("res://objects/items/weapons/weapon_barrel.gd")

# Pick one useful next step. Do not mark an already chambered weapon while aiming.
func reload_point(main):
    if not is_instance_valid(main) or not is_instance_valid(main.other_arm): return null
    var item=main.attached_item
    var off=main.other_arm
    if not item is WEAPON or item is RPG or not ArmState.available(main) or not ArmState.available(off): return null
    var spare=off.attached_item
    if item is GL and round_matches(item,spare):
        return item.launcher_load_point if not item.launcher_loaded else null
    if spare and not compatible(item,spare): return null
    if drum(item):
        if not item.open: return item.cylinder if not spare and item.bullets_left==0 else null
        if spare: return item.magazine_point if item.can_load and item.bullets_left<item.max_bullets else null
        return item.cylinder if item.bullets_left>0 else null
    if item is BARREL or item is REVOLVER:
        if spare and item.open and item.bullets_left<item.max_bullets: return item.magazine_point
        return null
    var mag=item.find_attachment("magazine")
    var ready=item.bullets_left>0
    if item is BOLT: ready=item.is_chambered_shell_active
    if item is BELT:
        if not item.can_toggle_cover: return null
        if not item.is_cover_raised:
            if not mag or mag.bullets_left<=0: return item.cover_point
        elif item.is_locked_in:
            return item.magazine_point if not spare else null
        elif mag and not spare and (ready or mag.bullets_left<=0):
            return item.cover_point
    if spare:
        return item.magazine_point if not mag else null
    if mag and mag.bullets_left<=0: return item.magazine_point
    if not ready and item.can_chamber_round and (mag or (item is BOLT and item.bullets_left>0)):
        return item.rack_point
    return null

func compatible(weapon,item):
    for key in weapon.valid_magazine_ids:
        if str(item.id).contains(key): return true
    return false

func start(arm,pos,palm,i):
    var main=arm.other_arm
    var item=main.attached_item
    if not is_instance_valid(item) or not ArmState.available(main) or not ArmState.available(arm): return false
    if not arm.attached_item and item is CASE:
        for bottle in item.all_beer_meshes:
            if bottle.visible and close_to(bottle,pos,palm,0.17):
                use_gear(main,arm)
                return true
        return false
    if not arm.attached_item and item is BEER and not item.opened and close_to(item.beer_cap,pos,palm,0.13):
        use_gear(main,arm)
        return true
    var data={"id":item.get_instance_id(),"start":item.to_local(pos),"time":Time.get_ticks_msec()}
    if round_matches(item,arm.attached_item):
        var point=item.launcher_load_point if item is GL else item.magazine_point
        if close_to(point,pos,palm,ROUND) or (drum(item) and close_to(item.cylinder,pos,palm,ROUND)):
            load_round(main,arm)
            return true
        if not close_to(point,pos,palm,0.34): return false
        data["round_id"]=arm.attached_item.get_instance_id()
    elif drum(item):
        if arm.attached_item or not (close_to(item.cylinder,pos,palm,COVER) or close_to(item.magazine_point,pos,palm,COVER)): return false
        item.do_secondary_action.emit(main,arm)
        return true
    elif item is MOLOTOV and not item.primed and not arm.attached_item and close_to(item.pin_point,pos,palm,0.15):
        item.mount_item.emit(main,arm)
        return true
    elif (item is GRENADE or item is RPG) and not item.primed and not arm.attached_item and close_to(item.pin_point,pos,palm,0.135):
        data["pin"]=true
    elif item is SAW and not arm.attached_item and not item.revved and close_to(item.pull_offhand_point,pos,palm,0.17):
        data["starter"]=true
    elif item is RPG: return false
    elif item is WEAPON:
        var mag=item.find_attachment("magazine")
        var near_mag=close_to(item.magazine_point,pos,palm,MAG_IN if arm.attached_item else MAG_OUT)
        if arm.attached_item:
            if not compatible(item,arm.attached_item): return false
            if item is BELT and (not item.is_cover_raised or item.is_locked_in): return close_to(item.magazine_point,pos,palm,0.36)
            if not mag and (near_mag or close_to(item.magazine_point,arm.attached_item.global_position,palm,MAG_IN)):
                item.mount_item.emit(main,arm)
                print("SPVR magazine insert requested ",arm.direction)
                return true
            if close_to(item.magazine_point,pos,palm,0.36):
                if not mag:
                    data["insert"]=arm.attached_item.get_instance_id()
                    pulls[i]=data
                return true
            return false
        if item is BELT and close_to(item.cover_point,pos,palm,COVER) and item.can_toggle_cover:
            data["cover"]=-1 if item.is_cover_raised else 1
        if mag and near_mag and (not item is BELT or (item.is_cover_raised and item.is_locked_in)): data["mag"]=true
        if close_to(item.rack_point,pos,palm,RACK): data["rack"]=true
        if not data.has("cover") and not data.has("mag") and not data.has("rack"): return false
    else: return false
    pulls[i]=data
    return true

func detect(data,d):
    if data.has("starter") and d.length()>0.10: return "starter"
    if data.has("cover") and not data.has("mag") and d.z*data.cover>0.07 and abs(d.z)>abs(d.y): return "cover"
    if data.has("pin") and d.length()>0.085: return "pin"
    if data.has("rack") and -d.y>0.065 and (not data.has("mag") or -d.y> -d.z): return "rack"
    if data.has("mag") and -d.z>0.075: return "mag"
    return ""

func update(arm,pos,i):
    var data=pulls[i]
    var main=arm.other_arm
    var item=main.attached_item
    if not is_instance_valid(item) or item.get_instance_id()!=data.id or not ArmState.available(arm) or not ArmState.available(main) or Time.get_ticks_msec()-data.time>2500:
        pulls[i]={}
        return false
    if data.has("round_id"):
        if not is_instance_valid(arm.attached_item) or arm.attached_item.get_instance_id()!=data.round_id:
            pulls[i]={}
            return false
        var point=item.launcher_load_point if item is GL else item.magazine_point
        var palm=arm.hand.to_global(Vector3(0,0.11,0))
        if not close_to(point,pos,palm,ROUND) and not (drum(item) and close_to(item.cylinder,pos,palm,ROUND)): return false
        pulls[i]={}
        return load_round(main,arm)
    if data.has("insert"):
        if not is_instance_valid(arm.attached_item) or arm.attached_item.get_instance_id()!=data.insert or item.find_attachment("magazine"):
            pulls[i]={}
            return false
        if item is BELT and (not item.is_cover_raised or item.is_locked_in):
            pulls[i]={}
            return false
        if not close_to(item.magazine_point,pos,arm.hand.to_global(Vector3(0,0.11,0)),MAG_IN): return false
        pulls[i]={}
        item.mount_item.emit(main,arm)
        print("SPVR magazine insert requested ",arm.direction)
        return true
    if arm.attached_item:
        pulls[i]={}
        return false
    var kind=detect(data,item.to_local(pos)-data.start)
    if kind=="": return false
    pulls[i]={}
    if kind=="rack": item.do_secondary_action.emit(main,arm)
    elif kind=="starter" and not item.revved: item.mount_item.emit(main,arm)
    elif kind=="cover" and item.can_toggle_cover: item.mount_item.emit(main,arm)
    elif kind=="pin" or (kind=="mag" and item.find_attachment("magazine")): item.mount_item.emit(main,arm)
    else: return false
    print("SPVR gesture ",kind," ",arm.direction)
    return true
