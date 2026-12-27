extends Node2D

const CROP = ["Corn", "Beans", "Squash"]
const AMOUNTS = [2,1,1]
const PEOPLE = ["NORTH / Ida Bell","SOUTH / Amos Reed"]
const INK = Color("#eedcbe")
const MUTED = Color("#b6b6a1")
const GREEN = Color("#b0d19a")
const RED = Color("#d39a7e")
const AMBER = Color("#e4b773")
const BORDER = Color("#657e6b")
const PANEL = Color("#293b34")
var day := 0
var phase := 0
var inventory: Array[int] = [0,0,0]
var picked: Array[bool] = [false,false,false]
var morning_weight: Array[int] = [-1,-1]
var evening_weight: Array[int] = [-1,-1]
var sent: Array[bool] = [false,false]
var totals: Array[int] = [0,0]
var slots := 0
var evidence := false
var ended := false
var ending := ""
var note := "The county crate arrived before sunrise. Its seal is intact."
var font: Font

func _ready():
	font = ThemeDB.fallback_font
	queue_redraw()

func restart():
	day=0
	phase=0
	inventory=[0,0,0]
	picked=[false,false,false]
	morning_weight=[-1,-1]
	evening_weight=[-1,-1]
	sent=[false,false]
	totals=[0,0]
	slots=0
	evidence=false
	ended=false
	ending=""
	note="The county crate arrived before sunrise. Its seal is intact."
	queue_redraw()

func discrepancies()->int:
	var count:=0
	for i in range(2):
		if morning_weight[i]>=0 and evening_weight[i]>=0 and morning_weight[i]!=evening_weight[i]: count+=1
	return count

func harvest(i:int):
	if ended or phase!=0:
		note="The harvest shed is closed after the bell."
	elif picked[i]:
		note=CROP[i]+" is already harvested today."
	else:
		picked[i]=true
		inventory[i]+=AMOUNTS[i]
		note="%s harvested: +%d basket%s." % [CROP[i],AMOUNTS[i],"s" if AMOUNTS[i]>1 else ""]
	queue_redraw()

func weigh():
	if ended: return
	if phase==0:
		morning_weight[day]=11+2*day
		note="Sealed crate: %d lb. You enter it in the paper ledger." % morning_weight[day]
	else:
		evening_weight[day]=17+2*day
		if morning_weight[day]<0:
			note="Sealed crate: %d lb. No morning entry to compare." % evening_weight[day]
		else:
			note="Sealed crate: %d lb. Six pounds more. The seal is still intact." % evening_weight[day]
	queue_redraw()

func bell():
	if ended: return
	if phase==0:
		phase=1
		note="The dispatch bell rings. The scale needle moves. Check the sealed crate again."
	else:
		note="The bell has already rung. Fill the remaining dispatch slots."
	queue_redraw()

func deliver(i:int):
	if ended: return
	if phase!=1:
		note="Ring the dispatch bell before sending orders."
	elif sent[i]:
		note="That household already received an order today."
	elif slots>=2:
		note="Both truck slots are filled. Close the dispatch."
	elif inventory[0]<1 or inventory[i+1]<1:
		note="Not enough baskets for that order. Truck slots unchanged."
	else:
		inventory[0]-=1
		inventory[i+1]-=1
		sent[i]=true
		totals[i]+=1
		slots+=1
		note=("Ida" if i==0 else "Amos")+" receives a full basket order. Slot %d/2 used." % slots
	queue_redraw()

func send_evidence():
	if ended: return
	if day!=1 or phase!=1 or discrepancies()!=2:
		note="Evidence needs both weight comparisons, across both days."
	elif evidence:
		note="The evidence packet has already been dispatched."
	elif slots>=2:
		note="No truck slot remains. The ledger stays in the shed."
	else:
		evidence=true
		slots+=1
		note="Your weight entries and sealed-crate serial leave in one truck slot."
	queue_redraw()

