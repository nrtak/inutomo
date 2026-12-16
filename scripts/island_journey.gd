class_name IslandJourney
extends RefCounted

# The journal, Today and Home read the same saved milestones. Looking at a
# suggestion must never accept a request, advance a story or award a keepsake.
const SEASONS = {
	"spring":["Training","Fetch","Run"],
	"summer":["Walk","Beach","Shells"],
	"fall":["Care","Training","Tricks"],
	"winter":["Play","Walk","Lanterns"]
}
const PROJECTS = {
	"spring":["Spring relay","Ben needs a lead dog to show the new pups where the race starts.","Ben marks the course. A game of fetch will show the pups how to run it.","Nora has the flags ready. Lead the puppies around the green!","The smallest puppy followed %s all the way to the finish."],
	"summer":["Summer shore day","Kai wants to find a quiet stretch of sand for the pups. Walk the shore together.","Momo found the first tracks. Search for a shell together to mark the trail.","June has a basket ready. Help Kai lead the treasure hunt!","June strung the shells %s found across the picnic shelter."],
	"fall":["Autumn showcase","Leah wants the shy pups to see how gentle a brush can be. Give your dog a turn.","Ben has saved a spot near the stage. Practice a trick together.","The pups are watching. Start the show with Ben!","A shy puppy saw %s take a bow and tried one too."],
	"winter":["Winter lights","Ren wants to welcome the last ferry. Play ball at home to warm up for the walk.","Owen spotted the ferry. Walk the coast to check the path with Kai.","Ren is at the pier. Help Owen light the way home.","The ferry answered with a toot. %s led the visitors home."]
}
const ACTIONS = {
	"Training":["Practice with Ben","Training","Life:Training","training_treat"],
	"Fetch":["Fetch with Ben","Play fetch","Fetch","play"],
	"Walk":["Walk the coast","Coast walk","Walk","leaf"],
	"Beach":["Find a shell with Momo","Shell hunt","Moment:Beach","shell"],
	"Care":["Brush your dog","Brush","Home","care"],
	"Play":["Play ball at Home","Play ball","Moment:Home","play"]
}
const SHORT = {"Run":"Fun run","Picnic":"Club picnic","Lanterns":"Lantern walk","Shells":"Shell hunt","Tricks":"Trick show","Tidy":"Club tidy-up"}
const FOLLOW_UP = {
	"Run":"Ben saw those quick turns at fetch. He saved you a spot in the race.",
	"Shells":"Kai marked a trail near the spot where you and Momo found the pearl shell.",
	"Picnic":"Leah is setting up a water stop for Nora’s picnic. Help the pups cool off.",
	"Tricks":"Ben wants the other puppies to see the trick you learned together.",
	"Lanterns":"The beacon is shining again. Help Owen and Ren light the path from the ferry.",
	"Tidy":"Nora needs help making space for new playmates at the Club."
}

static func idea(title: String, short_name: String, place: String, icon: String, why: String, thread: String="Island life") -> Dictionary:
	return {"title":title,"short_title":short_name,"place":place,"icon":icon,"why":why,"thread":thread,"focus":""}

static func festival(id: String, why: String, thread: String="Neighbors") -> Dictionary:
	var event: Dictionary=IslandFestivals.EVENTS[id]
	return idea(event.name,SHORT[id],"Festival:"+id,event.icon,why,thread)

static func available_season(game: Node) -> String:
	var active: String=game.life.adventure.get("hosting","")
	if active!="": return active
	if game.growth_stage()!="Adult" or not game.life.moments.gathered or not IslandFestivals.fairground_open(game): return ""
	var season=Art.season()
	return "" if game.life.picture_pages.has(season) else season

static func start_hosting(game: Node) -> bool:
	var season=available_season(game)
	if season=="" or game.life.adventure.hosting!="" or not game.can_explore(): return false
	game.life.adventure.hosting=season
	game.life.adventure.host_step=0
	game.remember(game.puppy_name+" is helping the neighbors host "+PROJECTS[season][0]+".")
	game.changed.emit()
	game.save_game()
	return true

static func record(game: Node, action: String) -> void:
	var state: Dictionary=game.life.adventure
	var season: String=state.get("hosting","")
	if season=="" or state.host_step>=2: return
	if SEASONS[season][state.host_step]==action:
		state.host_step+=1
		game.remember(PROJECTS[season][state.host_step+1])

static func hosting_finale(game: Node) -> String:
	var state: Dictionary=game.life.adventure
	if state.get("host_step",0)!=2 or state.get("hosting","")=="": return ""
	return SEASONS[state.hosting][2]

