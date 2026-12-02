extends Control

const MonthlyPrizes := preload("res://characters/monthly_prizes.gd")
const RIM := Color("#b88252")
const OUTLINE := Color("#48314c")

var turn := 0.0:
	set(value):
		turn = value
		queue_redraw()


static func prize_angle(index: int) -> float:
	var weight := float(MonthlyPrizes.PRIZES[index]["weight"]) * 0.5
	for previous in index:
		weight += float(MonthlyPrizes.PRIZES[previous]["weight"])
	return -TAU * weight / MonthlyPrizes.TOTAL_WEIGHT


func _draw() -> void:
	var center := size * 0.5 + Vector2(0, 8)
	var radius := minf(size.x, size.y) * 0.5 - 26.0
	if radius <= 0:
		return
	draw_circle(center, radius + 15.0, Color("#241a33"))
	draw_circle(center, radius + 8.0, RIM)
	var start := turn - PI * 0.5
	for prize: Dictionary in MonthlyPrizes.PRIZES:
		var end := start + TAU * float(prize["weight"]) / MonthlyPrizes.TOTAL_WEIGHT
		var points := PackedVector2Array([center])
		var steps := maxi(3, ceili(radius * (end - start) / 7.0))
		for step in steps + 1:
			points.append(center + Vector2.from_angle(lerpf(start, end, float(step) / steps)) * radius)
		draw_colored_polygon(points, prize["color"])
		draw_line(center, points[1], OUTLINE, 2.0)
		start = end

	draw_circle(center, 25.0, OUTLINE)
	draw_circle(center, 18.0, Color("#edc28c"))
	draw_circle(center, 10.0, Color("#59415f"))
	var pointer := center - Vector2(0, radius + 2.0)
	draw_colored_polygon(PackedVector2Array([
		pointer + Vector2(-16, -15), pointer + Vector2(16, -15), pointer + Vector2(0, 16),
	]), Color("#211526"))
	draw_colored_polygon(PackedVector2Array([
		pointer + Vector2(-11, -12), pointer + Vector2(11, -12), pointer + Vector2(0, 10),
	]), Color("#ffe1a4"))
