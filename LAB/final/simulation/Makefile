# 从本目录执行 make，通过此模块的配置产生所有原始 ROOT 样本。
.DEFAULT_GOAL := simulate
CONFIG ?= config/run.yaml
PYTHON ?= python3
export PYTHONPATH := $(abspath ..)$(if $(PYTHONPATH),:$(PYTHONPATH))
BUILD_DIR ?= $(shell $(PYTHON) tools/config.py "$(CONFIG)" --build-dir)
export SIM_SOURCE := $(CURDIR)

# 非登录终端可能没有读取 Geant4 软件包的环境设置。让子 Make 和输运进程
# 继承同一套工具路径和物理数据路径；已激活的 Geant4 安装优先。
G4_CONFIG ?= geant4-config
G4_PROFILE ?= /etc/profile.d/Geant4.sh
export G4_CONFIG
ifeq ($(shell command -v "$(G4_CONFIG)" 2>/dev/null),)
geant4_env = if test -r "$(G4_PROFILE)"; then . "$(G4_PROFILE)"; fi; \
             command -v "$(G4_CONFIG)" >/dev/null || { \
               echo "找不到 $(G4_CONFIG)。请加载 Geant4 的环境，或通过 G4_CONFIG 指定其完整路径。" >&2; exit 1; };
endif

# 平时全部目录取自 run.yaml，旧调用可显式指定覆盖值。
args = --config "$(CONFIG)" $(if $(OUT),--run-dir "$(OUT)") $(if $(DATA),--output-dir "$(DATA)") $(if $(PARTS),--parts-dir "$(PARTS)") \
       $(if $(EVENTS),--events "$(EVENTS)") $(if $(CHUNK_SIZE),--chunk-size "$(CHUNK_SIZE)")
# Make 的 -jN 对应同时运行的独立 Geant4 进程数。
jobs = $(or $(patsubst -j%,%,$(filter -j%,$(MAKEFLAGS))),1)

.PHONY: all simulate build editor verify smoke env geometry render shower build-display-data
all: simulate
simulate: build
	@$(geant4_env) $(PYTHON) tools/sample.py simulate $(args) --binary "$(BUILD_DIR)/shashlik" --jobs "$(jobs)"

build: program := shashlik
build-display-data: program := sim-display-data
# 两个可执行文件共用同一组目标文件；组合运行时由生产构建先生成它们。
build-display-data: $(if $(filter all simulate build smoke,$(MAKECMDGOALS)),build)
build build-display-data:
	+@$(geant4_env) test -n "$(BUILD_DIR)" && mkdir -p "$(BUILD_DIR)" && $(MAKE) -C "$(BUILD_DIR)" -f "$(CURDIR)/build.mk" $(program)

geometry_yaml = $(shell $(PYTHON) tools/config.py "$(CONFIG)" --geometry-file)
GDML_FILE ?= $(shell $(PYTHON) tools/config.py "$(CONFIG)" --gdml-file)
RENDER_PDF ?= $(shell $(PYTHON) tools/config.py "$(CONFIG)" --model-pdf)
SHOWER_PDF ?= $(shell $(PYTHON) tools/config.py "$(CONFIG)" --shower-pdf)

geometry: build-display-data
	@$(geant4_env) "$(BUILD_DIR)/sim-display-data" geometry "$(geometry_yaml)" "$(GDML_FILE)"

render: geometry
	$(PYTHON) vis/render_geometry.py "$(GDML_FILE)" "$(RENDER_PDF)" --with-png

# 单事例的径迹文件只用于本次绘图；独立临时目录支持并行和重复运行。
shower: geometry
	@$(geant4_env) set -eu; work=$$(mktemp -d); trap 'rm -rf -- "$$work"' EXIT; \
	  $(PYTHON) tools/sample.py tracks --config "$(CONFIG)" --binary "$(BUILD_DIR)/sim-display-data" \
	    $(if $(SAMPLE),--sample "$(SAMPLE)") --track-file "$$work/tracks.root"; \
	  $(PYTHON) vis/render_shower.py "$(GDML_FILE)" "$$work/tracks.root" "$(SHOWER_PDF)"

# 单独 verify 只读现有文件；与 simulate 一起请求时，等样本发布后再核对。
verify: $(if $(filter all simulate,$(MAKECMDGOALS)),simulate)
	$(PYTHON) tools/sample.py verify $(args)

# 只给 clangd 提供本机编译参数，不进行输运。
editor:
	+@$(geant4_env) mkdir -p .cache/clangd && $(MAKE) -C .cache/clangd -f "$(CURDIR)/build.mk" compile_flags.txt

# 在临时目录快速运行清单中的每类束流；可用 OUT 指定保留结果的位置。
smoke: build
	@$(geant4_env) $(PYTHON) tools/sample.py smoke --config "$(CONFIG)" $(if $(OUT),--run-dir "$(OUT)") --binary "$(BUILD_DIR)/shashlik" --jobs "$(jobs)"

env:
	@$(geant4_env) "$(G4_CONFIG)" --version && "$(G4_CONFIG)" --check-datasets
	@root-config --version
	@pkg-config --modversion yaml-cpp
	@$(PYTHON) -c "import ROOT, yaml; print('PyROOT', ROOT.gROOT.GetVersion(), '| PyYAML', yaml.__version__)"
