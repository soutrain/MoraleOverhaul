# MO15: supply diagnostics only; no change to material requirements or dispatch.
proc mo15_read {script} {
    if {[catch {uplevel 1 $script} result]} {return [list error $result]}
    return $result
}
proc mo15_item {item bar {worker 0}} {
    if {![obj_valid $item]} {return [list id $item valid 0]}
    set result [list id $item valid 1]
    foreach cmd {get_objclass get_owner get_lock get_prodalloclock is_contained get_instore get_visibility get_pos} {
        lappend result $cmd [mo15_read [list $cmd $item]]
    }
    if {[obj_valid $bar]} {lappend result in_bar [mo15_read [list inv_find_obj $bar $item]]}
    if {$worker!=0 && [obj_valid $worker]} {lappend result in_worker [mo15_read [list inv_find_obj $worker $item]]}
    return $result
}
proc mo15_items {items bar {worker 0}} {
    set result {}
    foreach item $items {lappend result [mo15_item $item $bar $worker]}
    return $result
}
proc mo15_supply {event actor bar detail {interval 10}} {
    global mo15_last_supply
    catch {
        if {![obj_valid $bar] || [get_objclass $bar]!="Bar" || [get_owner $bar]!=[get_local_player]} {return}
        set key [list $event $actor $bar]
        set now [gettime]
        if {$interval>0 && [info exists mo15_last_supply($key)]} {
            set prev $mo15_last_supply($key)
            if {$now >= [lindex $prev 0] && $now-[lindex $prev 0]<$interval && [string equal $detail [lindex $prev 1]]} {return}
        }
        set mo15_last_supply($key) [list $now $detail]
        call_method $bar mo15_supply_trace $event $actor $detail
    }
}
proc mo15_worker_summary {owner} {
    set result {}
    foreach g [obj_query 0 -type gnome -owner $owner] {
        if {![obj_valid $g]} {continue}
        set row [list id $g state [mo15_read [list state_get $g]] auto [mo15_read [list get_prodautoschedule $g]] leisure [mo15_read [list get_remaining_sparetime $g]] workplace [mo15_read [list ref_get $g ::current_workplace]] idle_since [mo15_read [list ref_get $g ::mo_bar_idle_since]] job [mo15_read [list ref_get $g ::mo_bar_job]] space [mo15_read [list expr {[inv_getsize $g]-[inv_cnt $g]}]]]
        lappend result $row
    }
    return $result
}
proc mo15_busy_actors {owner bar} {
    set result {}
    foreach g [obj_query 0 -type gnome -owner $owner] {
        if {![obj_valid $g]} {continue}
        if {![catch {ref_get $g ::current_workplace} p] && $p==$bar} {
            lappend result [list id $g state [mo15_read [list state_get $g]] job [mo15_read [list ref_get $g ::mo_bar_job]] task [mo15_read [list ref_get $g ::current_worktask]] auto [mo15_read [list get_prodautoschedule $g]] leisure [mo15_read [list get_remaining_sparetime $g]]]
        }
    }
    return $result
}

