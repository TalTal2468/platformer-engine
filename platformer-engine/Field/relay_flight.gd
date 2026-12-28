extends "res://Field/drone_flight.gd"
## Two local maintenance routes using the universal remote flight controls.
func setup(id:int):
	var gap=Field.flight_stat("gate")
	var trim=gap/2.0
	success_text="RELAY ONLINE   /   SUPPLIES RECOVERED"
	if id==0:
		title="ARCADIA  /  RELAY SURVEY"
		objective="TRACE THE FOREST RELAY CIRCUIT"
		backdrop=preload("res://Assets/Planet1/works_back.png")
		goals=[Vector2(178,106),Vector2(436,406),Vector2(681,110),Vector2(931,388)]
		walls=[Rect2(268,48,48,275-gap),Rect2(530,210+gap,44,256-gap),Rect2(795,48,40,260-gap)]
		rotors=[Vector2(412,233),Vector2(705,321)]
		courier=false
	elif id==1:
		title="TRITUS  /  DIVE RELAY"
		objective="RECOVER BOTH POWER CELLS"
		backdrop=preload("res://Assets/Planet2/deep_city.png")
		goals=[Vector2(355,405),Vector2(610,103),Vector2(915,394),Vector2(905,98)]
		walls=[Rect2(240,48,42,233-gap),Rect2(466,175+gap,42,291-gap),Rect2(745,48,40,280-gap),Rect2(830,220+trim,80,56-trim)]
		rotors=[Vector2(377,235),Vector2(648,315)]
		courier=true
