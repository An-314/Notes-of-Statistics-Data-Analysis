.DEFAULT_GOAL := analyze
PYTHON ?= python3
CONFIG ?= config/run.yaml
goals := $(or $(MAKECMDGOALS),analyze)
jobs := $(sort $(subst analyze,pid pi0,$(goals)))
ifneq ($(word 2,$(filter pid pi0,$(jobs))),)
check_outputs := --check-both
endif

export PYTHONPATH := $(abspath ..)$(if $(PYTHONPATH),:$(PYTHONPATH))
export PYTHONDONTWRITEBYTECODE := 1
export OPENBLAS_NUM_THREADS := 1
export OMP_NUM_THREADS := 1

.PHONY: analyze pid pi0
analyze: pid pi0
pid pi0:
	$(PYTHON) -m analysis.run $@ "$(CONFIG)" $(check_outputs) $(if $(OUT),--run-dir "$(OUT)") \
	  $(if $(RECO),--inputs "$(RECO)") $(if $(RESULTS),--results "$(RESULTS)") $(if $(FIGURES),--figures "$(FIGURES)")
