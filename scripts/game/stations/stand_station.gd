class_name StandStation extends Station
## M: the extinguisher's own place. It takes nothing else, so there is always room to put
## it back.


func can_accept(thing: RefCounted) -> bool:
	return thing is Extinguisher


func takes_throws() -> bool:
	return false


func can_burn() -> bool:
	return false
