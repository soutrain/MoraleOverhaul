

$start
$replace
	proc evt_autoprod_pickup_proc {} {
$with
	proc evt_autoprod_pickup_proc {} {
		catch {rm104_worker_trace NATIVE_PICKUP_EVENT [event_get this -subject1]}
$end

$start
$replace
	proc evt_autoprod_pickup_store_proc {} {
$with
	proc evt_autoprod_pickup_store_proc {} {
		catch {rm104_worker_trace NATIVE_STORE_PICKUP_EVENT [event_get this -subject1]}
$end

$start
$replace
		set is_dying 1
		set pos [get_pos this]
$with
		set is_dying 1
		catch {rm104_death_trace DEATH_EVENT [inv_list this]}
		set pos [get_pos this]
$end

$start
$replace
	proc evt_zwerg_attribupdate_proc {} {
$with
	proc evt_zwerg_attribupdate_proc {} {
        catch {rm111_f9_watch_tick}
$end

$start
$replace
	proc evt_task_dropall_proc {} {
$with
	proc evt_task_dropall_proc {} {
        catch {rm104_death_trace F9_EVENT [inv_list this]}
$end

$start
$replace
	handle_event evt_zwerg_attribupdate {
		evt_zwerg_attribupdate_proc
$with
	handle_event evt_zwerg_attribupdate {
        catch {if {[info exists rm197_bed_hidden] && [llength $rm197_bed_hidden]==5} {call_method this rm197_bed_check}}
		evt_zwerg_attribupdate_proc
$end
$start
$replace
	proc evt_autoprod_workat_proc {} {
$with
	proc evt_autoprod_workat_proc {} {
        catch {
            set mo_target [event_get this -subject1]
            if {[get_owner this]==[get_local_player] && (([obj_valid $mo_target] && [get_objclass $mo_target]=="Bar") || ([info exists ::mo_bar_job] && [llength $::mo_bar_job]==2) || [info exists ::mo16_yield])} {
                if {[llength [info commands mo_bar_native_trace]]==0} {call scripts/misc/mo_bar_planner.tcl}
                mo_bar_native_trace workat $mo_target
            }
        }
$end

$start
$replace
	proc evt_autoprod_bringprod_proc {} {
$with
	proc evt_autoprod_bringprod_proc {} {
        catch {
            set mo_target [event_get this -subject1]
            if {[get_owner this]==[get_local_player] && (([obj_valid $mo_target] && [get_objclass $mo_target]=="Bar") || ([info exists ::mo_bar_job] && [llength $::mo_bar_job]==2) || [info exists ::mo16_yield])} {
                if {[llength [info commands mo_bar_native_trace]]==0} {call scripts/misc/mo_bar_planner.tcl}
                mo_bar_native_trace bringprod $mo_target
            }
        }
$end

$start
$replace
	proc evt_autoprod_transferprod_proc {} {
$with
	proc evt_autoprod_transferprod_proc {} {
        catch {
            set mo_target [event_get this -subject1]
            if {[get_owner this]==[get_local_player] && (([obj_valid $mo_target] && [get_objclass $mo_target]=="Bar") || ([info exists ::mo_bar_job] && [llength $::mo_bar_job]==2) || [info exists ::mo16_yield])} {
                if {[llength [info commands mo_bar_native_trace]]==0} {call scripts/misc/mo_bar_planner.tcl}
                mo_bar_native_trace transferprod $mo_target
            }
        }
$end