# MoralOverhaul 1.0. Bar-only scheduler.
# Bar-specific ranking and batching derived from RevisedPlanner v0.2 (Salibantes), GPLv3.
# Uses original game work execution; no RevisedPlanner class or global work scheduler.
proc mo_bar_log {event actor bar detail} {
        if {[catch {expr {[file exists MoralOverhaul_DIAGNOSTICS_ON.txt] || [file exists Data/MoralOverhaul_DIAGNOSTICS_ON.txt]}} mo_release_diag] || !$mo_release_diag} {return}
    catch {
        set fd [open MoralOverhaul_1.0_DIAG.txt a]
        set snapshot unavailable
        catch {if {[obj_valid $bar] && [get_objclass $bar]=="Bar"} {set snapshot [call_method $bar mo12_bar_status]}}
        catch {puts $fd [list MO10B t [gettime] event $event actor $actor bar $bar detail $detail status $snapshot]}
        close $fd
    }
}
proc mo_bar_eligible {bar owner} {
    if {![obj_valid $bar] || [get_objclass $bar]!="Bar" || [get_owner $bar]!=$owner} {return 0}
    return [expr {![get_boxed $bar] && [get_buildupstate $bar] && ![get_prod_pack $bar] && ![get_prod_unpack $bar] && ![get_prod_buildup $bar] && [get_prod_enabled $bar] && [get_prod_schedule $bar] && [get_prod_slot_cnt $bar Barbetrieb]!=0 && [get_prod_slot_invented $bar Barbetrieb] && [get_prod_slot_buildable $bar Barbetrieb]}]
}
proc mo_bar_release {bar worker} {
    if {![obj_valid $bar]} {return}
    if {[catch {ref_get $bar ::mo_bar_reservation} rec] || [llength $rec]!=2 || [lindex $rec 0]!=$worker} {return}
    # Clear owner before releasing locks; a stale callback cannot release a new job.
    obj_eval $bar {set ::mo_bar_reservation {}}
    foreach item [lindex $rec 1] {
        if {[obj_valid $item]} {catch {set_lock $item 0}}
    }
}
proc mo_bar_task {bar} {
    set materials {}
    if {[get_prod_materialneed $bar]} {
        set materials [call_method $bar prod_item_materials Barbetrieb]
        foreach item [inv_list $bar] {
            if {![obj_valid $item]} {continue}
            set index [lsearch -exact $materials [get_objclass $item]]
            if {$index>=0} {set materials [lreplace $materials $index $index]}
        }
    }
    catch {mo15_supply TASK_MATERIALS 0 $bar [list materialneed [get_prod_materialneed $bar] missing $materials inventory [inv_list $bar]]}
    if {[llength $materials]==0} {
        catch {mo15_supply TASK_WORK 0 $bar [list reason no_missing_materials]}
        return [list work Barbetrieb [lindex [call_method $bar prod_item_exp_infl Barbetrieb] 0] [lindex [call_method $bar prod_item_exp_incr Barbetrieb] 0]]
    }
    # Bar uses only beer. Never reserve material for unrelated production.
    foreach item $materials {if {$item!="Bier"} {catch {mo15_supply TASK_NON_BEER 0 $bar [list materials $materials]};return {}}}
    set candidates [lsort -unique [concat [obj_query $bar -class Bier -boundingbox {-200 -100 -30 +200 +100 +30} -owner {own world} -visibility own -sorting none -flagneg {locked contained}] [obj_query $bar -class Bier -boundingbox {-200 -100 -30 +200 +100 +30} -owner {own world} -visibility own -sorting none -flagneg locked -flagpos instore]]]
    if {[catch {ref_get $bar ::mo_bar_blacklist} blacklist]} {set blacklist {}}
    catch {mo15_supply TASK_CANDIDATES 0 $bar [list required [llength $materials] candidates $candidates blacklist $blacklist]}
    set x [get_posx $bar];set y [get_posy $bar];set path 0.0;set result {}
    foreach need $materials {
        set best 0;set distance 1e37
        foreach item $candidates {
            if {$item==0 || ![obj_valid $item] || [get_lock $item] || [get_objclass $item]!="Bier" || [lsearch -exact $result $item]>=0} {continue}
            set blocked 0
            foreach entry $blacklist {if {[lindex $entry 0]==$item && [gettime]-[lindex $entry 1]<450.0} {set blocked 1;break}}
            if {$blocked} {continue}
            set d [expr {abs($x-[get_posx $item])+3*abs($y-[get_posy $item])}]
            if {$d<$distance} {set distance $d;set best $item}
        }
        if {$best==0 || $distance>400} {
            catch {mo15_supply TASK_NO_COMPLETE_BATCH 0 $bar [list required [llength $materials] found $result best $best distance $distance candidates [mo15_items $candidates $bar] blacklist $blacklist]}
            return {}
        }
        set result [linsert $result 0 $best]
        set path [expr {$path+$distance}]
        set x [get_posx $best];set y [get_posy $best]
    }
    catch {mo15_supply TASK_TRANSPORT 0 $bar [list items $result distance $path required [llength $materials]]}
    return [list bringprod $result $path]
}
proc mo_bar_speed {g} {
    if {[inv_find $g Hoverboard]>=0} {return 3.0}
    if {[inv_find $g Reithamster]>=0} {return 2.1}
    return 1.5
}
proc mo_bar_can_invent {g item} {
    # Original technology requirements, without any global planner.
    if {[catch {
        set tttsection_tocall $item
        call scripts/misc/techtreetunes.tcl
        set requirements [join [set tttinvent_$item]]
    }]} {return 0}
    foreach {stat level} $requirements {if {[get_attrib $g $stat]<$level} {return 0}}
    return 1
}
proc mo_bar_score {g bar task preferred average} {
    set workplace [prod_gnome_get_preferred_workplace $g]
    set own [expr {$workplace==$bar}];set score 0.0;set speed [mo_bar_speed $g]
    if {[lindex $task 0]=="work"} {
        set target $bar
        if {$own} {set score [expr {$score+10000.0}]} else {set score [expr {$score-2000.0*[llength $preferred]}]}
        set influence [lindex $task 2]
        set exp [obj_eval $bar [list prod_getgnomeexper $g [list $influence]]]
        set score [expr {$score+$exp*200}]
        foreach gain [lindex $task 3] {
            set genre [lindex $gain 0]
            set increase [expr {[lindex $gain 1]*[obj_eval $g [list clan_exp_factor $genre]]}]
            if {[get_attrib $g $genre]<$increase*100} {set score [expr {$score+$increase*2000}]}
        }
    } else {
        set items [lindex $task 1];set target [lindex $items 0]
        set space [expr {[inv_getsize $g]-[inv_cnt $g]}]
        if {$space<=0} {return -1e37}
        set score [expr {$score-(ceil(double([llength $items])/$space)-1)*200}]
        set travel [lindex $task 2]
        if {$travel>0} {set score [expr {$score+20*($travel/$average-$travel/$speed)}]}
    }
    if {$own} {set score [expr {$score+1000.0}]} elseif {$workplace!=0 && [obj_valid $workplace] && [get_prod_total_task_cnt $workplace] && [get_prod_enabled $workplace] && [get_prodautoschedule $workplace] && [get_prod_schedule $workplace]} {
        # Preserve priority of feasible jobs at a preferred native workplace.
        foreach item [get_prod_task_list $workplace] {
            if {([get_prod_slot_invented $workplace $item] && [get_prod_slot_buildable $workplace $item]) || (![get_prod_slot_invented $workplace $item] && [mo_bar_can_invent $g $item])} {set score [expr {$score-10000.0}];break}
        }
    }
    set travel [expr {abs([get_posx $g]-[get_posx $target])+3*abs([get_posy $g]-[get_posy $target])}]
    if {$travel>500 && !$own} {return -1e37}
    if {$travel<=5} {set score [expr {$score+25}]}
    return [expr {$score-$travel/$speed}]
}
# RevisedMorale 1.0: rate the full available pool FIRST. A newly idle
# worker may win the rating while still waiting for the native engine.
proc mo17_candidate {g owner} {
    if {![obj_valid $g] || [get_owner $g]!=$owner || ![get_prodautoschedule $g] || [get_remaining_sparetime $g]!=0} {return 0}
    if {[lsearch -exact {work_idle prodfill_dispatch work_dispatch} [state_get $g]]<0} {return 0}
    if {[catch {ref_get $g ::current_workplace} place] || $place!=0} {return 0}
    return 1
}
# Same 9.5-second check as RevisedMorale's autoprodx_do, only at assignment.
# Missing timestamps in existing saves are initialized lazily.
proc mo_bar_worker_ready {g owner} {
    if {![mo17_candidate $g $owner] || [lsearch -exact {work_idle prodfill_dispatch} [state_get $g]]<0} {return 0}
    if {[catch {ref_get $g ::mo_bar_idle_since} since] || ![string is double $since] || $since>[gettime]} {
        obj_eval $g {set ::mo_bar_idle_since [gettime]}
        return 0
    }
    return [expr {[gettime]-$since>=9.5}]
}
proc mo_bar_finish {reason} {
    global mo_bar_job
    if {![info exists mo_bar_job] || [llength $mo_bar_job]!=2} {return true}
    set bar [lindex $mo_bar_job 0];set items [lindex $mo_bar_job 1]
    catch {mo15_supply JOB_BEFORE_RELEASE [get_ref this] $bar [list reason $reason items [mo15_items $items $bar [get_ref this]] inventory [inv_list this]] 0}
    set mo_bar_job {}
    if {[obj_valid $bar]} {
        mo_bar_release $bar [get_ref this]
    } else {
        foreach item $items {if {[obj_valid $item]} {catch {set_lock $item 0}}}
    }
    mo_bar_log JOB_FINISH [get_ref this] $bar [list reason $reason items $items]
    return true
}
# Like RevisedMorale's autoprod_finished, finish exactly one native round.
# Let work_dispatch enter work_idle and let the original engine offer jobs.
# Do not immediately queue another Barbetrieb. The ranked Bar scan is solely
# responsible for new assignments. Keep callback name for older saves.
proc mo_bar_round_complete {} {
    global mo_bar_job current_workplace current_worktask current_plan
    if {![info exists mo_bar_job] || [llength $mo_bar_job]!=2} {return true}
    set bar [lindex $mo_bar_job 0]
    set g [get_ref this]
    if {$current_plan!="work" || $current_worktask!="work" || $current_workplace!=$bar || [llength [lindex $mo_bar_job 1]]!=0} {return true}
    set ::mo16_yield [list $bar [gettime] native_round_finished]
    catch {mo_bar_log ROUND_RELEASE $g $bar [list reason native_round_finished]}
    return [mo_bar_finish complete]
}
# Read-only trace: distinguish native work orders from our own assignments.
proc mo_bar_native_trace {kind target} {
    global mo_bar_job current_workplace
    if {[get_owner this]!=[get_local_player]} {return}
    set bar 0
    if {[obj_valid $target] && [get_objclass $target]=="Bar"} {set bar $target}
    if {[info exists mo_bar_job] && [llength $mo_bar_job]==2} {set bar [lindex $mo_bar_job 0]}
    if {[info exists ::mo16_yield] && [llength $::mo16_yield]==3} {
        set yielded $::mo16_yield
        unset ::mo16_yield
        if {[gettime]>=[lindex $yielded 1] && [gettime]-[lindex $yielded 1]<=60} {
            mo_bar_log NATIVE_AFTER_YIELD [get_ref this] [lindex $yielded 0] [list kind $kind target $target delay [expr {[gettime]-[lindex $yielded 1]}] reason [lindex $yielded 2]]
        }
    }
    if {$bar==0} {return}
    mo_bar_log NATIVE_EVENT [get_ref this] $bar [list kind $kind target $target state [state_get this] workplace $current_workplace]
}
proc mo_bar_pickup {item} {
    global walkfail_tasks mo_bar_job
    catch {mo15_supply PICKUP_ENTER [get_ref this] [lindex $mo_bar_job 0] [list item [mo15_item $item [lindex $mo_bar_job 0] [get_ref this]] inventory [inv_list this]] 0}
    if {![obj_valid $item]} {return true}
    set walkfail_tasks {{expr 1}}
    mo_bar_pickup_native $item
    return true
}
proc mo_bar_deliver {item bar} {
    catch {mo15_supply DELIVER_ENTER [get_ref this] $bar [list item [mo15_item $item $bar [get_ref this]] inventory [inv_list this]] 0}
    if {![obj_valid $bar] || ![obj_valid $item]} {return true}
    if {[inv_find_obj this $item]>=0} {
        prod_bringtoprod $item $bar
    } else {
        if {[path this [get_pos this] [get_pos $bar]]>=0} {
            obj_eval $bar [list lappend ::mo_bar_blacklist [list $item [gettime]]]
        }
        mo_bar_log PICKUP_FAILED [get_ref this] $bar $item
    }
    return true
}
proc mo_bar_assign {bar task} {
    global current_plan current_workplace current_worktask current_workclass current_worklist last_event liebesdienst_gender mo_bar_job walkfail_tasks
    if {![mo_bar_worker_ready [get_ref this] [get_owner this]]} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason worker_not_ready task $task]};return 0}
    if {![mo_bar_eligible $bar [get_owner this]] || [get_prodautoschedule $bar]} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason bar_not_eligible task $task]};return 0}
    if {![catch {ref_get $bar ::mo_bar_reservation} existing] && [llength $existing]==2} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason reserved reservation $existing]};return 0}
    if {![catch {call_method $bar get_current_worker} worker] && $worker!=0 && [obj_valid $worker]} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason active_worker worker $worker]};return 0}
    set items {}
    if {[lindex $task 0]=="bringprod"} {
        set capacity [expr {[inv_getsize this]-[inv_cnt this]}]
        if {$capacity<=0} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason full_inventory capacity $capacity]};return 0}
        set items [lrange [lindex $task 1] 0 [expr {$capacity-1}]]
        foreach item $items {if {![obj_valid $item] || [get_lock $item]} {catch {mo15_supply ASSIGN_REJECT [get_ref this] $bar [list reason item_invalid_or_locked item [mo15_item $item $bar [get_ref this]]]};return 0}}
        # Only create the non-failing pickup variants for a worker with an actual beer job.
        regsub -all {\mtake_item\M} [info body pickup] {mo_bar_take_native} body
        proc mo_bar_pickup_native [info args pickup] $body
        regsub -all {set\s+current_worklist\s+\{\}} [info body take_item] {} body
        proc mo_bar_take_native [info args take_item] $body
    }
    catch {unset ::mo16_yield}
    tasklist_clear this
    stop_prod
    notify_autoevent
    set last_event "";set liebesdienst_gender "";set current_plan work;set current_workclass 0
    set current_workplace $bar
    set mo_bar_job [list $bar $items]
    obj_eval $bar [list set ::mo_bar_reservation [list [get_ref this] $items]]
    foreach item $items {set_lock $item 1}
    prod_assignworker this $bar
    prod_gnome_last_workplace this $bar
    if {[lindex $task 0]=="work"} {
        set current_workclass Barbetrieb;set current_worktask work
        prod_gnome_state this build $bar Barbetrieb
        prod_change_muetze [get_class_category Barbetrieb]
        set_objworkicons this Bar Hammer Barbetrieb
        tasklist_add this [list prod_autobuild Barbetrieb $bar]
        # Bar is switchmode, so the recurring operating order is not decremented.
        tasklist_add this [list lappend current_worklist [list mo_bar_round_complete]]
    } else {
        set current_worktask bringprod
        prod_change_muetze transport
        set_objworkicons this Bier arrow_right Bar
        prod_gnome_state this transport [lindex $items 0] $bar
        foreach item $items {lappend current_worklist [list mo_bar_pickup $item]}
        set drop {}
        foreach item $items {lappend drop "if \{\[inv_find_obj this $item\]>=0\} \{beamto_world $item\}"}
        lappend current_worklist "set ::walkfail_tasks [list $drop]; expr 1"
        foreach item $items {lappend current_worklist [list mo_bar_deliver $item $bar]}
        lappend current_worklist {set ::walkfail_tasks {}; expr 1}
        lappend current_worklist [list mo_bar_finish complete]
    }
    mo_bar_log ASSIGN [get_ref this] $bar [list task $task reserved $items]
    state_triggerfresh this work_dispatch
    return 1
}
proc mo_bar_schedule {owner} {
    if {$owner!=[get_local_player]} {return}
    set bars [obj_query 0 -class Bar -owner $owner]
    if {$bars=="0" || [llength $bars]==0} {return}
    set available {};set busy {};set total_speed 0.0;set workers 0;set active 0
    foreach g [obj_query 0 -type gnome -owner $owner] {
        if {![obj_valid $g]} {continue}
        if {![catch {ref_get $g ::current_workplace} p]} {lappend busy $p}
        if {[get_remaining_sparetime $g]!=0 || ![get_prodautoschedule $g]} {continue}
        incr workers;set total_speed [expr {$total_speed+[mo_bar_speed $g]}]
        lappend preferred([prod_gnome_get_preferred_workplace $g]) $g
        if {[mo17_candidate $g $owner]} {
            lappend available $g
            # In RevisedMorale the shift-start test is a scan-wide gate,
            # not a per-candidate filter.
            if {[gethours]-[get_worktime $g laststart]>=10.0/150} {set active 1}
            # Initialize missing idle clocks without filtering the rating pool.
            if {[lsearch -exact {work_idle prodfill_dispatch} [state_get $g]]>=0} {
                catch {mo_bar_worker_ready $g $owner}
            }
        }
    }
    if {[llength $available]==0 || $workers==0 || !$active} {
        catch {foreach bar $bars {if {[obj_valid $bar] && [get_prod_materialneed $bar]} {mo15_supply SCAN_NO_WORKER 0 $bar [list available $available workers $workers busy $busy states [mo15_worker_summary $owner]] 30}}}
        return
    }
    set average [expr {$total_speed/$workers}];set assignments {}
    foreach bar $bars {
        if {![mo_bar_eligible $bar $owner] || [lsearch -exact $busy $bar]>=0} {
            catch {if {[get_prod_materialneed $bar]} {mo15_supply SCAN_BLOCKED 0 $bar [list eligible [mo_bar_eligible $bar $owner] busy [mo15_busy_actors $owner $bar] available $available]}}
            continue
        }
        if {![catch {call_method $bar get_current_worker} worker] && $worker!=0 && [obj_valid $worker]} {catch {if {[get_prod_materialneed $bar]} {mo15_supply SCAN_ACTIVE_WORKER 0 $bar [list worker $worker available $available]}};continue}
        if {![catch {ref_get $bar ::mo_bar_reservation} rec] && [llength $rec]==2} {
            set worker [lindex $rec 0]
            if {[obj_valid $worker] && ![catch {ref_get $worker ::mo_bar_job} job] && [llength $job]==2 && [lindex $job 0]==$bar && ![catch {ref_get $worker ::current_workplace} wp] && $wp==$bar} {catch {if {[get_prod_materialneed $bar]} {mo15_supply SCAN_RESERVED 0 $bar [list worker $worker job $job reservation $rec]}};continue}
            catch {mo15_supply SCAN_STALE_RESERVATION 0 $bar [list reservation $rec] 0}
            mo_bar_release $bar $worker
        }
        # Do not compete with native scheduling before the Bar timer switches ownership.
        if {[get_prodautoschedule $bar]} {catch {if {[get_prod_materialneed $bar]} {mo15_supply SCAN_NATIVE_OWNER 0 $bar [list available $available]}};continue}
        if {[catch {mo_bar_task $bar} task]} {mo_bar_log TASK_ERROR 0 $bar $task;continue}
        if {[llength $task]==0} {continue}
        set pref {};if {[info exists preferred($bar)]} {set pref $preferred($bar)}
        foreach g $available {
            if {[catch {mo_bar_score $g $bar $task $pref $average} score]} {mo_bar_log SCORE_ERROR $g $bar $score;continue}
            catch {if {[lindex $task 0]=="bringprod"} {mo15_supply TRANSPORT_SCORE $g $bar [list score $score task $task space [expr {[inv_getsize $g]-[inv_cnt $g]}] preferred [prod_gnome_get_preferred_workplace $g]]}}
            if {$score>-1e36} {lappend assignments [list $score $g $bar $task]}
        }
    }
    # As in rm111_bar_autoprod_ex, even a DECLINED winning assignment
    # consumes the worker and workplace for this planning pass. Never
    # substitute a worse candidate merely because the winner is newly idle.
    set assignments [lsort -real -index 0 $assignments]
    for {set ix [expr {[llength $assignments]-1}]} {$ix>=0} {incr ix -1} {
        set entry [lindex $assignments $ix]
        set g [lindex $entry 1];set bar [lindex $entry 2]
        if {[info exists assigned_worker($g)] || [info exists assigned_bar($bar)]} {continue}
        set assigned_worker($g) 1;set assigned_bar($bar) 1
        if {![mo_bar_worker_ready $g $owner]} {
            catch {mo_bar_log RANK_DEFER $g $bar [list score [lindex $entry 0] state [state_get $g] idle_since [mo15_read [list ref_get $g ::mo_bar_idle_since]] preferred [prod_gnome_get_preferred_workplace $g] task [lindex $entry 3]]}
            continue
        }
        catch {mo_bar_log RANK_WINNER $g $bar [list score [lindex $entry 0] task [lindex $entry 3] preferred [prod_gnome_get_preferred_workplace $g]]}
        # Recompute the stock request after earlier assignments reserved beer.
        if {[catch {mo_bar_task $bar} task]} {mo_bar_log TASK_ERROR 0 $bar $task;continue}
        if {[llength $task]==0} {continue}
        if {[catch {obj_eval $g {if {[llength [info commands mo_bar_assign]]==0} {call scripts/misc/mo_bar_planner.tcl}};obj_eval $g [list mo_bar_assign $bar $task]} ok]} {
            mo_bar_log ASSIGN_ERROR $g $bar $ok
            catch {obj_eval $g {mo_bar_finish assignment_error;stop_prod;state_triggerfresh this work_idle}}
            mo_bar_release $bar $g
            continue
        }
        if {!$ok} {catch {mo15_supply SCAN_ASSIGN_DECLINED $g $bar [list task $task]}}
    }
}
