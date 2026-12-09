$start
$replace
		set current_occupation "idle"
$with
		catch {rm102_food_trace WORK_IDLE}
		catch {if {$current_workplace==0 && ![tasklist_cnt this]} {rm102_food_clear work_idle}}
		set current_occupation "idle"
$end

$start
$replace
		set current_workclass 0
		set last_event ""
		set event_repeat 0
		gnome_idle this 1
	}
$with
		set current_workclass 0
		set last_event ""
		set event_repeat 0
        if {[get_owner this]==[get_local_player]} {
            # RevisedMorale preserves the idle clock across idle animations.
            if {[state_get this]!="prodfill_dispatch" || ![info exists ::mo_bar_idle_since]} {set ::mo_bar_idle_since [gettime]}
            set ::mo_bar_next_idle_scan 0
        }
		gnome_idle this 1
	}
$end

$start
$replace
		prod_gnome_state this idle

		incr idletimeout
$with
		prod_gnome_state this idle
        if {[get_owner this]==[get_local_player]} {prod_gnome_last_workplace this 0}

		incr idletimeout
$end

$start
$replace
			} else {
				if {[get_gnomeposition this]&&[get_prodautoschedule this]&&![walk_down_from_wall]} {return}
			}
		}

		if {$muetzen_counter < 0} {
$with
			} else {
				if {[get_gnomeposition this]&&[get_prodautoschedule this]&&![walk_down_from_wall]} {return}
			}
            # Restore beta1.11's idle-driven trigger after native idle checks.
            if {[get_owner this]==[get_local_player] && !$work_strike && [state_get this]=="work_idle" && [get_prodautoschedule this] && [get_remaining_sparetime this]==0 && $current_workplace==0 && ![tasklist_cnt this]} {
                if {![info exists ::mo_bar_idle_since]} {set ::mo_bar_idle_since [gettime]}
                if {![info exists ::mo_bar_next_idle_scan]} {set ::mo_bar_next_idle_scan 0}
                if {$idletimeout >= $::mo_bar_next_idle_scan} {
                    set ::mo_bar_next_idle_scan [expr {$idletimeout+10}]
                    if {[catch {
                        if {[llength [info commands mo_bar_schedule]]==0} {call scripts/misc/mo_bar_planner.tcl}
                        mo_bar_schedule [get_owner this]
                    } mo_bar_error]} {log "MoralOverhaul Bar planner: $mo_bar_error"}
                    if {$current_workplace!=0 || [state_get this]!="work_idle"} {return}
                }
            }
		}

		if {$muetzen_counter < 0} {
$end


$start
$replace
                        mo_bar_schedule [get_owner this]
$with
                        catch {foreach mo15_bar [obj_query 0 -class Bar -owner [get_owner this]] {if {[obj_valid $mo15_bar] && [get_prod_materialneed $mo15_bar]} {mo15_supply SCAN_TRIGGER [get_ref this] $mo15_bar [list source idle idletimeout $idletimeout]}}}
                        mo_bar_schedule [get_owner this]
$end
