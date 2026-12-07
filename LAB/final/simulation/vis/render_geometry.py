"""用 PyROOT 读取 Geant4 导出的 GDML，绘制正投影、单塔纵剖面和一个采样周期。"""
import argparse
from array import array
from dataclasses import dataclass
from itertools import product
from math import floor, log10
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

import ROOT


@dataclass(frozen=True)
class Block:
    """世界坐标下的轴对齐长方体，所有坐标和全尺寸都转换为 mm。"""

    role: str
    material: str
    low: tuple
    high: tuple

    @property
    def z_size(self):
        return self.high[2] - self.low[2]

    def center(self, axis):
        return (self.high[axis] + self.low[axis]) / 2


def read_geometry(path):
    """展开 TGeo 几何树中的每个放置副本。World 和 Tower 是容器，不着色。"""
    ROOT.TGeoManager.LockDefaultUnits(False)
    ROOT.TGeoManager.SetDefaultUnits(ROOT.TGeoManager.kRootUnits)  # cm
    ROOT.TGeoManager.LockDefaultUnits(True)
    manager = ROOT.TGeoManager.Import(str(path))
    if not manager:
        raise ValueError(f"Cannot read GDML: {path}")
    blocks, towers = [], []

    def visit(volume, center):
        for node in volume.GetNodes() or []:
            matrix = node.GetMatrix()
            if matrix.IsRotation() or matrix.IsScale():
                raise ValueError("The Shashlik section renderer requires axis-aligned boxes")
            xyz = tuple(c + 10 * matrix.GetTranslation()[i] for i, c in enumerate(center))
            child = node.GetVolume()
            shape = child.GetShape()
            if shape.ClassName() != "TGeoBBox":
                raise ValueError(f"Unexpected solid: {shape.ClassName()}")
            half = tuple(10 * d for d in (shape.GetDX(), shape.GetDY(), shape.GetDZ()))
            # Geant4 在 GDML 标识符中可附加一个地址以保证唯一性。
            role = re.sub(r"0x[0-9a-fA-F]+$", "", child.GetName())
            material = re.sub(r"0x[0-9a-fA-F]+$", "", child.GetMaterial().GetName())
            block = Block(role, material, tuple(a-b for a, b in zip(xyz, half)),
                          tuple(a+b for a, b in zip(xyz, half)))
            if role == "Tower":
                towers.append(block)
                visit(child, xyz)
            else:
                blocks.append(block)

    visit(manager.GetTopVolume(), (0., 0., 0.))
    return blocks, towers


def color(hex_code):
    return ROOT.TColor.GetColor(hex_code)


class Sheet:
    """用 ROOT 的画布坐标排版，使正投影在两个方向保持同一比例。"""

    def __init__(self):
        self.canvas = ROOT.TCanvas("detector", "Shashlik calorimeter", 1500, 850)
        self.canvas.SetCanvasSize(1500, 850)
        self.canvas.Range(0, 0, 1500, 850)
        self.canvas.SetFillColor(ROOT.kWhite)
        self.objects = []

    def text(self, x, y, value, size=23, *, bold=False, align=11, ink="#330066"):
        obj = ROOT.TLatex(x, y, value)
        obj.SetTextFont(63 if bold else 43)
        obj.SetTextSize(size)
        obj.SetTextAlign(align)
        obj.SetTextColor(color(ink))
        obj.Draw()
        self.objects.append(obj)

    def line(self, x1, y1, x2, y2, ink="#8a7a97", width=1):
        obj = ROOT.TLine(x1, y1, x2, y2)
        obj.SetLineColor(color(ink))
        obj.SetLineWidth(width)
        obj.Draw()
        self.objects.append(obj)

    def polygon(self, points, fill, outline=None):
        points = [*points, points[0]]
        obj = ROOT.TPolyLine(len(points), array("d", (x for x, y in points)),
                             array("d", (y for x, y in points)))
        obj.SetFillColor(color(fill))
        obj.Draw("f")
        self.objects.append(obj)
        if outline:
            edge = obj.Clone()
            edge.SetLineColor(color(outline))
            edge.Draw()
            self.objects.append(edge)

    def rect(self, x, y, right, top, fill):
        self.polygon([(x,y), (right,y), (right,top), (x,top)], fill)


