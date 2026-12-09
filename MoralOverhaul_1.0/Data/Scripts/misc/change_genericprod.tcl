$start
$replace
		} else {
			free_unneeded_items
		}
	}


$with
		} else {
			free_unneeded_items
		}
        if {[get_objclass this]=="Bar" && [get_owner this]==[get_local_player]} {
            action this wait 0.5 {if {[llength [info commands mo_bar_schedule]]==0} {call scripts/misc/mo_bar_planner.tcl}; mo_bar_schedule [get_owner this]}
        }
	}


$end

$start
$replace
		}
		append meth_def "\}"
		method prod_item_materials {item} $meth_def
		//method prod_item_materials {item} "
		//	global tttmaterial_$item
		//	return [subst \$tttmaterial_$item]
		//}
$with
		}
		append meth_def "\}"
		method prod_item_materials {item} $meth_def
		//method prod_item_materials {item} {
		//	global tttmaterial_$item
		//	return [subst \$tttmaterial_$item]
		//}
$end

$start
$replace

	method get_itemtasklist {itemtype gnomeref} {
		set current_worker $gnomeref
		if {[string range $itemtype 0 1]=="Bp"} {
			set current_itemtype [string range $itemtype 2 end]
		} else {
$with

	method get_itemtasklist {itemtype gnomeref} {
		set current_worker $gnomeref
		if {[get_objclass this]=="Bordell"} {set ::mo_brothel_worker $gnomeref}
		if {[string range $itemtype 0 1]=="Bp"} {
			set current_itemtype [string range $itemtype 2 end]
		} else {
$end

$start
$replace
		global current_worker
		return $current_worker
	}

	method get_build_dummy {index} {
		global build_dummys
$with
		global current_worker
		return $current_worker
	}

    method mo_brothel_last_worker {} {
        global current_worker mo_brothel_worker last_worker
        if {[info exists current_worker] && $current_worker!=0 && [obj_valid $current_worker]} {return $current_worker}
        if {![info exists mo_brothel_worker]} {
            set mo_brothel_worker 0
            if {[info exists last_worker]} {set mo_brothel_worker $last_worker}
        }
        if {$mo_brothel_worker==0 || ![obj_valid $mo_brothel_worker]} {return 0}
        if {[catch {ref_get $mo_brothel_worker ::current_workplace} place]} {return 0}
        if {$place!=0 && $place!=[get_ref this]} {set mo_brothel_worker 0;return 0}
        return $mo_brothel_worker
    }
	method get_build_dummy {index} {
		global build_dummys
$end

$start
$replace
		set opos [get_pos $item]
		inv_rem this $item
$with
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log RELEASE_BEFORE [get_ref this] [get_ref this] $item {}}}
		set opos [get_pos $item]
		inv_rem this $item
$end

$start
$replace
		set_pos $item $opos

		return true
$with
		set_pos $item $opos
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log RELEASE_AFTER [get_ref this] [get_ref this] $item {}}}

		return true
$end

$start
$replace
		foreach item $itemhavelist {
			release_itemtype $item
$with
		catch {if {[get_objclass this]=="Bar" && [lsearch -exact $itemhavelist Bier]>=0} {rm112_beer_log FREE_UNNEEDED [get_ref this] [get_ref this] 0 [list need $itemneedlist release $itemhavelist]}}
		foreach item $itemhavelist {
			release_itemtype $item
$end

$start
$replace
		set pos [get_pos $item]
		inv_add this $item
$with
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log BUILDING_TAKE_BEFORE [get_ref this] [get_ref this] $item {}}}
		set pos [get_pos $item]
		inv_add this $item
$end

$start
$replace
		set_pos $item $pos
		set_hoverable $item 0
		set_selectable $item 0
		set_visibility $item 1
$with
		set_pos $item $pos
		set_hoverable $item 0
		set_selectable $item 0
		set_visibility $item 1
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log BUILDING_TAKE_AFTER [get_ref this] [get_ref this] $item {}}}
$end