static func finish_hosting(game: Node, id: String) -> String:
	if id!=hosting_finale(game) or id=="": return ""
	var season: String=game.life.adventure.hosting
	IslandMemories.keep_page(game,season)
	game.life.adventure.hosting=""
	game.life.adventure.host_step=0
	var line: String=PROJECTS[season][4] % game.puppy_name
	game.remember(line)
	return line+" A new picture is in your journal."

static func project(game: Node) -> Dictionary:
	var season=available_season(game)
	if season=="": return {}
	var lines: Array=PROJECTS[season]
	var step: int=game.life.adventure.host_step
	if game.life.adventure.hosting=="":
		return idea("Host "+lines[0],"Host the fair","Fairground","welcome_ribbon",lines[1],"Fairground")
	var stage="%s · %d of 3" % [lines[0],step+1]
	var action: String=SEASONS[season][step]
	if step==2:
		if game.life.festivals[action].claimed>=IslandLife.today():
			return idea("See other gatherings","Festivals","Life:Events","welcome_ribbon","You joined today’s "+IslandFestivals.EVENTS[action].name+". Your preparations are saved. You can host from tomorrow.",stage)
		return festival(action,lines[3],stage)
	var spec: Array=ACTIONS[action]
	var result=idea(spec[0],spec[1],spec[2],spec[3],lines[step+1],stage)
	if action=="Care": result.focus="Care"
	return result

static func unfinished(game: Node) -> Dictionary:
	var life: Dictionary=game.life
	var request: Dictionary=life.surprises
	if request.accepted and request.kind!="":
		if request.kind=="Visit":
			if request.route=="Fetch": return idea("Fetch with "+request.buddy,"Play fetch","Fetch","play",request.buddy+" is ready to chase the ball together.")
			return idea("Play with "+request.buddy,request.buddy+"’s visit","Surprise","heart","Your visitor is ready to pick up where you left off.")
		var person: String=IslandSurprises.REQUESTS[request.kind].person
		var item: String=IslandSurprises.REQUESTS[request.kind].object
		if request.step==2:
			return idea("Return to "+person,"See "+person,"Return item","menu_bag","You found "+item+". Take it back together.")
		return idea("Help "+person,"Help "+person,"Surprise","leaf","Follow your dog’s nose to find "+item+".")
	if life.delivery.recipient!="":
		var parcel=IslandLife.delivery_info(game)
		return idea("Deliver to "+parcel.person,"See "+parcel.person,parcel.place,"menu_bag",parcel.text,"Owen’s parcel")
	for kind in ["Fetch","Walk"]:
		if game.has_outing(kind):
			return idea("Resume "+kind,"Resume "+kind,kind,"play" if kind=="Fetch" else "leaf","Your place is saved. Finish the outing together.")
	if life.playdate.day==IslandLife.today() and life.playdate.step in [1,2]:
		return idea("Finish your playdate","Playdate","Life:Playdate","heart",IslandAdventure.companion(game)+" is waiting for another turn.")
	for id in life.festivals:
		if life.festivals[id].step in [1,2]:
			return festival(id,"Pick up where you left off. You’ve finished %d of 3." % life.festivals[id].step,"Continue")
	if life.connections.mystery in [1,2,3,4]:
		var clue=IslandConnections.mystery_step(game)
		return idea(clue.button,clue.place,"Mystery" if life.connections.mystery<4 else "Puppy Club",clue.icon,clue.hint,"The welcome star")
	if request.picnic_place!="" and not request.picnic_shared:
		return idea("Join June and Milo","June’s picnic",request.picnic_place,"menu_bag","June packed the basket you found. Meet her at the "+request.picnic_place+".")
	if life.adventure.get("hosting","")!="": return project(game)
	for person in life.favors:
		var favor=IslandLife.favor_status(game,person).state
		if favor=="ready": return idea("See "+person+" in Friends","See "+person,"Life:Friends","heart",person+" has a thank-you waiting for you.")
		if favor=="active":
			var action: String=IslandLife.PEOPLE[person]
			if action=="Feed" and game.needs.Hunger>=99: continue
			var plan: Dictionary=IslandLife.FAVOR_ACTIONS[action]
			var task=idea(IslandLife.FAVOR_TITLES[person],"Help "+person,plan.place,"heart",plan.instruction,person+"’s favor")
			if plan.place=="Home": task.focus=action
			return task
	return {}

