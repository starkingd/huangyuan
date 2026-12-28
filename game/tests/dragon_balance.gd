extends SceneTree

const Dragon=preload("res://sword_dragon.gd")

func _initialize() -> void:
	for extra_count in [0,24,72]:
		var origin:=Vector2(480,480)
		var target:=origin+Vector2(100,0)
		var extra:=[]
		for i in extra_count:
			extra.append(target+Vector2.from_angle(i*2.39996)*96*sqrt(float(i%24)/24))
		var dragon=Dragon.new(origin,target,1.0,extra)
		var boss:={"id":1,"hp":100000,"p":target,"boss":true}
		var meter:=[0,0.0,0.0]
		var start_count:int=dragon.count
		for tick in 600:
			dragon.advance(1.0/60,origin,[boss],func(_unit,amount,_id):
				meter[0]+=1
				meter[1]+=amount
				if dragon.age<=1:meter[2]+=amount
				return amount,112.0)
		print("Dragon blades=%d contacts=%d ten_seconds=%.1f first_second=%.1f"%[start_count,meter[0],meter[1],meter[2]])
		if dragon.count+meter[0]!=start_count or meter[1]>start_count*Dragon.DAMAGE:
			quit(1)
			return
	for n in range(1,160):
		var flight:=Dragon.new(Vector2.ZERO,Vector2.RIGHT*100,1.,[],n)
		for speed in [112.,150.]:
			var before:=flight.spine[0]
			flight.advance(.05,Vector2.ZERO,[],Callable(),speed)
			if not is_equal_approx(before.distance_to(flight.spine[0]),speed*1.2*.05):
				printerr("Unexpected sword dragon speed with %d blades at current speed %.1f"%[n,speed])
				quit(1)
				return
	print("Dragon speed: 1.2x for 1..159 blades at both movement speeds")
	var trial=Dragon.new(Vector2.ZERO,Vector2.RIGHT*100,1)
	trial.shatter([0,1,2,3,4,5,6,7])
	var invulnerable:={"p":Vector2.ZERO,"id":2,"hp":10,"boss":false}
	var start:Vector2=trial.spine[0]
	trial.age=0.3
	trial.advance(0.01,Vector2.ZERO,[invulnerable],func(_e,_d,_id):return 0.0,112)
	if trial.count!=1 or not is_equal_approx(start.distance_to(trial.spine[0]),112.*1.2*.01):
		printerr("Shattering eight swords must not accelerate the surviving sword")
		quit(1)
		return
	trial.advance(0.01,Vector2.ZERO,[invulnerable,invulnerable],func(_e,d,_id):return d,112)
	if trial.count!=0 or not trial.blades.is_empty():
		quit(1)
		return
	var near_foe:={"id":8,"p":Vector2(32,0),"hp":100}
	var far_foe:={"id":1,"p":Vector2(55,0),"hp":100}
	for order in [[far_foe,near_foe],[near_foe,far_foe]]:
		var one=Dragon.new(Vector2.ZERO,Vector2(150,0),1,[],1)
		var contacts:=[]
		one.advance(.4,Vector2.ZERO,order,func(e,d,_id):contacts.append(e.id);return d,112)
		if contacts!=[8] or one.count!=0:
			printerr("A fast blade must shatter on the first body crossed in either insertion order")
			quit(1)
			return
	quit()
