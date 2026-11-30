MATGO BRUSH SCORING EVENTS / 호쾌한 붓맛

Event coverage (exact Hangul)
고도리 = 고 + 도 + 리
초단 = 초 + 단
홍단 = 홍 + 단
청단 = 청 + 단
삼광 = 삼 + 광
비삼광 = 비 + 삼 + 광
사광 = 사 + 광
오광 = 오 + 광

PRODUCTION ASSETS
12 separate reusable Hangul PNG sprites, each 1024×1024 RGBA with true alpha.
8 optional assembled word PNGs; use separate glyphs for independent pops.
Existing 고 is byte-identical to the accepted GO resource.
All glyphs share visible paint bottom y=928. Broad glyphs have slightly smaller
stored height to preserve safe outer margins; apply manifest optical_scale.
Use manifest visible bounds rather than equal-width canvas cells for spacing.

ABOVE-CARD LAYOUT
Place the label above the captured-card group that earned the event.
Center the total visible label width on that group. Suggested visible letter
height is 40 pt; compact 32 pt and large 48 pt. Keep the label clear of the cards.
Visible gap = 56/832 of visible letter height, about 2.7 pt at 40 pt height.
Layout final positions first, then pop each syllable independently around its
paint-bottom anchor (0.5, 0.90625). Do not recalculate word spacing as it pops.
Do not show the event as a screen-center GO/STOP overlay.
The manifest includes complete placement formulas and exact glyph mappings.

VISUAL STYLE
Warm ivory brush face; subtle gold texture; tight vermilion/burgundy painted
shadow. No background, frame, badge, particles, ornamental border or glow.
Preview backgrounds and captions are not embedded in production images.

VERIFICATION
Korean spelling and structures inspected; 리 corrected to ㄹ + ㅣ before export.
Small-size output checked at 40 px visible height in the full-set preview;
individual worker reviews also include 64/48/40 px canvas sizes.
Every production PNG has fully transparent outer edges. ZIP integrity checked.
The package contains assets, metadata and instructions, with no executable.

Built-in image generation produced the painted glyphs. Packaging used only
alpha-preserving proportional cropping, scaling and compositing. No original
GO or STOP resource was modified. Sounds and game code are not included.
