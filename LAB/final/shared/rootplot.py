"""Batch ROOT canvases styled with the course project's LHCb macro."""
from functools import cache
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import numpy as np
import ROOT


@cache
def _configure():
    ROOT.gROOT.SetBatch(True)
    style = Path(__file__).resolve().parent / "style" / "lhcbStyle.C"
    ROOT.gROOT.Macro(str(style))
    if ROOT.gStyle.GetName() != "lhcbStyle":
        raise RuntimeError(f"Failed to activate {style}")


def canvas(name, width, height):
    _configure()
    plot = ROOT.TCanvas(name, name, width, height)
    plot.SetCanvasSize(width, height)
    return plot


def histogram(name, edges, counts, xtitle="", ytitle=""):
    edges = np.ascontiguousarray(edges, dtype=np.float64)
    if len(edges) != len(counts) + 1:
        raise ValueError("A histogram needs one more edge than bin counts")
    hist = ROOT.TH1D(name, "", len(counts), edges)
    hist.SetDirectory(0)
    for index, count in enumerate(counts, start=1):
        hist.SetBinContent(index, float(count))
    hist.GetXaxis().SetTitle(xtitle)
    hist.GetYaxis().SetTitle(ytitle)
    return hist


def legend(x1, y1, x2, y2):
    key = ROOT.TLegend(x1, y1, x2, y2)
    key.SetFillStyle(0)
    key.SetBorderSize(0)
    key.SetTextFont(132)
    return key


def save(plot, path):
    """Write a PNG for preview and a vector PDF for the Typst slides."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    plot.Update()
    try:
        with TemporaryDirectory(dir=path.parent) as tmp:
            outputs = [Path(tmp) / path.with_suffix(ext).name for ext in (".png", ".pdf")]
            png, pdf = outputs
            raw_dir = Path(tmp) / "raw"
            raw_dir.mkdir()
            raw_pdf = raw_dir / "canvas.pdf"
            plot.Print(str(png))
            plot.Print(str(raw_pdf))
            # ROOT references the base PDF fonts. Embed them so TLatex symbols
            # and minus signs also survive PDF import in Typst and PowerPoint.
            subprocess.run([
                "gs", "-q", "-dBATCH", "-dNOPAUSE", "-dSAFER", "-sDEVICE=pdfwrite",
                "-dAutoRotatePages=/None", "-dUseCropBox", f"-sOutputFile={pdf}",
                "-c", "<</NeverEmbed []>> setdistillerparams", "-f", str(raw_pdf),
            ], check=True)
            for output in outputs:
                if not output.is_file() or output.stat().st_size == 0:
                    raise OSError(f"ROOT did not export {output.name}")
            for output in outputs:
                output.replace(path.parent / output.name)
    finally:
        plot.Close()
