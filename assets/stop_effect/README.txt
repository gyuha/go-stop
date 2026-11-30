MATGO BRUSH STOP / 호쾌한 붓맛 / REVISION 2

수정 사항
스의 ㅅ 사선과 ㅡ 가로획을 직접 가늘게 다시 그려 톱과 붓획의 무게를 맞췄습니다.
스의 글자 전체를 작게 축소한 방식이 아닙니다. 톱은 이전 파일과 완전히 같습니다.
아이보리 붓결, 금색 가장자리, 붉은색/버건디 그림자를 유지했습니다.

Production sprites
  stop_character_seu.png = 스 (ㅅ + ㅡ), revised
  stop_character_top.png = 톱 (ㅌ + ㅗ + ㅂ), unchanged
Both: 1024 x 1024 RGBA PNG with real transparent alpha.
Visible height: approximately 832 px. Shared visible bottom: y=928.
Center anchor: (0.5, 0.5). Paint-bottom anchor: (0.5, 0.90625).

macOS integration
Unzip this package. Replace the existing 스 texture with stop_character_seu.png.
The included 톱 texture is byte-identical to the original and need not be replaced.
Retain independent image nodes so the two glyphs can animate separately.
The user's later optical-size feedback takes priority over the equal-height layout.
Render 스 at 0.90 and 톱 at 1.0 relative canvas scale, uniformly in both axes.
Keep the existing stroke-weight-approved PNG pixels and shared paint bottom.
Center the whole word on its visible ink bounds. Use the runtime optical_spacing
manifest values: visible gap48 source px and canvas origin separation815.2 px.
These values are scaled by the common reference canvas scale, with each glyph's
individual uniform display factor applied to its own visible bounds.
No project, timing, sound, particle, or animation files are changed by this package.

Preview
MatgoBrushStop-preview.png shows before/after at 256, 128, 96, and 64 px canvas
sizes on dark teal, plus a light-background alpha check. Preview backgrounds
and labels are not embedded in the production sprites.

Built-in image generation was used for the actual stroke redraw, followed by
alpha-preserving proportional normalization and transparent canvas placement.
The package contains no installers or scripts to run.
