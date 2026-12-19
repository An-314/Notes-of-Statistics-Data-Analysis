# 在本目录运行 make 完成光子刻度、逐事例重建和分辨率测量。
.DEFAULT_GOAL := reconstruct
PYTHON ?= python3
CONFIG ?= config/run.yaml
# 父目录含 reconstruction 和 shared，供 python -m 从本目录导入。
export PYTHONPATH := $(abspath ..)$(if $(PYTHONPATH),:$(PYTHONPATH))
export PYTHONDONTWRITEBYTECODE := 1
export OPENBLAS_NUM_THREADS := 1
export OMP_NUM_THREADS := 1
export OUT DATA RECO CALIBRATION RESULTS FIGURES

.PHONY: reconstruct calibrate apply-calibration resolution
# $@ 是请求的目标名，run.py 据此选择完整流程或其中一步。
reconstruct calibrate apply-calibration resolution:
	$(PYTHON) -m reconstruction.run $@ --config "$(CONFIG)"
