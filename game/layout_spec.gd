class_name LayoutSpec
extends RefCounted
## 참고 화면에서 측정한 구성(1080×1920 → 720×1280, ×2/3). 구역은 높이에 대한 비율 밴드다.
## 테스트(test_ui_layout.gd)와 렌더 검사가 같은 값을 읽는다.

const CANVAS := Vector2(720, 1280)
const TOL := 0.03  # 밴드 허용 오차(높이 비율)

## 구역 → [시작, 끝] (높이 비율)
const BANDS := {
	"topbar": [0.0, 0.055],
	"opp_cap": [0.07, 0.17],
	"opp_tags": [0.16, 0.19],
	"opp_info": [0.20, 0.26],
	"floor": [0.26, 0.52],
	"my_info": [0.60, 0.68],
	"my_cap": [0.68, 0.79],
	"my_tags": [0.77, 0.81],
	"hand": [0.86, 1.0],
}

# 획득패 네 그룹(광·열·띠·피)의 왼쪽 x 와 가로 폭
const GROUP_X := [10.0, 142.0, 317.0, 491.0]
const GROUP_W := [124.0, 170.0, 170.0, 219.0]
const CAP_SCALE := 0.62
const OPP_CAP_Y := 102.0
const MY_CAP_Y := 889.0
const OPP_TAG_Y := 208.0
const MY_TAG_Y := 992.0

# 상단 바·정보줄
const TOPBAR_H := 48.0
const OPP_INFO_Y := 268.0
const MY_INFO_Y := 800.0
const INFO_H := 46.0

# 바닥·더미
const FLOOR_SCALE := 0.80
const DECK_SCALE := 0.88
const DECK_POS := Vector2(315.0, 505.0)
## 바닥 월 그룹이 놓일 칸(왼쪽 위 좌표). 앞쪽일수록 먼저 쓴다. 더미(315~405, 505~643) 둘레에 흩어 놓는다.
## 아래 줄: x 24·114·204 | 더미 | 430·520·610, 위 줄: x 24·119·214·309·404·499·594.
## 앞의 6칸은 서로 멀리 떨어져 있어 두 장짜리 그룹이 있어도 이웃 칸과 겹치지 않는다.
const FLOOR_SLOTS := [
	Vector2(430, 505), Vector2(204, 505), Vector2(404, 345), Vector2(214, 345),
	Vector2(594, 345), Vector2(24, 345), Vector2(610, 505), Vector2(24, 505),
	Vector2(309, 345), Vector2(499, 345), Vector2(119, 345), Vector2(520, 505),
	Vector2(114, 505),
]
const MAX_TILT_DEG := 5.0

# 상대 손패: 위쪽 바 밑으로 뒷면이 살짝 보이게 늘어놓는다(남은 장수를 알 수 있다).
const OPP_HAND_SCALE := 0.55
const OPP_HAND_Y := 0.0
const OPP_HAND_STEP := 40.0

# 손패
const HAND_SCALE := 1.0
const HAND_Y := 1123.0
const HAND_SIDE_MARGIN := 4.0
const HAND_LIFT := 24.0


# 높은 화면: 위 묶음(y < TOP_END)은 맨 위, 아래 묶음(y >= BOTTOM_START)은 맨 아래에 붙이고 남는 높이는 가운데에 쓴다.
const TOP_END := 320.0
const BOTTOM_START := 790.0
## 손패 아래에 항상 두는 최소 여백. 기기 모서리가 둥글면 카드 끝이 잘리는데 안드로이드는 그 둥근 정도를 안전 영역으로 알려 주지 않는 경우가 많다.
const BOTTOM_MARGIN := 36.0
## 남는 높이가 모자라 아래 묶음을 올릴 때 바닥판이 위로 눌릴 수 있는 최대 높이(상대 정보줄과 겹치지 않는 한계).
const MAX_SQUEEZE := 60.0


## 창 높이와 위·아래 안전 영역으로 구역별 y 이동량({"top","mid","bottom"})을 구한다.
## 남는 높이 X = 창 높이 − 1280(0 미만이면 0). 위 안전 영역이 X 에서 먼저 가져간다.
## 아래에는 max(아래 안전 영역, BOTTOM_MARGIN) 만큼 여백을 남긴다. 나머지 E = X − 위 − 아래 여백.
## E 의 절반은 가운데(바닥판을 위·아래 묶음 사이 정중앙에 둔다), 전부는 아래 묶음이 내려간다.
## E 가 음수(남는 높이가 여백보다 작음)면 아래 묶음이 올라가고 바닥판이 조금 눌린다(최대 MAX_SQUEEZE).
static func offsets(window_h: float, safe_top: float, safe_bottom: float) -> Dictionary:
	var extra := maxf(0.0, window_h - CANVAS.y)
	var top := minf(maxf(safe_top, 0.0), extra)
	var pad := maxf(maxf(safe_bottom, 0.0), BOTTOM_MARGIN)
	var e := maxf(extra - top - pad, -MAX_SQUEEZE)
	return {"top": top, "mid": top + e * 0.5, "bottom": top + e}


## 기준 좌표(720×1280) y 하나를 구역별 이동량만큼 옮긴 값.
static func shift_y(y: float, off: Dictionary) -> float:
	if y < TOP_END:
		return y + float(off["top"])
	if y < BOTTOM_START:
		return y + float(off["mid"])
	return y + float(off["bottom"])


static func band_px(name: String) -> Vector2:
	var b: Array = BANDS[name]
	return Vector2(float(b[0]) * CANVAS.y, float(b[1]) * CANVAS.y)


## 카드 id 로 정하는 결정적 기울기(라디안). ±MAX_TILT_DEG.
static func tilt_of(card_id: int) -> float:
	var steps := int(MAX_TILT_DEG)
	var k := (card_id * 37) % (2 * steps + 1) - steps
	return deg_to_rad(float(k))
