// 从 simulation/ 编译：typst compile --root . vis/action-flow.typ docs/action-flow.pdf
#import "diagram-theme.typ": *
#set document(title: "一次事例中的输运与读出")
#set page(width: 244mm, height: 126mm, margin: 0mm, fill: white)
#set text(font: fonts, lang: "zh", region: "CN", size: 11.5pt, fill: ink)
#set block(spacing: 0pt)

#let user = (fill: lavender, stroke: 1pt + purple)
#let kernel = (fill: light, stroke: 1pt + gray)
#let at(x, y, body) = place(top + left, dx: x * 1mm, dy: y * 1mm, body)
#let point(p) = (p.at(0) * 1mm, p.at(1) * 1mm)

// 折线的坐标以 mm 给出，最后一段的方向决定箭头朝向。
#let arrow(..points) = {
  let path = points.pos()
  for (a, b) in path.zip(path.slice(1)) {
    at(0, 0, line(start: point(a), end: point(b), stroke: 1.25pt + gray))
  }
  let (x, y) = path.last()
  let (px, py) = path.at(-2)
  let length = calc.sqrt(calc.pow(x - px, 2) + calc.pow(y - py, 2))
  let dx = (x - px) / length
  let dy = (y - py) / length
  let bx = x - 2.7 * dx
  let by = y - 2.7 * dy
  at(0, 0, polygon(point((x, y)),
    point((bx + 1.35 * dy, by - 1.35 * dx)),
    point((bx - 1.35 * dy, by + 1.35 * dx)), fill: gray, stroke: none))
}

#let main-x = 42.5
#let main-width = 108
#let mid = main-x + main-width / 2
#let right-edge = main-x + main-width
#let height = 15
#let node(y, style, name, detail, x: main-x, width: main-width) = at(x, y, block(
  width: width * 1mm, height: height * 1mm, radius: 1.8mm, ..style,
  align(center + horizon, stack(dir: ttb, spacing: 1.6mm,
    text(size: if width == main-width { 14pt } else { 11.5pt },
      fill: dark, weight: "semibold", name),
    text(size: 11pt, detail),
  )),
))
#let legend(style, title) = [
  #box(width: 3.8mm, height: 3.8mm, radius: 0.55mm, baseline: 0.4mm, ..style)
  #h(1mm)#title
]
#let branch(x, y, s) = at(x, y, text(fill: muted, size: 11pt, s))

#at(7, 4.5, text(size: 17pt, weight: "bold", fill: dark, [一次事例中的输运与读出]))
#at(157, 5.4, legend(user, [本实验的动作]))
#at(198, 5.4, legend(kernel, [Geant4 内核]))

// 从上到下是一个事例的五个主要时机，右侧单列事例写出。
#let primary = 16.5
#let begin = 38.2
#let track = 60
#let step = 82.6
#let score = 105.2
#let end-x = 179.5
#for (a, b) in ((primary, begin), (begin, track), (track, step), (step, score)) {
  arrow((mid, a + height), (mid, b - 0.4))
}
#let track-mid = track + height / 2
#let step-mid = step + height / 2
#let score-mid = score + height / 2
#arrow((right-edge, track-mid), (end-x - 0.4, track-mid))
#arrow((right-edge, score-mid), (168, score-mid), (168, step-mid), (right-edge + 0.4, step-mid))
#arrow((main-x, score-mid), (12.5, score-mid), (12.5, track-mid), (main-x - 0.4, track-mid))

#node(primary, user, [Primary · GeneratePrimaries], [按束流参数生成初级顶点，保存入射方向])
#node(begin, user, [Events · BeginOfEventAction], [清零本事例的逐格沉积，保留入射真值])
#node(track, kernel, [取下一条待跟踪径迹], [初级和次级粒子都由 Geant4 跟踪])
#node(step, kernel, [将当前粒子输运一步], [按几何边界与物理过程推进，计算本步沉积和次级粒子])
#node(score, user, [Scoring · UserSteppingAction], [累加闪烁体中的正沉积，ECAL 同时累计 ΔE·z])
#node(track, user, [Events · EndOfEventAction], [记录事例号，ROOT 树填一行], x: end-x, width: 60)

#branch(155.4, track-mid - 5.8, [径迹已取完])
#branch(mid + 3, track + height + 1.4, [有待跟踪径迹])
#branch(171.5, 96.4, [同一径迹\ 继续下一步])
#branch(15.8, 84.5, [本条径迹\ 结束])
