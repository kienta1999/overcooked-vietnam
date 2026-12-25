class_name BotJob extends RefCounted
## What one bot is currently cooking.

var recipe_id: String = ""
var order_uid: int = -1
var vessel: String = ""
## Parts the dish needs, and the parts that go on the rolling mat first.
var parts: Array[String] = []
var roll_parts: Array[String] = []
## The part of `parts` that comes off the mat, "" when the dish needs no roll.
var roll_id: String = ""
var dish: DishState = null
## Loose ingredients this job fetched, by ingredient id.
var items: Dictionary = {}
## Stations this job has booked, by purpose.
var claims: Dictionary = {}
var idle_time: float = 0.0
var signature: String = ""


func dish_has(part: String) -> bool:
	return dish != null and dish.parts.has(part)
