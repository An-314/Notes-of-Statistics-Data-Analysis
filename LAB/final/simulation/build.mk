# 从已选构建目录运行。SIM_SOURCE 是本模块源码目录，目标文件均位于当前目录。
G4_CONFIG ?= geant4-config
ROOT_CONFIG ?= root-config
PKG_CONFIG ?= pkg-config

G4_LIBS := $(shell "$(G4_CONFIG)" --libs-without-gui)
G4_LIBDIR := $(patsubst -L%,%,$(firstword $(filter -L%,$(G4_LIBS))))
CPPFLAGS += -iquote"$(SIM_SOURCE)" -I"$(shell $(ROOT_CONFIG) --incdir)"
CXXFLAGS ?= -O2
dependency_flags := $(shell "$(G4_CONFIG)" --cflags-without-gui) $(shell $(ROOT_CONFIG) --cflags) $(shell $(PKG_CONFIG) --cflags yaml-cpp)
compile_flags = $(CPPFLAGS) $(dependency_flags) $(CXXFLAGS)
LDFLAGS += -Wl,--disable-new-dtags -Wl,-rpath,$(G4_LIBDIR) -Wl,--as-needed
LDLIBS += $(G4_LIBS) $(shell $(ROOT_CONFIG) --libs) $(shell $(PKG_CONFIG) --libs yaml-cpp)

# Make 对规则中的空格使用反斜杠转义；实际编译命令通过双引号传递路径。
space := $(subst ,, )
src := $(subst $(space),\$(space),$(SIM_SOURCE))
objects := main.o geometry.o detector.o actions.o readout.o

shashlik: $(objects)
	$(CXX) $(LDFLAGS) $^ $(LDLIBS) -o $@

gdml_enabled = $(filter yes,$(shell "$(G4_CONFIG)" --has-feature gdml))
sim-display-data: export_event.o geometry.o detector.o actions.o readout.o
	$(CXX) $(LDFLAGS) $^ $(LDLIBS) $(if $(gdml_enabled),$(shell $(PKG_CONFIG) --libs xerces-c)) -o $@

export_event.o: $(src)/vis/export_event.cc $(src)/build.mk
	$(CXX) $(compile_flags) $(if $(gdml_enabled),-DSHASHLIK_HAS_GDML $(shell $(PKG_CONFIG) --cflags xerces-c)) -MMD -MP -c "$<" -o "$@"

%.o: $(src)/%.cc $(src)/build.mk
	$(CXX) $(compile_flags) -MMD -MP -c "$<" -o "$@"

.PHONY: compile_flags.txt
compile_flags.txt:
	@tmp="$@.$$$$"; printf '%s\n' $(compile_flags) > "$$tmp" && mv -- "$$tmp" "$@"

-include $(objects:.o=.d) export_event.d
