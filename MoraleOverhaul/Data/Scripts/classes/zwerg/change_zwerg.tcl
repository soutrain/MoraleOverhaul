$start
$replace
		if { $sparetime_current_place_ref > 0 } {
			prod_guest guestremove $sparetime_current_place_ref [get_ref this]
$with
		if { $sparetime_current_place_ref > 0 } {
			catch {if {$sparetime_fun_mode=="home"} {rm155_home_trace idle_release $sparetime_current_place_ref $sparetime_seat}}
			catch {if {$current_occupation=="bth" || $sparetime_fun_mode=="home"} {rm122d_log RM154_IDLE_RELEASE "ref=$sparetime_current_place_ref seat=$sparetime_seat occupation=$current_occupation mode=$sparetime_fun_mode bathstep=$has_bathed walk=[get_walkresult this] tasks=[tasklist_cnt this]"}}
			prod_guest guestremove $sparetime_current_place_ref [get_ref this]
$end

$start
$replace
catch {if {$sparetime_fun_mode=="home"} {rm155_home_trace idle_release $sparetime_current_place_ref $sparetime_seat}}
$with
catch {if {$sparetime_fun_mode=="home"} {rm155_home_trace idle_release $sparetime_current_place_ref $sparetime_seat;rm156_home_cleanup $sparetime_current_place_ref $sparetime_seat idle_release}}
$end

$start
$replace
		incr idletimeout
		if { $sparetime_current_place_ref > 0 } {
$with
		incr idletimeout
		catch {if {$current_occupation=="bth"} {rm150_bath_queue_leave}}
		if { $sparetime_current_place_ref > 0 } {
			catch {rm157_sport_cleanup $sparetime_current_place_ref idle}
$end
