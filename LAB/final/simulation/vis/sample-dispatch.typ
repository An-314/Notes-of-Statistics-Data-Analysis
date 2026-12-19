// 从 simulation/ 编译：typst compile --root . vis/sample-dispatch.typ figures/sample-dispatch.pdf
#import "diagram-theme.typ": *
#set document(title: "一组束流怎样生成一份 ROOT 样本")
#set page(width: 184mm, height: 70mm, margin: 0mm, fill: white)
#set text(font: fonts, size: 10pt, lang: "zh")
#let frame = rgb("#cc99ff")
#let cfg = run-config()
#let sample = sys.inputs.at("sample", default: if "gamma_50" in cfg.samples { "gamma_50" } else {
  cfg.samples.keys().first()
})
#let beam = cfg.samples.at(sample)
#let count = calc.ceil(cfg.events / cfg.chunk_size)

#let at(x, y, body) = place(top + left, dx: x * 1mm, dy: y * 1mm, body)
#let label(x, y, body, size: 9pt, color: ink, weight: "regular") = at(x, y, text(
  size: size,
  fill: color,
  weight: weight,
  body,
))
#let panel(x, y, w, h, fill: light) = at(x, y, rect(
  width: w * 1mm,
  height: h * 1mm,
  fill: fill,
  stroke: 0.7pt + frame,
  radius: 2mm,
))
#let edge(x1, y1, x2, y2) = at(0, 0, line(
  start: (x1 * 1mm, y1 * 1mm),
  end: (x2 * 1mm, y2 * 1mm),
  stroke: 0.85pt + purple,
))
#let arrow(x, y) = at(x - 1.8, y - 1.2, polygon(
  (0mm, 0mm),
  (1.8mm, 1.2mm),
  (0mm, 2.4mm),
  fill: purple,
  stroke: none,
))
#let job(i, y) = {
  let events = calc.min(cfg.chunk_size, cfg.events - i * cfg.chunk_size)
  let seed = beam.seed + i * cfg.seed_stride
  panel(57, y, 65, 9.5)
  label(60, y + 2.1, [第 #i 批 · #events 个事例])
  label(96, y + 2.1, [seed #seed], size: 8.5pt, color: dark)
}

#label(3, 9.2, [一组束流怎样生成一份 ROOT 样本], size: 16pt, weight: "bold", color: dark)
// #label(3, 11.5, [#sample · #beam.kinetic_GeV GeV · 共 #cfg.events 个事例], size: 10pt)
#label(3, 20, [Python · 拆分任务], weight: "bold", color: purple)
#label(57, 20, [Geant4 · 每批一个 C++ 进程], weight: "bold", color: purple)
#label(136, 20, [Python · 合并与校验], weight: "bold", color: purple)

#panel(3, 35, 40, 21, fill: lavender)
#label(6, 38, [#text(weight: "bold")[sample.py]])
#label(6, 45.5, [根据清单安排 #count 批])
#panel(136, 32.5, 45, 26, fill: lavender)
#label(139, 35, [按批号合并并连续编号], weight: "bold")
#label(139, 43, [核对后写出])
#label(139, 49.5, sample + ".root", size: 9pt, color: dark)

#let shown = {
  if count == 1 { ((0, 40.75),) } else if count == 2 { ((0, 32), (1, 50)) } else {
    ((0, 27), (1, 40.75), (count - 1, 57))
  }
}
#let mid = 45.5
#edge(43, mid, 50, mid)
#edge(50, shown.first().last() + 4.75, 50, shown.last().last() + 4.75)
#edge(129, shown.first().last() + 4.75, 129, shown.last().last() + 4.75)
#edge(129, mid, 136, mid)
#arrow(136, mid)
#for (i, y) in shown {
  edge(50, y + 4.75, 57, y + 4.75)
  arrow(57, y + 4.75)
  edge(122, y + 4.75, 129, y + 4.75)
  job(i, y)
}
#if count > 3 { label(87, 51.7, [⋮], size: 12pt, color: purple) }
// #edge(3, 71, 181, 71)
// #label(3, 74, [再次运行], weight: "bold", color: purple)
// #label(23, 74, [先核对成品。需要重新生成时，复用参数一致且校验通过的分片，只补跑其余分片。], size: 9pt)
