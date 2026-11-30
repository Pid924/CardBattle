class_name Rules
## ===== ไฟล์ตั้งค่ากติกาทั้งหมดของเกม =====
## แก้ค่าตรงนี้ที่เดียวเพื่อเปลี่ยนกติกา

const START_HP := 300            ## เลือดเริ่มต้นของแต่ละฝั่ง
const MAX_HP := -1               ## เลือดสูงสุด (-1 = ไม่จำกัด ฮีลเกิน 300 ได้)
const HAND_SIZE := 7             ## จำนวนไพ่ในมือ
const DISCARD_PER_TURN := 2      ## ต้องทิ้งกี่ใบตอนต้นเทิร์น
const ATTACK_CARDS := 3          ## ใช้กี่ใบโจมตี
const VALID_LAST_DIGITS := [8, 9] ## ค่าเริ่มต้น (ถ้าไม่ได้เลือกอาชีพ)

## ----- ความสามารถดอกเหมือนกันทั้ง 3 ใบ -----
const SPADE_DAMAGE_BONUS_PERCENT := 10   ## โพธิ์ดำ: ดาเมจ +10% (ปัดขึ้น)
const HEART_HEAL_PERCENT := 15           ## โพธิ์แดง: ฮีล 15% ของดาเมจที่ทำได้ (ปัดขึ้น)
const CLUB_REMOVE_COUNT := 2             ## ดอกจิก: ทิ้งไพ่ใบสูงสุดของศัตรูกี่ใบ
const DIAMOND_SWAP_COUNT := 1            ## ข้าวหลามตัด: สลับไพ่กี่ใบ
## ข้าวหลามตัด: true = ห้ามหยิบ 3 ใบที่เพิ่งใช้โจมตีคืนจากกองทิ้ง
const DIAMOND_EXCLUDE_JUST_PLAYED := false

## ----- ค่าของไพ่ (เกมเลือกค่าที่ทำให้ลงท้าย 8/9 และได้ผลรวมมากที่สุดให้อัตโนมัติ) -----
const ACE_VALUES := [1, 2, 3]
const JACK_VALUES := [10, 11]
const QUEEN_VALUES := [10, 12]
const KING_VALUES := [10, 13]

## ----- โบนัส -----
const STRAIGHT_HEAL := 5          ## เรียงที่ลงท้าย 8/9: โจมตีได้ + เลือด +5
const STRAIGHT_REDRAW_ON_FAIL := true ## เรียงที่ไม่ลงท้าย 8/9: ทิ้ง 3 ใบแล้วจั่วใหม่ได้ ไม่เสียเทิร์น
const TRIPLE_ALWAYS_ATTACKS := true   ## ตอง: โจมตีได้ทันทีแม้ไม่ลงท้าย 8/9
const TRIPLE_BASE_DAMAGE := 30        ## ตอง: ดาเมจ = 30 + ค่าไพ่ (AAA=31 ... KKK=43)
const STRAIGHT_ACE_HIGH := false  ## true = Q-K-A นับเป็นเรียง (A-2-3 นับเสมอ)
const STRAIGHT_WRAP := false      ## true = K-A-2 นับเป็นเรียง
const BONUSES_STACK_WITH_SUIT := true ## โบนัสเรียง/ตองใช้ร่วมกับความสามารถดอกได้

## ----- ลำดับเหตุการณ์ -----
## หลังโจมตี: 3 ใบที่ใช้ลงกองทิ้ง แล้วจั่วให้ครบ 7 ทันที
## ดอกจิก: ไพ่ศัตรูลงกองทิ้ง แล้วศัตรูจั่วให้ครบ 7 ทันที
## ไพ่แต้มเท่ากัน (ดอกจิก/ข้าวหลามตัด): ผู้โจมตีเป็นคนเลือก
## กองสุ่มหมดเมื่อไหร่: สับกองทิ้งทั้งหมดเป็นกองสุ่มทันที
## จั่วเลือกคนเริ่ม: ใครแต้มสูงกว่าเริ่มก่อน, เสมอ = จั่วใหม่
const HIGHER_CARD_STARTS := true

## ----- ข้อความ -----
const SUIT_NAMES := ["โพธิ์ดำ", "โพธิ์แดง", "ดอกจิก", "ข้าวหลามตัด"]
const PLAYER_NAMES := ["อัศวิน", "จอมเวท"]

## ----- อาชีพ -----
## digits = เลขลงท้ายที่อาชีพนี้ใช้โจมตีได้ (เลขติดกัน 2 ตัว)
## kind = หน้าตาตัวละคร, fx = เอฟเฟกต์ตอนโจมตี
const CLASSES := [
	{"id": "assassin", "name": "นักฆ่า", "digits": [0, 1], "fx": "daggers", "desc": "เงียบ เร็ว ฟันเป็นชุด"},
	{"id": "warrior", "name": "นักรบ", "digits": [1, 2], "fx": "axe", "desc": "ขวานยักษ์ ฟาดสะเทือนพื้น"},
	{"id": "knight", "name": "อัศวิน", "digits": [3, 4], "fx": "slash", "desc": "ดาบและโล่ ฟันเป็นแนว"},
	{"id": "priest", "name": "นักบวช", "digits": [5, 6], "fx": "holy", "desc": "เรียกเสาแสงศักดิ์สิทธิ์"},
	{"id": "archer", "name": "นักธนู", "digits": [7, 8], "fx": "arrow", "desc": "ยิงธนูจากระยะไกล"},
	{"id": "mage", "name": "จอมเวท", "digits": [8, 9], "fx": "bolt", "desc": "ลูกพลังเวทมนตร์"},
]


static func class_by_id(id: String) -> Dictionary:
	for c in CLASSES:
		if c.id == id:
			return c
	return CLASSES[0]


static func digits_text(d: Array) -> String:
	return "%d หรือ %d" % [d[0], d[1]]
