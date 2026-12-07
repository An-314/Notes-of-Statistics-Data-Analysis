"""把一个 Geant4 事例的实际径迹与同一探测器的 GDML 正投影叠画。"""
import argparse
from itertools import product
from pathlib import Path

import numpy as np
import ROOT

from render_geometry import Sheet, color, draw_solids, project, read_geometry, save_figure


# 浅色几何作为底图。径迹覆盖底图以显示材料内部的簇射。
SCINT = ("#caaadf", "#e7d8f0", "#dac2e8")
METAL = ("#a3acba", "#d0d5de", "#bbc2cd")
TRACK_COLORS = {22: "#12865d", 11: "#c94f45", -11: "#486eb5"}
OTHER = "#5c5064"
INCIDENT = "#005b43"
PARTICLES = {22: "#gamma", 11: "e^{-}", -11: "e^{+}", 111: "#pi^{0}", 211: "#pi^{+}"}


def clip(points, low, high):
    """将真实折线裁到三维显示框；穿出后再进入要分段绘制。"""
    if len(points) < 2:
        return
    if ((points >= low) & (points <= high)).all():
        yield points
        return

    section = []
    for start, end in zip(points, points[1:]):
        direction = end - start
        moving = direction != 0
        if ((~moving) & ((start < low) | (start > high))).any():
            continue
        t_low = (low[moving] - start[moving]) / direction[moving]
        t_high = (high[moving] - start[moving]) / direction[moving]
        enter = np.minimum(t_low, t_high).max(initial=0.)
        leave = np.maximum(t_low, t_high).min(initial=1.)
        if leave <= enter:
            continue
        if not section:
            section.append(start + enter * direction)
        section.append(start + leave * direction)
        if leave < 1. or (end == low).any() or (end == high).any():
            yield np.asarray(section)
            section = []
    if section:
        yield np.asarray(section)


def front_hit(points, front_z):
    """从实际步端点内插径迹首次沿 +z 到达 SPD 入射面时的坐标。"""
    crossing = np.flatnonzero((points[:-1, 2] <= front_z) & (points[1:, 2] >= front_z)
                              & (points[1:, 2] > points[:-1, 2]))
    if crossing.size:
        i = crossing[0]
        step = points[i + 1] - points[i]
        return points[i] + ((front_z - points[i, 2]) / step[2]) * step
    return None


def camera(low, high):
    """用和整机图相同的相机角度，把显示框和探测器按统一的 mm 比例投影。"""
    corners = np.array([project(*p) for p in product(*zip(low, high))])
    lower, upper = corners.min(axis=0), corners.max(axis=0)
    scale = min(1000 / (upper[0] - lower[0]), 665 / (upper[1] - lower[1]))
    origin = np.array([552., 412.]) - scale * (upper + lower) / 2

    def screen(point):
        x, y = project(*point)
        return origin[0] + scale*x, origin[1] + scale*y

    return screen


def draw_polyline(page, coords, ink, width):
    """以 ROOT 矢量折线保留 Geant4 给出的步端点。"""
    px, py = (np.ascontiguousarray(arr, dtype='d') for arr in coords)
    line = ROOT.TPolyLine(len(px), px, py)
    line.SetLineColor(color(ink))
    line.SetLineWidth(width)
    line.Draw()
    page.objects.append(line)


def entrance_view(page, low, high, side, hits):
    """从上游正看实际 SPD 格与入射粒子的交点，交点编号按初始动量从高至低。"""
    left, bottom, size = 1134, 226, 264
    purple = "#330066"
    page.text(1120, 540, "At the SPD entrance", 29, bold=True)
    page.text(1120, 513, "Beam view", 21, ink="#65596c")
    for i in range(side + 1):
        v = size*i / side
        page.line(left+v, bottom, left+v, bottom+size, "#d7cadf")
        page.line(left, bottom+v, left+size, bottom+v, "#d7cadf")
    page.text(left+size+8, bottom, "x", 21, ink=purple)
    page.text(left-10, bottom+size+5, "y", 21, ink=purple)
    for index, (p0, pos, pdg) in enumerate(hits, start=1):
        x = left + size*(pos[0]-low[0])/(high[0]-low[0])
        y = bottom + size*(pos[1]-low[1])/(high[1]-low[1])
        spot = ROOT.TMarker(x, y, 20)
        spot.SetMarkerSize(1.45)
        spot.SetMarkerColor(color(INCIDENT))
        spot.Draw()
        page.objects.append(spot)
        label = f"{PARTICLES.get(pdg, str(pdg))}_{{{index}}}" if len(hits) > 1 else PARTICLES.get(pdg, str(pdg))
        page.text(x+10, y+5, label, 21, bold=True, ink=INCIDENT)
        energy = f"{p0/1000:.2f} GeV" if pdg == 22 else f"p = {p0/1000:.2f} GeV/c"
        page.text(1120, 175-(index-1)*34, label+"   "+energy, 23, ink=INCIDENT)
    if not hits:
        page.text(1120, 173, "No incident track in acceptance", 18)


