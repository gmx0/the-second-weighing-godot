extends SceneTree
var scene
var failures:=0
func _initialize():
	call_deferred("run")
func check(ok:bool,msg:String):
	if not ok:
		failures+=1
		push_error(msg)
func click(x:float,y:float):
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=Vector2(x,y)
		e.global_position=e.position
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
func crops():
	for i in range(3): click(200,289+74*i)
func weigh(): click(540,342)
func bell(): click(540,415)
func north(): click(870,289)
func south(): click(870,363)
func packet(): click(870,437)
func close_day(): click(807,675)
func restart(): click(990,675)
func run():
	root.size=Vector2i(1100,720)
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.day==0 and scene.phase==0 and scene.slots==0,"Initial state")
	north(); check(scene.slots==0,"No shipping before bell")
	close_day(); check(scene.day==0,"No close before bell")
	crops(); click(200,289)
	check(scene.inventory==[2,1,1],"Harvest once per bed")
	weigh(); check(scene.morning_weight==[11,-1],"Morning entry")
	bell(); click(200,289); check(scene.inventory==[2,1,1],"Bell closes harvest")
	weigh()
	check(scene.evening_weight==[17,-1] and scene.discrepancies()==1,"Unbroken crate changes weight after bell")
	packet(); check(scene.slots==0 and not scene.evidence,"Evidence gated until both days")
	north(); north(); check(scene.slots==1 and scene.totals==[1,0],"Duplicate household refused")
	south(); check(scene.slots==2 and scene.totals==[1,1] and scene.inventory==[0,0,0],"Two deliveries")
	close_day(); check(scene.day==1 and scene.phase==0 and scene.inventory==[0,0,0] and scene.discrepancies()==1,"Day reset stock but preserves ledger")
	crops(); weigh(); bell(); weigh()
	check(scene.discrepancies()==2 and scene.morning_weight[1]==13 and scene.evening_weight[1]==19,"Second discrepancy")
	north(); packet(); south()
	check(scene.evidence and scene.slots==2 and scene.totals==[2,1],"Evidence displaces second delivery")
	close_day()
	check(scene.ended and scene.ending=="THE COUNTY FILE","Evidence ending")
	restart()
	check(scene.day==0 and not scene.ended and not scene.evidence and scene.totals==[0,0] and scene.discrepancies()==0,"Restart clears ledger")
	for day in range(2):
		crops(); bell(); north(); south(); close_day()
	check(scene.ended and scene.ending=="ROUTE COMPLETE" and scene.totals==[2,2],"Ordinary full-delivery route")
	restart()
	bell(); north(); check(scene.slots==0,"Insufficient crop cannot occupy slot")
	close_day()
	crops(); bell(); weigh()
	check(scene.discrepancies()==0,"Missing weigh before bell gives no discrepancy")
	packet(); check(not scene.evidence,"Missing proof cannot send")
	north(); close_day()
	check(scene.ended and scene.ending=="MISSED ROUTE","Missed delivery ending")
	restart()
	check(scene.day==0 and scene.phase==0 and not scene.ended and scene.sent==[false,false],"Final restart")
	if failures==0: print("SECOND WEIGHING VIEWPORT TEST PASSED")
	quit(1 if failures else 0)
