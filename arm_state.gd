extends RefCounted

# Item and melee managers append this one-frame rest pose every physics tick.
# Timed holds, callbacks and reloads must still run uninterrupted.
static func available(arm):
    var queue=arm.arm_action_queue
    if queue.is_empty(): return true
    if queue.size()!=1: return false
    var step=queue[0]
    return step.type==arm.ACTION_HOLD and is_zero_approx(step.duration)
