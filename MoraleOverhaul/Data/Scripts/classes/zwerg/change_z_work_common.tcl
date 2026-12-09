$start
$replace
proc prod_autopack {prodplace} {
	global current_workplace current_worklist
$with
proc prod_autopack {prodplace} {
	global current_workplace current_worklist
	catch {rm155_pack_trace assigned $prodplace}
$end

$start
$replace
proc prod_builddown {item} {
	if {![obj_valid $item]} {
$with
proc prod_builddown {item} {
	catch {rm155_pack_trace builddown_enter $item}
	if {![obj_valid $item]} {
$end

$start
$replace
proc prod_builddown_rep {item} {
	global tttgain_buildup
$with
proc prod_builddown_rep {item} {
	global tttgain_buildup
	catch {rm155_pack_trace builddown_step $item}
$end


$start
$replace
proc prod_transfertoprod {item prodplace pos} {
	global current_lock_obj
$with
proc prod_transfertoprod {item prodplace pos} {
	global current_lock_obj
	catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log TRANSFER_BEFORE [get_ref this] $prodplace $item [list target $pos]}}
$end

$start
$replace
	set_pos $item $pos
	if {$item==$current_lock_obj} {
$with
	set_pos $item $pos
	catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log TRANSFER_AFTER [get_ref this] $prodplace $item [list target $pos]}}
	if {$item==$current_lock_obj} {
$end

$start
$replace
proc prod_bringtoprod {item prodplace} {
	if {[check_method
$with
proc prod_bringtoprod {item prodplace} {
	catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log BRING_ENTER [get_ref this] $prodplace $item {}}}
	if {[check_method
$end

$start
$replace
				log "itempos not found! - prod_bringtoprod"
$with
				catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log NO_DELIVERY_POSITION [get_ref this] $prodplace $item $itempos}}
				log "itempos not found! - prod_bringtoprod"
$end

$start
$replace
	if {[vector_dist3d [get_pos this] $pos] > 3.0} {
$with
	catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace TRANSFER_ENTER [get_ref this] [list item $item target $pos worker_pos [get_pos this] in_worker [inv_find_obj this $item] lock [get_lock $item]]}}
	if {[vector_dist3d [get_pos this] $pos] > 3.0} {
$end

$start
$replace
	if {[vector_dist3d [get_pos this] $pos] > 3.0} {
		gnome_failed_work this
$with
	if {[vector_dist3d [get_pos this] $pos] > 3.0} {
		catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace TRANSFER_TOO_FAR [get_ref this] [list item $item target $pos worker_pos [get_pos this]]}}
		gnome_failed_work this
$end

$start
$replace
	if {[inv_find_obj this $item] < 0} {
		gnome_failed_work this
$with
	if {[inv_find_obj this $item] < 0} {
		catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace TRANSFER_NOT_CARRIED [get_ref this] [list item $item inventory [inv_list this]]}}
		gnome_failed_work this
$end

$start
$replace
	catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log TRANSFER_AFTER [get_ref this] $prodplace $item [list target $pos]}}
$with
	catch {if {[get_objclass $item]=="Bier"} {rm112_beer_log TRANSFER_AFTER [get_ref this] $prodplace $item [list target $pos]}}
	catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace TRANSFER_DONE [get_ref this] [list item $item in_bar [inv_find_obj $prodplace $item] in_worker [inv_find_obj this $item] lock [get_lock $item]]}}
$end

$start
$replace
				log "itempos not found! - prod_bringtoprod"
$with
	catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace DELIVERY_POSITION_MISSING [get_ref this] [list item $item target $itempos]}}
				log "itempos not found! - prod_bringtoprod"
$end

$start
$replace
	tasklist_addfront this "prod_transfertoprod $item $prodplace \{$itempos\};play_anim bendb"
$with
	catch {if {[obj_valid $prodplace] && [get_objclass $prodplace]=="Bar"} {call_method $prodplace mo15_supply_trace DELIVERY_POSITION [get_ref this] [list item $item target $itempos worker_pos [get_pos this]]}}
	tasklist_addfront this "prod_transfertoprod $item $prodplace \{$itempos\};play_anim bendb"
$end