func close_day():
	if ended: return
	if phase!=1:
		note="Ring the bell before closing the day."
		queue_redraw()
		return
	if day==0:
		day=1
		phase=0
		inventory=[0,0,0]
		picked=[false,false,false]
		sent=[false,false]
		slots=0
		note="Tuesday. New produce is ready. Another sealed crate waits on the scale."
	else:
		ended=true
		if evidence:
			ending="THE COUNTY FILE"
			note="A reply: Rural Mass Variance Program. Delivery staff were not to be informed."
		elif totals[0]==2 and totals[1]==2:
			ending="ROUTE COMPLETE"
			note="Both households received two orders. The county sends another blank ledger."
		else:
			ending="MISSED ROUTE"
			note="Some households went without their order. The county's crate remains unexamined."
	queue_redraw()

func crop_rect(i:int)->Rect2:
	return Rect2(41,258+i*74,318,62)

func scale_rect(i:int)->Rect2:
	return Rect2(405,315+i*73,280,57)

func dispatch_rect(i:int)->Rect2:
	return Rect2(729,258+i*74,330,62)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1,KEY_2,KEY_3: harvest(e.keycode-KEY_1)
			KEY_W: weigh()
			KEY_B: bell()
			KEY_A: deliver(0)
			KEY_D: deliver(1)
			KEY_E: send_evidence()
			KEY_N: close_day()
			KEY_R: restart()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		for i in range(3):
			if crop_rect(i).has_point(e.position): harvest(i); return
		if scale_rect(0).has_point(e.position): weigh(); return
		if scale_rect(1).has_point(e.position): bell(); return
		if dispatch_rect(0).has_point(e.position): deliver(0); return
		if dispatch_rect(1).has_point(e.position): deliver(1); return
		if dispatch_rect(2).has_point(e.position): send_evidence(); return
		if Rect2(726,651,180,47).has_point(e.position): close_day(); return
		if Rect2(916,651,158,47).has_point(e.position): restart()

func label(at:Vector2,s:String,size:int=19,col:Color=INK):
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func box(r:Rect2,col:Color,edge:Color=BORDER):
	draw_rect(r,col)
	draw_rect(r,edge,false,2)

func block(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)

func panorama():
	box(Rect2(26,86,1048,111),Color("#b99a76") if phase==0 else Color("#957762"))
	block(28,149,1044,46,Color("#80764f"))
	block(28,164,1044,31,Color("#6e6746"))
	for i in range(15):
		block(44+68*i,160+(i%3)*8,46,4,Color("#b0a16f"))
	for x in [134,885]:
		block(x+15,113,8,53,Color("#5a5943"))
		block(x,106,38,28,Color("#656c4b"))
		block(x+6,96,26,17,Color("#777e54"))
	# Silhouette of a shed with a water tower and quiet telephone poles.
	block(440,123,162,60,Color("#6e4c3c"))
	draw_colored_polygon(PackedVector2Array([Vector2(420,128),Vector2(521,91),Vector2(622,128)]),Color("#483f37"))
	block(487,148,67,35,Color("#403a33"))
	block(499,151,4,32,Color("#ab8d62"))
	block(753,108,8,60,Color("#535343"))
	block(728,103,59,23,Color("#68684e"))
	block(728,126,59,6,Color("#494b3c"))
	for i in range(2):
		block(300+360*i,98,4,68,Color("#514a3d"))
		block(286+360*i,113,32,4,Color("#514a3d"))
	draw_line(Vector2(302,114),Vector2(662,114),Color("#665849"),2)
	label(Vector2(47,113),"COUNTY ROAD 8",17,Color("#392f28"))
	label(Vector2(898,184),"SILO 04",17,INK)

