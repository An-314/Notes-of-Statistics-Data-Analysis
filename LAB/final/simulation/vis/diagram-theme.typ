// 三张模拟模块示意图采用答辩稿的字体和紫色系。
#let fonts = ("MiSans", "Noto Sans CJK SC")
#let ink = rgb("#1e002d")
#let dark = rgb("#330066")
#let purple = rgb("#660099")
#let lavender = rgb("#eee4f4")
#let light = rgb("#fafaff")
#let gray = rgb("#655471")
#let muted = rgb("#513f60")

// Make 把所选 YAML 传给 Typst，直接编辑/编译单图时读取模块默认配置。
#let run-config() = if "run-yaml" in sys.inputs {
  yaml(bytes(sys.inputs.at("run-yaml")))
} else {
  yaml("../config/run.yaml")
}