def render(gdml, event_path, destination, min_momentum):
    """绘制和记录输入相同的单事例，动量筛选只作用于显示。"""
    ROOT.gROOT.SetBatch(True)
    ROOT.gStyle.SetLineScalePS(1.2)
    blocks, towers = read_geometry(gdml)
    low = np.min([s.low for s in blocks], axis=0)
    high = np.max([s.high for s in blocks], axis=0)
    # 保留探测器外约一个读出格的空间，显示射入和泄漏的真实径迹。
    margin = towers[0].high[0] - towers[0].low[0]
    roi_low, roi_high = low - margin, high + margin
    screen = camera(roi_low, roi_high)

    with ROOT.TFile.Open(str(event_path)) as src:
        beam, tracks, geom = (src.Get(k) for k in ("beam", "tracks", "geometry"))
        if not beam or not tracks or not geom or beam.GetEntries() != 1:
            raise ValueError("Expected a single Geant4 event with beam, tracks and geometry trees")
        beam.GetEntry(0)
        geom.GetEntry(0)
        side = int(geom.cells_per_side)
        depth = [b for b in blocks if b.role == "EcalScint"]
        if (len(towers) != side**2 or len(depth) != side**2 * int(geom.ecal_layers)
                or not np.isclose(high[2] - low[2], geom.length_mm)
                or not np.isclose(low[2], geom.spd_front_mm)
                or not np.isclose(high[0]-low[0], side*geom.pitch_mm)):
            raise ValueError("GDML dimensions do not match the trajectory file")

        page = Sheet()
        draw_solids(page, blocks, screen, SCINT, METAL, "#ad95ba")
        incident, hits = [], []
        others = False
        for track in tracks:
            pdg, p0 = int(track.pdg), float(track.p0_MeV)
            if p0 < min_momentum:
                continue
            points = np.column_stack((np.asarray(track.x_mm), np.asarray(track.y_mm), np.asarray(track.z_mm)))
            is_incident = track.parent == 0 or (beam.pdg == 111 and track.parent == 1 and pdg == 22)
            if is_incident:
                pos = front_hit(points, low[2])
                if pos is not None and (pos[:2] >= low[:2]).all() and (pos[:2] <= high[:2]).all():
                    hits.append((p0, pos, pdg))
            for segment in clip(points, roi_low, roi_high):
                if is_incident:
                    incident.append(screen(segment.T))
                else:
                    draw_polyline(page, screen(segment.T), TRACK_COLORS.get(pdg, OTHER), 1)
                    others |= pdg not in TRACK_COLORS
        for coords in incident:
            draw_polyline(page, coords, INCIDENT, 3)

        page.text(54, 782, f"{beam.kinetic_GeV:g} GeV {PARTICLES.get(int(beam.pdg), str(beam.pdg))} in the Shashlik calorimeter", 45, bold=True)
        page.line(1072, 94, 1072, 696, "#ded3e5")
        page.text(1120, 676, "Projected tracks", 29, bold=True)
        for i, (pdg, label) in enumerate(((22, "#gamma"), (11, "e^{-}"), (-11, "e^{+}"))):
            x = 1120+i*101
            page.line(x, 636, x+28, 636, TRACK_COLORS[pdg], 3)
            page.text(x+36, 628, label, 23)
        if others:
            page.line(1120, 599, 1148, 599, OTHER, 2)
            page.text(1154, 591, "other", 20)
        entrance_view(page, low, high, side, sorted(hits, key=lambda h: -h[0]))
        save_figure(page, destination, with_png=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gdml", type=Path)
    parser.add_argument("tracks", type=Path)
    parser.add_argument("output", type=Path, help="输出 PDF，同时生成同名 PNG")
    parser.add_argument("--min-momentum", type=float, default=0., help="仅显示初始动量不低于该值的径迹（MeV/c）")
    args = parser.parse_args()
    if args.output.suffix.lower() != ".pdf" or not np.isfinite(args.min_momentum) or args.min_momentum < 0:
        parser.error("Expected a .pdf output and a finite, nonnegative momentum threshold")
    render(args.gdml, args.tracks, args.output, args.min_momentum)
