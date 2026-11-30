extends RefCounted
## 캡처한 이미지에서 구역별 픽셀을 세는 도구. 구역은 이미지 크기에 대한 비율 사각형(x0,y0,x1,y1)이다.


static func _rect(img: Image, f: Array) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	return Rect2i(int(float(f[0]) * w), int(float(f[1]) * h), maxi(1, int(float(f[2] - f[0]) * w)), maxi(1, int(float(f[3] - f[1]) * h)))


## 구역 안에서 pred(Color)->bool 를 만족하는 픽셀의 비율(표본 격자).
static func ratio(img: Image, f: Array, pred: Callable) -> float:
	var r := _rect(img, f)
	var hit := 0
	var n := 0
	var step_x := maxi(1, r.size.x / 90)
	var step_y := maxi(1, r.size.y / 90)
	var y := r.position.y
	while y < r.position.y + r.size.y and y < img.get_height():
		var x := r.position.x
		while x < r.position.x + r.size.x and x < img.get_width():
			n += 1
			if pred.call(img.get_pixel(x, y)):
				hit += 1
			x += step_x
		y += step_y
	return float(hit) / float(maxi(n, 1))


## 카드의 흰 바탕처럼 밝은 픽셀
static func light(c: Color) -> bool:
	return c.r > 0.8 and c.g > 0.8 and c.b > 0.75


static func near(c: Color, target: Color, tol: float = 0.12) -> bool:
	return absf(c.r - target.r) < tol and absf(c.g - target.g) < tol and absf(c.b - target.b) < tol


## 구역 평균 색
static func average(img: Image, f: Array) -> Color:
	var r := _rect(img, f)
	var sum := Color(0, 0, 0, 0)
	var n := 0
	var step_x := maxi(1, r.size.x / 60)
	var step_y := maxi(1, r.size.y / 60)
	var y := r.position.y
	while y < r.position.y + r.size.y and y < img.get_height():
		var x := r.position.x
		while x < r.position.x + r.size.x and x < img.get_width():
			var c := img.get_pixel(x, y)
			sum += c
			n += 1
			x += step_x
		y += step_y
	return sum / float(maxi(n, 1))


## 특정 색에 가까운 픽셀을 모두 훑어 경계 상자(비율)를 돌려준다. 없으면 빈 Rect2.
static func bbox_of(img: Image, target: Color, tol: float = 0.1) -> Rect2:
	var minx := img.get_width()
	var miny := img.get_height()
	var maxx := -1
	var maxy := -1
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if near(img.get_pixel(x, y), target, tol):
				minx = mini(minx, x)
				miny = mini(miny, y)
				maxx = maxi(maxx, x)
				maxy = maxi(maxy, y)
	if maxx < 0:
		return Rect2()
	return Rect2(float(minx) / img.get_width(), float(miny) / img.get_height(),
		float(maxx - minx) / img.get_width(), float(maxy - miny) / img.get_height())


static func count_near(img: Image, f: Array, target: Color, tol: float = 0.1) -> int:
	var r := _rect(img, f)
	var n := 0
	for y in range(r.position.y, mini(r.position.y + r.size.y, img.get_height()), 2):
		for x in range(r.position.x, mini(r.position.x + r.size.x, img.get_width()), 2):
			if near(img.get_pixel(x, y), target, tol):
				n += 1
	return n


## 초록 계열(밝은 초록 버튼) / 빨강 계열(빨강 버튼). 생성한 이미지의 실제 색을 쓰므로 테마 상수에 묶지 않는다.
static func greenish(c: Color) -> bool:
	return c.g > 0.45 and c.g > c.r * 1.5 and c.g > c.b * 1.6


static func reddish(c: Color) -> bool:
	return c.r > 0.55 and c.r > c.g * 2.2 and c.r > c.b * 2.2


static func count_pred(img: Image, f: Array, pred: Callable) -> int:
	var r := _rect(img, f)
	var n := 0
	for y in range(r.position.y, mini(r.position.y + r.size.y, img.get_height()), 2):
		for x in range(r.position.x, mini(r.position.x + r.size.x, img.get_width()), 2):
			if pred.call(img.get_pixel(x, y)):
				n += 1
	return n


## 구역의 선명도: 이웃 픽셀 사이 밝기 차의 평균(가로+세로, vertical_only 면 세로만). 번지면 작아진다.
static func edge_energy(img: Image, f: Array, vertical_only: bool = false) -> float:
	var r := _rect(img, f)
	var sum := 0.0
	var n := 0
	var y := r.position.y
	while y < r.position.y + r.size.y - 1 and y < img.get_height() - 1:
		var x := r.position.x
		while x < r.position.x + r.size.x - 1 and x < img.get_width() - 1:
			var c := img.get_pixel(x, y)
			var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var cx := img.get_pixel(x + 1, y)
			var cy := img.get_pixel(x, y + 1)
			var dx := 0.0 if vertical_only else absf(l - (cx.r * 0.3 + cx.g * 0.59 + cx.b * 0.11))
			sum += dx + absf(l - (cy.r * 0.3 + cy.g * 0.59 + cy.b * 0.11))
			n += 1
			x += 1
		y += 1
	return sum / float(maxi(n, 1))
