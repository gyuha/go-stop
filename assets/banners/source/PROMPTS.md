# 배너 붓글씨 생성 기록

생성 방식: 내장 image_gen. 기준: assets/go_effect/go_character.png, assets/combo_effect/event_label_hongdan.png.

## Atlas a

Production sprite atlas for Korean hwatu game. One transparent PNG image, landscape, 4 equal columns and exactly 2 equal rows, each cell is square, generously separated. Each cell contains exactly ONE character. Read cells left-to-right, top-to-bottom: "싹", "쓸", "이", "뻑", "첫", "자", "쪽", "따". Render these exact standalone Hangul syllables, no other text or captions or borders. Especially keep doubled consonants and bottom consonants anatomically correct. Match supplied STYLE references: broad energetic Korean brush strokes, warm ivory paint face, delicate gold/cream paint grain, close offset vivid vermilion brush shadow with burgundy at its inner edge. Handmade sweeping tapered stroke ends, crisp legible silhouette. NOT a computer font, not plastic, not metallic bevel. Every glyph has equal optical height, centered in its cell, ALL paint confined to central 76% of its cell, 12% clear padding each edge. No touching between cells. NO felt, no background, no drop-shadow background, no glow, no particles, no decorative slash, no grid, no watermark. True transparent alpha around each glyph and between cells. Characters are intended for lossless rectangular atlas slicing. Large high-resolution atlas at roughly 1024 pixels per cell if possible. References guide materials and brush style only; do not copy reference words.

## Atlas b

Production sprite atlas for Korean hwatu game. One transparent PNG image, landscape, 4 equal columns and exactly 2 equal rows, each cell is square, generously separated. Each cell contains exactly ONE character. Read cells left-to-right, top-to-bottom: "닥", "총", "통", "두", "폭", "탄", "상", "파". Render these exact standalone Hangul syllables, no other text or captions or borders. Especially keep doubled consonants and bottom consonants anatomically correct. Match supplied STYLE references: broad energetic Korean brush strokes, warm ivory paint face, delicate gold/cream paint grain, close offset vivid vermilion brush shadow with burgundy at its inner edge. Handmade sweeping tapered stroke ends, crisp legible silhouette. NOT a computer font, not plastic, not metallic bevel. Every glyph has equal optical height, centered in its cell, ALL paint confined to central 76% of its cell, 12% clear padding each edge. No touching between cells. NO felt, no background, no drop-shadow background, no glow, no particles, no decorative slash, no grid, no watermark. True transparent alpha around each glyph and between cells. Characters are intended for lossless rectangular atlas slicing. Large high-resolution atlas at roughly 1024 pixels per cell if possible. References guide materials and brush style only; do not copy reference words.

## Atlas c

Production sprite atlas for Korean hwatu game. One transparent PNG image, landscape, 3 equal columns and exactly 2 equal rows, each cell is square, generously separated. Each cell contains exactly ONE character. Read cells left-to-right, top-to-bottom: "산", "나", "박", "멍", "피", "!". Render these exact standalone Hangul syllables, no other text or captions or borders. Especially keep doubled consonants and bottom consonants anatomically correct. Match supplied STYLE references: broad energetic Korean brush strokes, warm ivory paint face, delicate gold/cream paint grain, close offset vivid vermilion brush shadow with burgundy at its inner edge. Handmade sweeping tapered stroke ends, crisp legible silhouette. NOT a computer font, not plastic, not metallic bevel. Every glyph has equal optical height, centered in its cell, ALL paint confined to central 76% of its cell, 12% clear padding each edge. No touching between cells. NO felt, no background, no drop-shadow background, no glow, no particles, no decorative slash, no grid, no watermark. True transparent alpha around each glyph and between cells. Characters are intended for lossless rectangular atlas slicing. Large high-resolution atlas at roughly 1024 pixels per cell if possible. References guide materials and brush style only; do not copy reference words.

## 자형 보정

싹은 ㅆ + ㅏ + ㄱ, 쪽은 ㅉ + ㅗ + ㄱ으로 교정했다. 싹은 별도 단일 글자 이미지(ssak.png)를 최종 사용한다. 나가리의 가는 동일 기준으로 단일 글자 이미지(ga.png)를 생성했다.

## 최종 패키징

atlas_a: 첫 생성의 싹·쪽 자형 보정판(싹은 ssak.png로 재정의).
atlas_b: 닥총통두폭탄상파.
atlas_c: 산나박멍피! 투명 배경 재생성판. 투명 픽셀의 RGB 색상은 삭제하지 않고 알파를 보존한다.
기존 족보 글자와 GO 숫자는 재사용한다. tools/pack_brush_banners.gd는 셀 분리·비율 유지 리사이즈·배치만 한다.