$start
$replace
	proc free_unneeded_items {} {
		global current_worker
$with
	proc free_unneeded_items {} {
		global current_worker
		catch {if {[get_objclass this] == "Bar"} {rm179_beer_state FREE_ENTER [get_ref this] {}}}
$end

$start
$replace
		set myowner [get_owner this]
		foreach slot [call_method this prod_items] {
$with
		set myowner [get_owner this]
		catch {if {[get_objclass this] == "Bar"} {rm179_beer_state FREE_GATES [get_ref this] [list myowner $myowner]}}
		foreach slot [call_method this prod_items] {
$end

$start
$replace
		set itemhavelist [get_inv_class_list]
$with
		set itemhavelist [get_inv_class_list]
		catch {if {[get_objclass this] == "Bar"} {rm179_beer_state FREE_CALCULATED [get_ref this] [list need $itemneedlist have $itemhavelist]}}
$end

$start
$replace
	proc stop_production {{complete 0}} {
		global int_task_list workers_list current_worker current_itemtype ANIM_LOOP job_finished
$with
	proc stop_production {{complete 0}} {
		global int_task_list workers_list current_worker current_itemtype ANIM_LOOP job_finished
		catch {if {[get_objclass this] == "Bar"} {rm179_beer_state STOP_ENTER [get_ref this] [list complete $complete worker $current_worker itemtype $current_itemtype job_finished $job_finished]}}
$end

$start
$replace
		free_unneeded_items

        if {$complete} {
$with
		catch {if {[get_objclass this] == "Bar"} {rm179_beer_state STOP_BEFORE_FREE [get_ref this] [list complete $complete]}}
		free_unneeded_items

        if {$complete} {
$end

$start
$replace
			if {[get_owner_attrib $myowner Bp$slot] > 0} {
$with
			# Use the same invention state as the isolated Bar planner.
			# All other slots retain the original owner-blueprint check.
			if {[get_objclass this] == "Bar" && $slot == "Barbetrieb" && $myowner == [get_local_player] && ![get_prodautoschedule this]} {
				set rm180_invented [get_prod_slot_invented this $slot]
			} else {
				set rm180_invented [expr {[get_owner_attrib $myowner Bp$slot] > 0}]
			}
			if {$rm180_invented} {
$end

$start
$replace
	method get_itemtasklist {itemtype gnomeref} {
		set current_worker $gnomeref
$with
	method get_itemtasklist {itemtype gnomeref} {
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_START_BEFORE $gnomeref [list previous_worker $current_worker item $itemtype]}}
		set current_worker $gnomeref
$end

$start
$replace
		return [prod_getitemtask $itemtype]
$with
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_START_AFTER $gnomeref [list worker $current_worker item $current_itemtype]}}
		return [prod_getitemtask $itemtype]
$end

$start
$replace
		set current_worker 0
		set current_itemtype 0
$with
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_STOP_BEFORE $current_worker [list complete $complete item $current_itemtype job_finished $job_finished]}}
		set current_worker 0
		set current_itemtype 0
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_STOP_RESET 0 [list complete $complete]}}
$end

$start
$replace
		free_unneeded_items

        if {$complete} {
$with
		free_unneeded_items
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_STOP_CLEANUP 0 [list complete $complete]}}

        if {$complete} {
$end

$start
$replace
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_STOP_BEFORE $current_worker [list complete $complete item $current_itemtype job_finished $job_finished]}}
$with
        catch {if {[get_objclass this]=="Bar"} {call_method this mo12_bar_trace WORK_STOP_BEFORE $current_worker [list complete $complete item $current_itemtype job_finished $job_finished]}}
        catch {if {[get_objclass this]=="Bar"} {call_method this mo13_clear_service production_stopped}}
$end

$start
$replace
		foreach item $itemhavelist {
			release_itemtype $item
$with
		catch {if {[get_objclass this]=="Bar" && [lsearch -exact $itemhavelist Bier]>=0} {call_method this mo15_supply_trace FREE_BEER 0 [list need $itemneedlist release $itemhavelist]}}
		foreach item $itemhavelist {
			release_itemtype $item
$end

$start
$replace
		set itemhavelist [get_inv_class_list]
$with
		set itemhavelist [get_inv_class_list]
		catch {if {[get_objclass this]=="Bar" && [get_prod_materialneed this]} {call_method this mo15_supply_trace FREE_CALCULATED 0 [list need $itemneedlist have $itemhavelist]}}
$end

$start
$replace
		set opos [get_pos $item]
		inv_rem this $item
$with
		catch {if {[get_objclass this]=="Bar" && [get_objclass $item]=="Bier"} {call_method this mo15_supply_trace BEER_RELEASE_BEFORE 0 [list item $item]}}
		set opos [get_pos $item]
		inv_rem this $item
$end

$start
$replace
		set_pos $item $opos
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log RELEASE_AFTER [get_ref this] [get_ref this] $item {}}}
$with
		set_pos $item $opos
		catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log RELEASE_AFTER [get_ref this] [get_ref this] $item {}}}
		catch {if {[get_objclass this]=="Bar" && [get_objclass $item]=="Bier"} {call_method this mo15_supply_trace BEER_RELEASE_AFTER 0 [list item $item]}}
$end
