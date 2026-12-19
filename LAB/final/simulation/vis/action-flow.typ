// 从 simulation/ 编译：typst compile --root . vis/action-flow.typ figures/action-flow.pdf
#import "diagram-theme.typ": *
#set document(title: "一次事例中的输运与读出")
#set page(width: 278mm, height: 156mm, margin: 0mm, fill: white)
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

// 左列按事例组织径迹，右列展开 Scoring 对一步的读出分支。尺寸及连线坐标单位为 mm。
#let left = 8
#let left-w = 96
#let right = 137
#let right-w = 104
#let height = 15
#let node(x, y, w, style, name, detail) = at(x, y, block(
  width: w * 1mm, height: height * 1mm, radius: 1.8mm, ..style,
  align(center + horizon, stack(dir: ttb, spacing: 1.2mm,
    text(size: 13pt, fill: dark, weight: "semibold", name),
    text(size: 10.8pt, detail),
  )),
))
#let legend(style, title) = [
  #box(width: 3.8mm, height: 3.8mm, radius: 0.55mm, baseline: 0.4mm, ..style)
  #h(1mm)#title
]
#let branch(x, y, s) = at(x, y, text(fill: muted, size: 10pt, s))
#let heading(x, title) = at(x, 16, text(fill: dark, size: 12pt, weight: "semibold", title))
#let down(x, y1, y2) = arrow((x, y1 + height), (x, y2 - 0.4))

#at(8, 4, text(size: 17pt, weight: "bold", fill: dark, [一次事例中的输运与读出]))
#at(188, 5, legend(user, [本实验的动作]))
#at(231, 5, legend(kernel, [Geant4 内核]))
#heading(left, [事例与径迹循环])
#heading(right, [每一步的数据读出 · Scoring::UserSteppingAction()])

#let primary = 25
#let begin = 47
#let track = 74
#let end = 124
#let step = 25
#let deposit = 47
#let locate = 69
#let dispatch = 91
#let case-height = 28
#let resume = 125
#let lmid = left + left-w / 2
#let rmid = right + right-w / 2
#let edge = right + right-w
#let half = height / 2

#down(lmid, primary, begin)
#down(lmid, begin, track)
#down(lmid, track, end)
#branch(lmid + 2, 104, [径迹栈已空])
#arrow((left + left-w, track + 4.5), (121, track + 4.5),
       (121, step + half), (right - 0.4, step + half))
#branch(106.0, track - 1.4, [取到径迹])

#down(rmid, step, deposit)
#down(rmid, deposit, locate)
#branch(rmid + 2, deposit + height + 0.7, [ΔE > 0])
#down(rmid, locate, dispatch)
#branch(rmid + 2, locate + height + 0.7, [有读出通道])
#arrow((rmid, dispatch + case-height), (rmid, resume - 0.4))

// 两个 return 跳过通道累计，均回到本步完成；右边的外环再进入下一步。
#let skip = 259
#arrow((edge, deposit + half), (skip, deposit + half), (skip, resume + 4),
       (edge + 0.4, resume + 4))
#at(0, 0, line(start: point((edge, locate + half)), end: point((skip, locate + half)),
                stroke: 1.25pt + gray))
#branch(edge + 1, deposit + 1.8, [ΔE ≤ 0])
#branch(edge + 1, locate + 1.8, [none])
#branch(edge + 1.5, 96, [跳过\ 累计])
#arrow((edge, resume + 10.5), (273, resume + 10.5), (273, step + half),
       (edge + 0.4, step + half))
#branch(260.1, 86, [继续\ 下一步])
#arrow((right, resume + half), (113, resume + half), (113, track + 11.5),
       (left + left-w + 0.4, track + 11.5))
#branch(115, 104, [本条径迹\ 已结束])

#node(left, primary, left-w, user, [Primary · GeneratePrimaries], [按束流参数生成初级顶点，保存入射方向])
#node(left, begin, left-w, user, [Events · BeginOfEventAction], [清零本事例逐格沉积，保留入射真值])
#node(left, track, left-w, kernel, [取下一条待跟踪径迹], [从径迹栈取出初级或次级粒子])
#node(left, end, left-w, user, [Events · EndOfEventAction], [记录事例号，ROOT 树填一行])

#node(right, step, right-w, kernel, [Geant4 输运一步], [生成本步记录 G4Step，传给 Scoring])
#node(right, deposit, right-w, user, [读取本步总沉积 ΔE], [`step->GetTotalEnergyDeposit() / MeV`])
#node(right, locate, right-w, user, [定位读出格 · Detector::identify], [按步起点所在体积，取通道 channel 和格号 i])

// 每个 case 向当前事例缓冲区写入，ECAL 还记录纵向加权和。
#at(right, dispatch, block(width: right-w * 1mm, height: case-height * 1mm,
  radius: 1.8mm, ..user, align(center + horizon, stack(dir: ttb, spacing: 2mm,
    text(size: 13pt, weight: "semibold", fill: dark, [switch (hit.channel)]),
    grid(columns: (12mm, auto), column-gutter: 2.5mm, row-gutter: 1.5mm,
      align: start + horizon,
      strong[SPD], [spd\[i\] += ΔE],
      strong[PS], [ps\[i\] += ΔE],
      strong[ECAL], [ecal\[i\] += ΔE，ecz\[i\] += ΔE × $z_"mid"$],
    ),
  )),
))
#node(right, resume, right-w, kernel, [返回 Geant4], [根据径迹状态继续下一步或取下一条径迹])
#at(8, 147, text(size: 10.5pt, fill: muted,
  [$i$ 为横向格号。$z_"mid" = (z_"pre" + z_"post")/2$ 取步起点与终点的全局纵坐标平均值，单位 mm。]))