static func picnic(game: Node) -> Dictionary:
	var state: Dictionary=game.life.welcome_day
	if not state.started:
		return idea("Meet Nora for Welcome Day","Meet Nora","Life:Welcome Day","heart","Nora wants every puppy to have a friend at the picnic.","Welcome Day")
	if not state.lesson:
		return idea("Practice Come with Ben","See Ben","Moment:Recall","training_treat","Ben knows a game that will help the pups find each other at the picnic.","Welcome Day")
	if not state.momo or not state.beach:
		return idea("Find a shell with Momo","Meet Momo","Moment:Beach","shell","Kai spotted a shell on the sand. Meet Momo and scout the picnic beach.","Welcome Day")
	if not state.treats:
		return idea("Pack treats with June","See June","Shop","treat","June has the biscuits ready. Help her pack the picnic bag.","Welcome Day")
	return idea("Join Nora’s picnic","Join picnic","Life:Welcome Day","heart","Everyone is ready. Show Momo what you learned with Ben.","Welcome Day")

static func harbor(game: Node) -> Dictionary:
	var step=IslandStory.next_step(game)
	var place: String=step.place
	return idea(step.button,{"Harbor":"See Owen","Keeper’s Cottage":"See Ren","Moment:Cottage":"Sea glass"}.get(place,"Lighthouse"),place,"harbor" if place=="Harbor" else "lantern",step.text,"Harbor lights")

static func linked_festival(game: Node) -> String:
	var life: Dictionary=game.life
	var links={"Lanterns":life.story.get("beacon_checked",false),"Picnic":life.memories.has("water_stop"),"Run":life.daily.get("Fetch",0)>0 or life.memories.has("first_catch"),"Shells":life.moments.shell,"Tricks":life.memories.has("first_trick"),"Tidy":life.playdate.visits>0}
	for id in links:
		if links[id] and life.festivals[id].visits==0: return id
	return ""

static func next(game: Node) -> Dictionary:
	var routine=IslandActivities.next_daily_task(game)
	var life: Dictionary=game.life
	if PuppyHealth.unwell(game): return routine
	if game.resting or game.needs.Energy<15 or (game.needs.Energy<30 and life.daily.get("Rest",0)==0):
		var wake=game.resting and game.needs.Energy>=15
		var rest=idea("Wake your puppy" if wake else ("Let your puppy rest" if game.resting else "Take a cozy rest"),"Wake up" if wake else "Rest","Home","rest","The island can wait. Your plans are saved.","Care")
		rest.focus="Rest" if wake or not game.resting else ""
		return rest
	for key in ["Hunger","Cleanliness","Happiness"]:
		if game.needs[key] >= (35 if key=="Cleanliness" else 45): continue
		var focus: String={"Hunger":"Feed","Cleanliness":"Care","Happiness":"Play"}[key]
		var care=idea({"Feed":"Feed your puppy","Care":"Brush your puppy","Play":"Play together"}[focus],IslandLife.action_label(focus),"Home",focus.to_lower(),"A little time together before heading out.","Care")
		care.focus=focus
		return care
	var task=unfinished(game)
	if not task.is_empty(): return task
	var welcome: Dictionary=life.welcome_day
	var beacon: bool=life.story.get("beacon_checked",false)
	if welcome.started and not welcome.celebrated: return picnic(game)
	if not beacon and (life.story.get("welcome",false) or life.story.get("met_keeper",false)): return harbor(game)
	if routine.get("focus","")=="Feed": return routine
	if beacon and welcome.celebrated and not life.moments.gathered:
		return idea("Gather at the lighthouse","Reunion","Moment:Lighthouse","lighthouse","Ren saved the best view for the friends you met at Nora’s picnic.","A light for everyone")
	var event=linked_festival(game)
	if not welcome.started and ((event=="Run" and life.daily.get("Fetch",0)>0) or (event=="Picnic" and life.memories.get("water_stop","")==IslandLife.today())):
		return festival(event,FOLLOW_UP[event])
	if not welcome.celebrated and (life.moments.shell or life.playdate.visits>0 or beacon or life.memories.has("first_friend")): return picnic(game)
	if welcome.celebrated and not beacon: return harbor(game)
	if available_season(game)!="": return project(game)
	if event!="": return festival(event,FOLLOW_UP[event])
	if life.moments.gathered:
		if not IslandFestivals.fairground_open(game):
			for id in IslandFestivals.EVENTS:
				if life.festivals[id].visits==0: return festival(id,"Join two different gatherings to open Nora’s Fairground.")
		if life.connections.mystery==0:
			return idea("Find Nora’s welcome star","Help Nora","Puppy Club","welcome_ribbon","Nora found a loose ribbon by the Club door. Can your dog follow the trail?")
		var featured=IslandFestivals.featured()
		if life.festivals[featured].claimed<IslandLife.today(): return festival(featured,IslandFestivals.EVENTS[featured].intro,"Today’s festival")
		var favorite=IslandConnections.favorite_place(game)
		if favorite!="": return idea("Visit "+favorite,"Favorite spot",favorite,"heart",game.puppy_name+" knows this path by heart.","A familiar place")
	return routine