# 每组颜色依次为朝 +x、+y、−z 的三个外表面；色差仅表示面朝向。
SCINT = ("#b382d1", "#dec5f3", "#c89bea")
METAL = ("#627080", "#abb5c1", "#8893a1")


def project(x, y, z):
    """正交相机，从上游沿 +z 看向探测器，同时看见朝 +x、+y 的两个侧面。"""
    return .65*x + .759934*z, -.34*x + .894337*y + .290816*z


def face_key(block, axis, positive):
    """相同坐标和面内边界的两个接触面在整体外观中不可见。"""
    which = block.high if positive else block.low
    return tuple(round(v, 7) for v in (which[axis], *(v for i in range(3) if i != axis
                                                      for v in (block.low[i], block.high[i]))))


def draw_solids(page, solids, screen, scint=SCINT, metal=METAL, grid_edge="#8755a3"):
    """在给定屏幕投影中绘制外表面，材质配色也供径迹叠图使用。"""
    orientations = (True, True, False)
    hidden = [{face_key(s, i, not positive) for s in solids}
              for i, positive in enumerate(orientations)]
    for s in sorted(solids, key=lambda s: (-s.center(2), s.center(0)+s.center(1))):
        palette = metal if s.role in ("Converter", "Absorber") else scint
        for axis, positive in enumerate(orientations):
            if face_key(s, axis, positive) in hidden[axis]:
                continue
            indices = [d for d in range(3) if d != axis]
            quad = []
            for u, v in ((0,0), (0,1), (1,1), (1,0)):
                p = list(s.high if positive else s.low)
                p[indices[0]] = (s.low, s.high)[u][indices[0]]
                p[indices[1]] = (s.low, s.high)[v][indices[1]]
                quad.append(screen(p))
            edge = grid_edge if s.role in ("SPD", "PS") else None
            page.polygon(quad, palette[axis], edge)


def draw_model(page, solids):
    """按实际摆放坐标绘制长方体可见面；在绘图前剔除恰好重合的内部接触面。"""
    low = tuple(min(s.low[i] for s in solids) for i in range(3))
    high = tuple(max(s.high[i] for s in solids) for i in range(3))
    beam = (0, 0, low[2] - .70 * (high[2]-low[2]))
    points = [project(*v) for v in product(*zip(low, high))] + [project(*beam)]
    xmin, ymin = map(min, zip(*points))
    xmax, ymax = map(max, zip(*points))
    scale = min(780 / (xmax-xmin), 495 / (ymax-ymin))

    def screen(xyz):
        px, py = project(*xyz)
        return 425 + scale*(px-(xmin+xmax)/2), 426 + scale*(py-(ymin+ymax)/2)

    draw_solids(page, solids, screen)
    start, tip = screen(beam), screen((0, 0, low[2]))
    arrow = ROOT.TArrow(*start, *tip, .014, "|>")
    arrow.SetLineColor(color("#330066"))
    arrow.SetFillColor(color("#330066"))
    arrow.SetLineWidth(3)
    arrow.Draw()
    page.objects.append(arrow)
    page.text(start[0]-4, start[1]-19, "beam  +z", 22, bold=True)
    return [b-a for a,b in zip(low,high)]


def section(page, blocks, y, height):
    """按世界 z 坐标绘制穿过同一横向格中心的剖面，空隙保留为空白。"""
    x, right = 860, 1440
    start, end = min(s.low[2] for s in blocks), max(s.high[2] for s in blocks)

    def coord(z):
        return x + (right-x)*(z-start)/(end-start)

    for s in blocks:
        fill = METAL[2] if s.role in ("Converter", "Absorber") else SCINT[2]
        page.rect(coord(s.low[2]), y, coord(s.high[2]), y+height, fill)
    return coord


