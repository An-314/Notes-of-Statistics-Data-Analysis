# 顶层只调度阶段。各阶段自己的 Makefile、配置和输入文件决定运行内容。
.DEFAULT_GOAL := help
.PHONY: help all analyze-existing simulate build verify editor smoke env diagrams simulation-figures \
        reconstruct calibrate apply-calibration resolution analyze pid pi0 slides

# 在子目录运行前，将用户从当前目录传入的路径转为绝对路径。
# 未传的选项交给该阶段自己的配置；make -j 的作业服务器仍传给子 Make。
MAKEOVERRIDES :=
unexport CONFIG
absolute_path = $(if $(filter /%,$(1)),$(1),$(CURDIR)/$(1))
path_options = $(foreach opt,$(1),$(if $($(opt)),$(opt)="$(call absolute_path,$($(opt)))"))
config_option = $(if $(1),CONFIG="$(call absolute_path,$(1))")

pipeline := $(filter all analyze-existing,$(MAKECMDGOALS))
simulation = $(MAKE) -C simulation $(call config_option,$(or $(SIM_CONFIG),$(CONFIG))) $(call path_options,OUT DATA PARTS BUILD_DIR)
reconstruction = $(MAKE) -C reconstruction $(call config_option,$(or $(RECO_CONFIG),$(if $(pipeline),,$(CONFIG)))) $(call path_options,OUT DATA RECO CALIBRATION RESULTS FIGURES)
analysis = $(MAKE) -C analysis $(call config_option,$(or $(ANALYSIS_CONFIG),$(if $(pipeline),,$(CONFIG)))) $(call path_options,OUT RECO RESULTS FIGURES)
defense = $(MAKE) -C defense $(call config_option,$(or $(SLIDES_CONFIG),$(CONFIG)))

help:
	@printf '%s\n' '独立运行：在 simulation/、reconstruction/ 或 analysis/ 目录中执行 make。' \
	  '从这里运行一个阶段：make simulate、make reconstruct、make analyze 或 make slides。' \
	  'make all 依次运行模拟、重建和分析。make analyze-existing 从已有模拟数据开始。' \
	  'make diagrams 编译流程图，make simulation-figures 重绘模拟插图。'

simulate build verify editor smoke env:
	+$(simulation) $@

diagrams:
	+$(simulation) diagrams
	+$(defense) diagrams $(call path_options,FIGURES)

simulation-figures:
	+$(simulation) figures

reconstruct calibrate apply-calibration resolution:
	+$(reconstruction) $@

analyze pid pi0:
	+$(analysis) $@

slides:
	+$(defense) slides

all:
	+$(simulation) simulate
	+$(reconstruction) reconstruct
	+$(analysis) analyze

analyze-existing:
	+$(reconstruction) reconstruct
	+$(analysis) analyze
