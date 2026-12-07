// 从 simulation/ 编译：typst compile --root . vis/detector-hierarchy.typ docs/detector-hierarchy.pdf
#import "diagram-theme.typ": *
#set document(title: "Geant4 探测器体积的母子关系")
#set page(width: 243mm, height: auto, margin: 1.4mm, fill: white)
#set text(font: fonts, lang: "zh", region: "CN", size: 12pt, fill: ink)
#set block(spacing: 0pt)

// 格数和层厚跟随模拟清单。框内只画一个逻辑体，用 × 标出副本数。
#let geom = yaml("../config/run.yaml").geometry
#let side = geom.cells_per_side
#let copies = side * side
#let grid-size = [#side × #side]
#let heading(s) = text(fill: dark, weight: "bold", size: 14pt, s)
#let note(s) = text(fill: muted, size: 10.5pt, s)
#let scint = (fill: lavender, stroke: 1pt + rgb("#9933cc"))
#let lead = (fill: light, stroke: 1pt + gray)

// 大卡片放读出格或转换板；塔内的两种子体使用小卡片。
#let card(style, title, description, detail: none) = block(
  width: 100%, height: if detail == none { 15mm } else { 37mm },
  radius: 1.3mm, inset: 1mm, ..style,
  align(center + horizon, stack(
    dir: ttb, spacing: if detail == none { 1.6mm } else { 3.5mm },
    if detail == none { strong(title) } else { heading(title) },
    if detail == none { note(description) } else { description },
    ..if detail == none { () } else { (note(detail),) },
  )),
)

#block(width: 100%, stroke: 1.3pt + dark, radius: 2.4mm, inset: 5mm)[
  #grid(columns: (auto, 1fr, auto), align: horizon, column-gutter: 5mm,
    heading("World"), [世界体], note([默认配置　·　从左至右沿束流方向 +z]))
  #v(5mm)
  #grid(columns: (1.02fr, 1.12fr, 1.02fr, 3fr), gutter: 3mm,
    card(scint, [SPD × #copies], [闪烁格], detail: [#grid-size 阵列]),
    card(lead, [Converter × 1], [铅转换板], detail: [整块放置]),
    card(scint, [PS × #copies], [预簇射闪烁格], detail: [#grid-size 阵列]),
    block(height: 37mm, inset: 3mm, radius: 1.3mm, stroke: 1pt + purple)[
      #grid(columns: (1fr, auto), align: horizon,
        heading([Tower × #copies]), [ECAL 塔 · #grid-size])
      #v(2.3mm)
      #note([每塔沿 +z 重复 #geom.ecal_layers 次，先铅后闪烁体])
      #v(2.3mm)
      #grid(columns: (1fr, 1fr), gutter: 3mm,
        card(lead, [Absorber], [铅片 · #geom.absorber_thickness_mm mm]),
        card(scint, [EcalScint], [闪烁片 · #geom.scintillator_thickness_mm mm]))
    ],
  )
]