func _draw():
	if font==null: return
	draw_rect(Rect2(0,0,1100,720),Color("#192820"))
	label(Vector2(26,40),"THE SECOND WEIGHING",34)
	label(Vector2(26,70),"Harvest, fill two truck slots per day, and keep the co-op running.",20,MUTED)
	label(Vector2(826,39),("MONDAY" if day==0 else "TUESDAY")+" / "+("MORNING" if phase==0 else "DISPATCH"),20,AMBER)
	panorama()
	for r in [Rect2(26,209,348,302),Rect2(390,209,310,302),Rect2(714,209,360,302)]:
		box(r,PANEL)
	label(Vector2(41,241),"HARVEST BEDS",20,GREEN)
	label(Vector2(405,241),"COUNTY CRATE / SCALE",19,AMBER)
	label(Vector2(729,241),"TRUCK SLOTS  %d / 2" % slots,20,GREEN)
	for i in range(3):
		var re:=crop_rect(i)
		box(re,Color("#41583e") if not picked[i] and phase==0 and not ended else Color("#354439"))
		var col:Color=[AMBER,GREEN,RED][i]
		for j in range(3):
			block(re.position.x+12+j*9,re.position.y+17-j*3,6,24,col if not picked[i] else MUTED)
		label(re.position+Vector2(51,24),"%d  %s  +%d" % [i+1,CROP[i],AMOUNTS[i]],19)
		label(re.position+Vector2(51,48),"Basket stock: %d   %s" % [inventory[i],"PICKED" if picked[i] else "READY"],16,MUTED)
	var wt:int=morning_weight[day] if phase==0 else evening_weight[day]
	box(Rect2(405,255,280,49),Color("#243128"))
	label(Vector2(421,286),"SEALED  /  "+("%d lb" % wt if wt>=0 else "-- lb"),23,AMBER)
	for i in range(2):
		var re:=scale_rect(i)
		box(re,Color("#465542") if i==0 or phase==0 else Color("#354439"))
		label(re.position+Vector2(14,23),["W  Weigh the crate","B  Ring dispatch bell"][i],20)
		label(re.position+Vector2(14,46),["Entry is saved in ledger","Ends today's harvest"][i],16,MUTED)
	for i in range(3):
		var re:=dispatch_rect(i)
		var ready:=phase==1 and not ended and slots<2 and ((i==2 and day==1 and discrepancies()==2 and not evidence) or (i<2 and not sent[i] and inventory[0]>=1 and inventory[i+1]>=1))
		box(re,Color("#465b42") if ready else Color("#354439"))
		var title: String = ["A  North / Ida Bell","D  South / Amos Reed","E  Dispatch evidence"][i]
		var detail: String = ["1 corn + 1 beans","1 corn + 1 squash","Cost: one truck slot"][i]
		if i<2 and sent[i]: detail="SENT TODAY"
		if i==2 and evidence: detail="PACKET SENT"
		label(re.position+Vector2(13,24),title,20)
		label(re.position+Vector2(13,48),detail,16,MUTED)
	box(Rect2(26,524,1048,112),Color("#293a30"))
	label(Vector2(42,551),ending if ended else "DISPATCH LEDGER",20,GREEN if not ended or evidence else AMBER)
	label(Vector2(42,579),note,19,INK)
	label(Vector2(42,609),"North %d/2    South %d/2    Weight comparisons %d/2    Evidence %s" % [totals[0],totals[1],discrepancies(),"sent" if evidence else "not sent"],18,AMBER if discrepancies()>0 else MUTED)
	box(Rect2(726,651,180,47),Color("#506049") if phase==1 and not ended else Color("#354439"))
	label(Vector2(743,681),"N  "+("Close day" if day==0 else "Finish route"),20)
	box(Rect2(916,651,158,47),Color("#3a4b3b"))
	label(Vector2(934,681),"R  Restart",20)
	label(Vector2(26,670),"Normal: fill North and South. Optional: weigh before AND after the bell.",17,MUTED)
	label(Vector2(26,696),"Two days. Crop stock resets overnight. Choose what leaves on the truck.",17,MUTED)