def render(path, destination, with_png=False):
    """生成一张默认模型全图及同轴的两个放大剖面。"""
    ROOT.gROOT.SetBatch(True)
    solids, towers = read_geometry(path)
    tower = min(towers, key=lambda s: s.center(0)**2 + s.center(1)**2)
    hit = sorted((s for s in solids if all(s.low[i] < tower.center(i) < s.high[i]
                                           for i in (0,1))), key=lambda s:s.low[2])
    before = [s for s in hit if s.role in ("SPD", "Converter", "PS")]
    layers = [s for s in hit if s.role in ("Absorber", "EcalScint")]
    if [s.role for s in before] != ["SPD", "Converter", "PS"] or not layers:
        raise ValueError("Expected SPD, Converter, PS and an alternating sampling stack")

    page = Sheet()
    page.text(56, 777, "Shashlik sampling calorimeter", 48, bold=True)
    dims = draw_model(page, solids)
    page.text(58, 131, f"{dims[0]:g} #times {dims[1]:g} mm face   /   {dims[2]:g} mm along the beam", 27, bold=True)
    page.text(58, 90, f"{len(towers)} towers   /   {len(layers)//2} sampling periods per tower", 24)
    page.line(820, 102, 820, 678, "#ded3e5")

    page.text(860, 650, "Through one tower", 31, bold=True)
    page.text(860, 610, "Full detector along z", 22)
    transform = section(page, hit, 537, 46)
    start, end = hit[0].low[2], hit[-1].high[2]
    # 依据总长给均匀的世界坐标刻度选择量级。
    target = (end-start)/5
    decade = 10**floor(log10(target))
    step = min((s*decade for s in (1,2,5,10)),key=lambda s:abs(s-target))
    tick = (start//step + 1) * step
    while tick < end:
        x = transform(tick)
        page.line(x, 527, x, 536)
        page.text(x, 503, f"{tick:g}", 20, align=21)
        tick += step
    page.text(1440, 475, "world z [mm]", 19, align=31, ink="#594963")

    page.text(860, 409, "Upstream planes", 27, bold=True)
    map_front = section(page, before, 336, 46)
    for s in before:
        page.text(map_front(s.center(2)), 351, s.role, 20, align=21, bold=True, ink="#1e002d")
        page.text(map_front(s.center(2)), 308, f"{s.z_size:g} mm", 20, align=21)
    for a, b in zip(before, before[1:]):
        gap = b.low[2] - a.high[2]
        if map_front(b.low[2]) - map_front(a.high[2]) > 69:
            x = map_front((b.low[2] + a.high[2])/2)
            page.text(x, 351, "gap", 18, align=21, ink="#594963")
            page.text(x, 308, f"{gap:g} mm", 18, align=21, ink="#594963")

    period = layers[:2]
    page.text(860, 240, "One ECAL sampling period", 27, bold=True)
    map_layer = section(page, period, 166, 46)
    for s, name in zip(period, ("Absorber", "Scintillator")):
        page.text(map_layer(s.center(2)), 181, name, 20, align=21, bold=True, ink="#1e002d")
        page.text(map_layer(s.center(2)), 138, f"{s.z_size:g} mm", 20, align=21)

    for x, group, fill in ((58, period[1], SCINT[2]), (325, period[0], METAL[2])):
        page.rect(x, 32, x+19, 51, fill)
        label = group.material.removeprefix("G4_").replace("_"," ").capitalize()
        page.text(x+28, 33, "Lead (Pb)" if label == "Pb" else label, 21)
    save_figure(page, destination, with_png)


def save_figure(page, destination, with_png=False):
    """保存 ROOT 画布，校正矢量 PDF 纸幅，按需从同一页生成 PNG 预览。"""
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.suffix.lower() == ".pdf":
        # ROOT 将画布放到旋转的纸张上；按其 CropBox 导出，使 Typst 使用画布比例，并嵌入字体。
        with TemporaryDirectory(dir=destination.parent) as tmp:
            raw = Path(tmp) / "canvas.pdf"
            output = Path(tmp) / "figure.pdf"
            page.canvas.Print(str(raw))
            subprocess.run([
                "gs", "-q", "-dBATCH", "-dNOPAUSE", "-dSAFER", "-sDEVICE=pdfwrite",
                "-dAutoRotatePages=/None", "-dUseCropBox", f"-sOutputFile={output}",
                "-c", "<</NeverEmbed []>> setdistillerparams", "-f", str(raw),
            ], check=True)
            output.replace(destination)
        if with_png:
            subprocess.run(["pdftoppm", "-png", "-singlefile", "-scale-to", "1500",
                            str(destination), str(destination.with_suffix(""))], check=True)
    else:
        page.canvas.Print(str(destination))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gdml", type=Path, help="Geant4 导出的完整 GDML")
    parser.add_argument("output", type=Path, help="输出文件（PNG 或 PDF）")
    parser.add_argument("--with-png", action="store_true", help="同时从 PDF 生成同名 PNG 预览")
    args = parser.parse_args()
    render(args.gdml, args.output, args.with_png)
