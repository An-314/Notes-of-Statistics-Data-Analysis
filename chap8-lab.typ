#import "@preview/scripst:1.1.2": *

#pagebreak(weak: true)
#show figure: set block(breakable: true)

= 粒子物理模拟（四）

// 第九讲 lecture_9_Simulation4_v3.pdf，第1—3页。
几何、材料、物理列表与初级粒子定义了模拟的输入。接下来需要在合适的时刻读取输运信息，把每一步的结果整理成事例级观测量，并保存到ROOT文件中。

本章内容
- Run、Event、Track、Step的层次与用户动作类。
- 从`G4Step`读取粒子、位置、能量沉积和过程信息。
- 通过“清零、累加、填充”形成每个事例的一行数据。
- 使用`G4AnalysisManager`定义直方图和ntuple。
- 使用敏感探测器组织Hit与HitsCollection。
- 可视化、调试与桶形CsI量能器作业。

#figure(
  image("pic/chap7-lab/framework.png", width: 90%),
  caption: [Geant4应用的输入、输运框架与用户控制。本章着重于运行时介入和输出。],
)

== 从输出需求确定数据结构

// 第4页。
#block(breakable: false)[
  #exercise(subname: [采样量能器的事例级输出])[
    一个采样型量能器接收1000个事例，每个事例从粒子枪打入一个100 GeV电子。记录每个事例在吸收体Abso中的总沉积能量和总路程，设计对应的ROOT存储结构。
  ]
]
#newpara()

先确定统计单位。一个事例可以包含许多初级粒子、次级粒子和Step。题目要求的两个量为
$
  E_("abs")^(e) = sum_(s in op("Abso")(e)) E_("dep",s), quad
  L_("abs")^(e) = sum_(s in op("Abso")(e)) ell_s
$
求和涵盖该事例所有粒子在Abso中的步，包括级联产生的次级粒子。这里的总路程按题意累加全部粒子的步长。B4示例常用的带电粒子总路程另有电荷筛选，使用时需要明确口径。

ntuple可采用每个事例一行，包含`eventID`、`Eabs_GeV`和`Labs_cm`三个分支。若还研究Gap中的响应，可增加`Egap_GeV`和`Lgap_cm`。零沉积、零路程的事例也保留一行，因此完整运行1000个未中止的事例会得到1000行。

#figure(
  image("pic/chap8-lab/calorimeter-task.png", width: 74%),
  caption: [采样量能器的层状几何。输出前先明确按Step、Track、单元还是Event组织数据。],
)

== 运行层次与用户动作

=== Run、Event、Track与Step

// 第5页。
Geant4沿用了加速器实验的组织方式。

#figure(three-line-table[
  | 层次 | 含义 | 模拟中的组织方式 |
  | --- | --- | --- |
  | Run | 同一探测器条件下的一批事例 | 一次`BeamOn()`通常启动一个Run |
  | Event | 一次事例的输入与响应 | 包含初级顶点、初级粒子及产生的输出 |
  | Track | 一个粒子的跟踪过程 | 当前状态随Step更新，可产生次级Track |
  | Step | 径迹上的一步输运 | 受物理过程、几何边界及用户限制等共同约束 |
])

加速器实验可以把Run联系到一段运行时间，把Event联系到一次触发或相互作用。暗物质、中微子等实验可能没有打开束流的过程，延迟信号和本底也可能在时间上交叠。Geant4中的Run可理解为固定条件下的模拟批次，Event则由应用规定其物理输入和时间组织。

一个Step可以终止于物理相互作用，也可以终止于几何边界或步长限制。沿步能损、多重散射等还会在这一步内同时起作用。

=== Geant4的状态机

// 第6页。
`G4ApplicationState`描述应用当前处于哪个阶段。命令能否执行与当前状态有关。

#figure(three-line-table[
  | 状态 | 含义 |
  | --- | --- |
  | `G4State_PreInit` | 准备用户初始化对象与配置 |
  | `G4State_Init` | 初始化材料、几何、物理过程及阈值等 |
  | `G4State_Idle` | 已就绪，等待命令 |
  | `G4State_GeomClosed` | 运行期间几何已关闭，准备或结束事例 |
  | `G4State_EventProc` | 正在处理事例 |
  | `G4State_Quit` | 正常退出 |
  | `G4State_Abort` | 异常终止 |
])

典型流程为准备、初始化、进入Idle，再由`/run/beamOn`进入事例循环。一次Run内保持几何、敏感探测器和物理配置固定。需要修改时应回到允许修改的状态，并按相应接口重新初始化。

#figure(image("pic/chap8-lab/state-machine.png", width: 54%), caption: [从准备、就绪到事例循环的状态转换。])

=== 主程序与ActionInitialization

// 第7—9页。
B1主程序先建立运行管理器，再注册探测器、物理列表和用户动作初始化对象。

```cpp
#include "ActionInitialization.hh"
#include "DetectorConstruction.hh"
#include "G4RunManagerFactory.hh"
#include "QBBC.hh"

auto runManager = G4RunManagerFactory::CreateRunManager(
    G4RunManagerType::Default);
runManager->SetUserInitialization(new DetectorConstruction());
runManager->SetUserInitialization(new QBBC());
runManager->SetUserInitialization(new ActionInitialization());
```
#newpara()

这些调用完成对象注册。几何和物理过程的实际初始化由`Initialize()`或`/run/initialize`触发。交互界面、可视化初始化和批处理宏的执行方式与前章B1主程序一致。

用户的`ActionInitialization`继承`G4VUserActionInitialization`，实现`Build() const`。下面沿用B1的对象传递关系。

```cpp
void ActionInitialization::Build() const
{
    SetUserAction(new PrimaryGeneratorAction());

    auto runAction = new RunAction();
    SetUserAction(runAction);

    auto eventAction = new EventAction(runAction);
    SetUserAction(eventAction);
    SetUserAction(new SteppingAction(eventAction));
}
```

构造函数参数需要与所采用的应用类一致。后面的量能器教学示例另外把探测器指针传给`SteppingAction`，用于判断当前Step属于Abso还是Gap。

=== 管理器与动作类的对应

// 第10—11页。
`G4RunManager`负责Run，`G4EventManager`负责Event，`G4TrackingManager`负责Track，`G4SteppingManager`负责Step。用户通过动作类在对应层次读取信息或执行自己的处理。

#figure(image("pic/chap8-lab/manager-hierarchy.png", width: 80%), caption: [Run、Event、Track、Step及其管理器的层次。])

#figure(
  image("pic/chap8-lab/user-actions.png", width: 82%),
  caption: [运行管理器与用户动作类的对应。初级粒子产生动作提供事例输入，其他动作在运行的相应阶段介入。],
)

#figure(three-line-table[
  | 用户动作类 | 主要接口 | 常见工作 |
  | --- | --- | --- |
  | `G4UserRunAction` | `BeginOfRunAction`、`EndOfRunAction` | 打开输出、运行汇总、写入文件 |
  | `G4UserEventAction` | `BeginOfEventAction`、`EndOfEventAction` | 清零、汇总并填充事例数据 |
  | `G4UserStackingAction` | `ClassifyNewTrack`、`NewStage`、`PrepareNewEvent` | 管理径迹优先级与堆栈 |
  | `G4UserTrackingAction` | `PreUserTrackingAction`、`PostUserTrackingAction` | 记录或选择跟踪过程 |
  | `G4UserSteppingAction` | `UserSteppingAction` | 逐步读取并累加物理量 |
])

=== Run开始与结束

// 第12页。
一次`BeamOn()`可以处理许多Event。Run内各事例使用相同的探测器条件与物理配置。

```cpp
void BeginOfRunAction(const G4Run* run) override;
void EndOfRunAction(const G4Run* run) override;
```

`BeginOfRunAction()`适合打开本次Run的输出文件、准备运行统计。`EndOfRunAction()`适合汇总并保存直方图与ntuple。数据结构也可以在`RunAction`构造函数中预先建立。若需要指定Run编号，应在启动该Run前设置，例如调用运行管理器的`SetRunIDCounter()`。

=== Event开始与结束

// 第13页。
`G4Event`组织一个事例的初级顶点和粒子，以及应用保存的Trajectory、HitsCollection和DigitsCollection。具体集合是否存在，取决于应用是否创建、填充和保留它们。逐步跟踪并不自动保存全部Track的完整历史。

```cpp
void BeginOfEventAction(const G4Event* event) override;
void EndOfEventAction(const G4Event* event) override;
```

`BeginOfEventAction()`把事例累加器清零。各Step不断更新累加器，`EndOfEventAction()`再读取最终结果，填充每个事例的一行数据。

=== Stacking与次级径迹管理

// 第14—16页。
一个高能电子可以产生轫致辐射光子，光子又可以通过转换、光电效应等产生次级带电粒子。Geant4使用堆栈管理这些Track的处理顺序。

#figure(three-line-table[
  | 分类 | 作用 |
  | --- | --- |
  | `fUrgent` | 放入紧急栈，优先跟踪 |
  | `fWaiting` | 放入等待栈，紧急栈清空后进入下一处理阶段 |
  | `fPostpone` | 推迟到下一个Event处理 |
  | `fKill` | 丢弃该Track |
])

`G4UserStackingAction`提供三个主要接口。

```cpp
G4ClassificationOfNewTrack ClassifyNewTrack(
    const G4Track* track) override;
void NewStage() override;
void PrepareNewEvent() override;
```

`ClassifyNewTrack()`对交给堆栈管理器的Track进行分类。`NewStage()`在紧急栈清空、准备处理下一阶段时调用，可以调整或重新分类等待中的Track。`PrepareNewEvent()`在新Event开始时准备用户的堆栈控制信息。相关实现可参考`examples/extended/hadronic/Hadr02`。

#figure(
  image("pic/chap8-lab/drift-stacks.png", width: 94%),
  caption: [漂移室中的堆栈选择示例。初级高能缪子与关心的次级带电粒子保留跟踪，其他粒子的处理取决于所需响应模型。],
)

若只关心漂移室带电粒子响应，并已有经过验证的快速响应模型，可以考虑用该模型替代部分显式跟踪。`fKill`会丢弃Track，粒子的剩余能量不会因此自动转化为局域沉积能量。分类策略需要与待研究的物理量及替代模型配套。

=== Track与TrackingAction

// 第17—18页。
`G4Track`表示粒子在当前时刻的状态，包含位置、时间及对`G4DynamicParticle`的访问。同一粒子种类的Track共享静态的`G4ParticleDefinition`，各Track具有自己的动力学状态。

Track随着Step更新。需要过去的路径时，应保存Trajectory或自行记录相关信息。

```cpp
void PreUserTrackingAction(const G4Track* track) override;
void PostUserTrackingAction(const G4Track* track) override;
```

`PreUserTrackingAction()`在一次跟踪处理开始前调用，`PostUserTrackingAction()`在该次跟踪处理结束后调用。常见的真正终止情况包括离开World、发生衰变或吸收、动能降为零且没有可执行的静止过程，以及用户主动结束Track。被挂起或推迟的Track之后还可能继续处理，使用前后回调统计粒子数时需要考虑其状态。

=== Step与SteppingAction

// 第19—21页。
`G4Step`保存一步输运中的变化信息，并包含步前与步后的两个`G4StepPoint`。端点可读取位置、方向、动能、时间、几何和限制该步的过程。连续跟踪时，上一步的终点状态承接下一步的起点状态。

#figure(
  image("pic/chap8-lab/step-boundary.png", width: 78%),
  caption: [几何边界处的一步。用步前点识别该步所在区域，用步后点判断到达的状态与边界。],
)

```cpp
void UserSteppingAction(const G4Step* step) override;
```

用户的`UserSteppingAction()`在这一步的物理更新完成后调用，可以读取能量沉积、位移、路程和过程信息。它在整个模拟中调用频繁，应减少热循环中的文件打开、逐步打印和重复字符串比较。选择几何区域时可缓存逻辑体指针。

=== 课堂选择题

// 第22—23页。
#block(breakable: false)[
  #exercise(subname: [选择合适的动作接口])[
    + 每个Event的汇总信息应在何时填充？
      A. `BeginOfRunAction()`，B. `EndOfRunAction()`，C. `EndOfEventAction()`，D. `UserSteppingAction()`。
    + Run、Event、Stepping、Tracking中，哪一个没有成对的开始与结束接口？
      A. Run，B. Event，C. Stepping，D. Tracking。
  ]
]

两题均选C。事例级累加结束后在`EndOfEventAction()`填行，Stepping提供每一步结束后的单个回调。Tracking则对应`PreUserTrackingAction()`和`PostUserTrackingAction()`。

== 从G4Step读取信息

=== 记录信息的几种入口

// 第24—26页。
应用需要自行定义关心的观测量及输出结构。常见入口有用户动作、敏感探测器和Scoring。

#figure(three-line-table[
  | B4变体 | 数据组织方式 |
  | --- | --- |
  | B4a | User Actions，逐步累加并在Event结束时输出 |
  | B4b | User data object，用用户数据对象传递结果 |
  | B4c | Hits与Sensitive Detectors |
  | B4d | Scorer，使用计分器组织预定义量 |
])

`SteppingAction`可以直接访问每个Step，适合学习输运信息和定制筛选。敏感探测器把读出逻辑组织到对应的逻辑体。Scoring提供能量沉积、通量等计分接口，其适用范围由所选计分器和配置决定。

逐步分析可以依次回答三个问题。

+ 这一步位于哪个体积或读出单元？
+ 由什么粒子完成？
+ 发生了哪些变化，需要记录哪些量？

=== Touchable、体积与复制号

// 第27页。
`G4TouchableHandle`保存当前点在几何层次中的位置。`GetTouchableHandle()`返回句柄引用，可直接使用`auto`或`const auto&`接收。

```cpp
const auto* pre = step->GetPreStepPoint();
const auto* post = step->GetPostStepPoint();
const auto& touch = pre->GetTouchableHandle();

const auto* volume = touch->GetVolume(0);
if (volume != nullptr) {
    const G4String name = volume->GetName();
    const G4int copyNumber = touch->GetCopyNumber(0);
}

if (touch->GetHistoryDepth() >= 1) {
    const G4int motherCopyNumber = touch->GetCopyNumber(1);
}
```

深度0表示当前物理体，深度1表示母体，依此类推。复制号有助于区分重复单元，但编号设计需要结合整个几何层次。例如同一个Layer内可以放置Abso和Gap，而Layer自身的复制号标识第几层。

一步跨越边界时，累加所在区域的能量沉积通常使用步前点的体积。离开World后，步后点的物理体可以为空，因此访问步后体积之前应先判断。

=== 能量、长度与时间接口

// 第28页。
#figure(three-line-table[
  | 目的 | 接口 | 返回类型 |
  | --- | --- | --- |
  | 总沉积能量 | `step->GetTotalEnergyDeposit()` | `G4double` |
  | 非电离沉积能量 | `step->GetNonIonizingEnergyDeposit()` | `G4double` |
  | 路程 | `step->GetStepLength()` | `G4double` |
  | 位置变化 | `step->GetDeltaPosition()` | `G4ThreeVector` |
  | 时间变化 | `step->GetDeltaTime()` | `G4double` |
  | 步前、步后位置 | `pre->GetPosition()`、`post->GetPosition()` | `G4ThreeVector` |
  | 步前、步后动能 | `pre->GetKineticEnergy()`、`post->GetKineticEnergy()` | `G4double` |
  | 全局时间 | `pre->GetGlobalTime()`、`post->GetGlobalTime()` | `G4double` |
])

长度、时间和能量在输出时明确换算单位，例如`edep / MeV`、`length / cm`、`time / ns`。

能量沉积与粒子的动能下降需要分别理解。能量可以转移给继续跟踪的次级粒子，因此一般有
$ E_("dep") != T_("pre") - T_("post"). $
非电离沉积已经包含在总沉积能量中，分别研究时可以读取两者，求总量时避免重复相加。弯曲路径或多重散射下，步长与两端点间的位移模长也可能不同。

=== 粒子、径迹和过程接口

// 第29页。
#figure(three-line-table[
  | 目的 | 接口 |
  | --- | --- |
  | 当前Track | `step->GetTrack()` |
  | 径迹编号 | `track->GetTrackID()` |
  | 父径迹编号 | `track->GetParentID()` |
  | 粒子名称 | `track->GetDefinition()->GetParticleName()` |
  | PDG编码 | `track->GetDefinition()->GetPDGEncoding()` |
  | 步前方向 | `pre->GetMomentumDirection()` |
  | 动量矢量 | `track->GetMomentum()`或`pre->GetMomentum()` |
  | 当前物理体 | `pre->GetTouchableHandle()->GetVolume(0)` |
  | 当前单元复制号 | `pre->GetTouchableHandle()->GetCopyNumber(0)` |
  | 限制该步的过程 | `post->GetProcessDefinedStep()` |
])

初级粒子使用`GetParentID() == 0`判断。一个事例可以有多个初级Track，它们有不同的Track ID。`GetTrackID() == 1`只标识该事例中的第一个Track。

`GetProcessDefinedStep()`返回决定该步终点的过程，可能为`Transportation`或其他过程。应先判空再读取过程名。一步中的总沉积能量还可能包含沿步过程等的贡献，不能直接把全部沉积归给这个返回的过程。

`GetMomentum()`返回`G4ThreeVector`。在`UserSteppingAction()`中，Track通常已更新到该步结束后的状态。若需要明确的起点、终点能量或方向，优先从`pre`与`post`读取。

=== 逐步打印用于调试

// 第30页。
下面打印粒子类型、步后动能、限制该步的过程及步前体积。相关头文件包括`G4Step.hh`、`G4StepPoint.hh`、`G4Track.hh`、`G4ParticleDefinition.hh`、`G4VPhysicalVolume.hh`、`G4VProcess.hh`、`G4SystemOfUnits.hh`和`G4ios.hh`。

```cpp
void MySteppingAction::UserSteppingAction(const G4Step* step)
{
    const auto* track = step->GetTrack();
    const auto* pre = step->GetPreStepPoint();
    const auto* post = step->GetPostStepPoint();
    const auto* process = post->GetProcessDefinedStep();
    const auto* volume = pre->GetPhysicalVolume();

    const G4String processName = process
        ? process->GetProcessName() : "undefined";
    const G4String processType = process
        ? G4VProcess::GetProcessTypeName(process->GetProcessType())
        : "undefined";
    const G4String volumeName = volume
        ? volume->GetName() : "outside world";

    G4cout << "Step[" << track->GetCurrentStepNumber() << "] "
           << track->GetDefinition()->GetParticleName()
           << " E=" << post->GetKineticEnergy() / MeV << " MeV "
           << "Proc=" << processName << " (" << processType << ") "
           << "Vol=" << volumeName << G4endl;
}
```

过程类型名称对应电磁、强子、衰变、输运等分类。电离和Compton散射都属于电磁类，“连续”与“离散”描述过程的调用方式，不能直接替代`GetProcessTypeName()`的输出。调试确认以后，应减少逐Step的终端输出。

相关接口说明可查阅#link("https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/TrackingAndPhysics/tracking.html")[Geant4跟踪与Step信息]。

== 从逐步信息到ROOT输出

=== Record、Accumulate与Fill

// 第31页。
数据流按以下阶段组织。

#figure(three-line-table[
  | 阶段 | 负责位置 | 工作 |
  | --- | --- | --- |
  | Run准备 | `RunAction`构造函数 | 创建直方图，定义ntuple及列 |
  | Run开始 | `BeginOfRunAction` | 打开输出文件 |
  | Event开始 | `BeginOfEventAction` | 清零该事例的累加器 |
  | 每个Step | `UserSteppingAction` | 判断体积，读取并累加 |
  | Event结束 | `EndOfEventAction` | 填直方图和各列，提交一行 |
  | Run结束 | `EndOfRunAction` | 写入并关闭文件 |
])

Step记录本步的变化，Event保存本事例累计结果，Run管理文件与分析对象。一个Event的数据需要经过完整的清零、累加和填充过程，避免把前一个Event的值带到下一行。

=== 定义直方图和ntuple

// 第32页。
`G4AnalysisManager`提供直方图和ntuple接口，支持ROOT等输出格式。选择ROOT输出时，ntuple被写为ROOT中的树结构。B5示例还展示了较完整的探测器读出与向量列用法。

```cpp
#include "G4AnalysisManager.hh"
#include "G4SystemOfUnits.hh"

auto analysisManager = G4AnalysisManager::Instance();
analysisManager->SetDefaultFileType("root");
```

直方图需要给出名称、标题、bin数和范围。一组数百MeV能区的定义可以写成

```cpp
analysisManager->CreateH1(
    "Eabs", "Edep in absorber", 110, 0., 330. * MeV);
analysisManager->CreateH1(
    "Egap", "Edep in gap", 100, 0., 30. * MeV);
```

直方图范围应与实际束流和响应匹配。开头100 GeV电子题的能量远高于这组范围，后面的闭环示例采用110 GeV的上限。超出直方图范围的数据进入溢出bin，不能据此判断没有能量沉积。

ntuple的列可以有不同类型。

#figure(three-line-table[
  | 定义接口 | 数据类型 | 对应填充接口 |
  | --- | --- | --- |
  | `CreateNtupleIColumn` | `G4int` | `FillNtupleIColumn` |
  | `CreateNtupleSColumn` | `G4String` | `FillNtupleSColumn` |
  | `CreateNtupleFColumn` | `G4float` | `FillNtupleFColumn` |
  | `CreateNtupleDColumn` | `G4double` | `FillNtupleDColumn` |
])

例如在已有的`RunAction`类中声明一个长期存活的成员向量。

```cpp
#include <vector>

// RunAction的成员
std::vector<G4double> fCellEnergy;
```

在该类的构造函数中，可以建立一个包含不同列类型的独立示范ntuple。

```cpp
analysisManager->CreateNtuple("B", "Edep and TrackL");
analysisManager->CreateNtupleIColumn("EventNumber");
analysisManager->CreateNtupleSColumn("cell_ID");
analysisManager->CreateNtupleFColumn("Energy_MeV");
analysisManager->CreateNtupleDColumn("TrackLength_cm");
analysisManager->CreateNtupleDColumn("ECEnergyVector", fCellEnergy);
analysisManager->FinishNtuple();
```

`FinishNtuple()`完成这一ntuple的结构定义。标量列按创建顺序取得列编号，默认从0开始。若一个事例包含许多单元，向量列可以在一行中保存各单元响应，单元编号与向量下标之间需要约定固定关系。

向量列绑定的是`std::vector<G4double>`对象的引用，该对象应覆盖后续填行和写出期间。可以绑定长期成员，或由访问函数返回这样的成员引用。函数局部向量和临时对象的寿命不足。填向量列时直接更新所绑定的向量，随后提交行即可，无需再调用`FillNtupleDColumn()`逐项填向量。

上面的不同类型演示与下面的量能器主例是两组独立结构，接入应用时采用与自身数据一致的一组定义。

=== 打开、写入与关闭文件

// 第33—34页。
先通过`SetFileName()`或`/analysis/setFileName`设置输出名称，在`BeginOfRunAction()`中打开本次Run的输出文件。

```cpp
void RunAction::BeginOfRunAction(const G4Run*)
{
    auto analysisManager = G4AnalysisManager::Instance();
    analysisManager->OpenFile();
}
```

也可以在打开时直接传入名称，例如`OpenFile("B4.root")`。无参数方式使用之前设置的文件名，文件名可以通过宏配置。

```text
/analysis/setFileName B4_5GeV_pen.root
```

```cpp
analysisManager->OpenFile();
```

`EndOfRunAction()`中写入并关闭。

```cpp
void RunAction::EndOfRunAction(const G4Run*)
{
    auto analysisManager = G4AnalysisManager::Instance();
    analysisManager->Write();
    analysisManager->CloseFile();
}
```

同一应用连续启动多个Run时，应安排各次输出的文件名和保存方式，避免后一次运行覆盖前一次结果。Geant4 11中的分析管理器由内核管理其单例寿命，无需在用户析构函数中手动删除。

=== 事例累加器和类间传递

// 第35—37页。
以Abso与Gap的沉积能量和总路程为例，把四个累加器放在`EventAction`中。下面各代码段采用同一组教学类名，类的声明、实现和初始化关系需要配套接入应用。

```cpp
// EventAction.hh
#pragma once
#include "G4UserEventAction.hh"
#include "globals.hh"

class G4Event;

class EventAction : public G4UserEventAction {
public:
    void BeginOfEventAction(const G4Event*) override;
    void EndOfEventAction(const G4Event*) override;

    void AddAbs(G4double energy, G4double length)
    {
        fEnergyAbs += energy;
        fTrackLAbs += length;
    }

    void AddGap(G4double energy, G4double length)
    {
        fEnergyGap += energy;
        fTrackLGap += length;
    }

private:
    G4double fEnergyAbs = 0.;
    G4double fEnergyGap = 0.;
    G4double fTrackLAbs = 0.;
    G4double fTrackLGap = 0.;
};
```

每个Event开始时同时清零四个成员。

```cpp
void EventAction::BeginOfEventAction(const G4Event*)
{
    fEnergyAbs = 0.;
    fEnergyGap = 0.;
    fTrackLAbs = 0.;
    fTrackLGap = 0.;
}
```

`SteppingAction`持有当前线程的`EventAction`指针，同时读取探测器中Abso与Gap逻辑体的指针。在几何构造时，把Abso与Gap的逻辑体保存到探测器成员中，并提供相应的只读访问函数。

```cpp
G4LogicalVolume* GetAbsorberLV() const { return fAbsorberLV; }
G4LogicalVolume* GetGapLV() const { return fGapLV; }
```

这里的成员`fAbsorberLV`和`fGapLV`均为`G4LogicalVolume*`，它们指向实际构造的两个逻辑体。访问函数的`const`限定与下面的探测器指针保持一致。

```cpp
// SteppingAction.hh中的类声明
class DetectorConstruction;
class EventAction;
class G4Step;

class SteppingAction : public G4UserSteppingAction {
public:
    SteppingAction(const DetectorConstruction* detector,
                   EventAction* eventAction);
    void UserSteppingAction(const G4Step*) override;

private:
    const DetectorConstruction* fDetector = nullptr;
    EventAction* fEventAction = nullptr;
};
```

```cpp
SteppingAction::SteppingAction(
    const DetectorConstruction* detector,
    EventAction* eventAction)
    : fDetector(detector), fEventAction(eventAction)
{}
```

这里的类声明需要包含`G4UserSteppingAction.hh`。实现文件另外包含自身头文件、`DetectorConstruction.hh`、`EventAction.hh`、`G4Step.hh`、`G4StepPoint.hh`与`G4VPhysicalVolume.hh`。

```cpp
void SteppingAction::UserSteppingAction(const G4Step* step)
{
    const auto* physical =
        step->GetPreStepPoint()->GetPhysicalVolume();
    if (physical == nullptr) {
        return;
    }

    const auto* logical = physical->GetLogicalVolume();
    const G4double energy = step->GetTotalEnergyDeposit();
    const G4double length = step->GetStepLength();

    if (logical == fDetector->GetAbsorberLV()) {
        fEventAction->AddAbs(energy, length);
    } else if (logical == fDetector->GetGapLV()) {
        fEventAction->AddGap(energy, length);
    }
}
```

这段代码按题意累加所有粒子的步长，包含中性粒子和次级粒子。若改为B4常用的带电粒子路程，应把用于长度累加的量显式改为

```cpp
const G4double chargedLength =
    step->GetTrack()->GetDefinition()->GetPDGCharge() != 0.
    ? step->GetStepLength() : 0.;
```

这种改动需要同时修改输出量名称和解释。沉积能量仍取该Step的总沉积能量。

在这一量能器示例中，`ActionInitialization`保存探测器指针，并把它传给`SteppingAction`。其`Build()`采用如下关系。

```cpp
void ActionInitialization::Build() const
{
    SetUserAction(new PrimaryGeneratorAction());
    SetUserAction(new RunAction());

    auto eventAction = new EventAction();
    SetUserAction(eventAction);
    SetUserAction(new SteppingAction(fDetector, eventAction));
}
```

与前面的B1片段相比，这里的`EventAction`采用上面给出的无参构造方式。`ActionInitialization`的构造函数接收`const DetectorConstruction*`并赋给成员`fDetector`，主程序据此注册。

```cpp
auto detector = new DetectorConstruction();
runManager->SetUserInitialization(detector);
runManager->SetUserInitialization(
    new ActionInitialization(detector));
```

=== 为100 GeV量能器题定义输出

// 第32、38页的接口应用，统一到第4页的题设。
`RunAction`继承`G4UserRunAction`，声明构造函数以及前面的Run开始、结束接口。构造函数中定义本题实际使用的一组结构。

```cpp
RunAction::RunAction()
{
    auto analysis = G4AnalysisManager::Instance();
    analysis->SetDefaultFileType("root");
    analysis->SetNtupleMerging(true);
    analysis->SetFileName("B4.root");

    analysis->CreateH1(
        "Eabs", "Edep in absorber", 110, 0., 110. * GeV);
    analysis->CreateH1(
        "Egap", "Edep in gap", 110, 0., 110. * GeV);

    analysis->CreateNtuple("B", "Event energy and track length");
    analysis->CreateNtupleIColumn("eventID");
    analysis->CreateNtupleDColumn("Eabs_GeV");
    analysis->CreateNtupleDColumn("Labs_cm");
    analysis->CreateNtupleDColumn("Egap_GeV");
    analysis->CreateNtupleDColumn("Lgap_cm");
    analysis->FinishNtuple();
}
```

此处Run开始时使用无参数`OpenFile()`，因此可以在开始Run前用`/analysis/setFileName`修改构造函数给出的默认名称。直方图范围以Geant4内部单位定义，填入相同单位的能量即可。ntuple列名则明确采用GeV和cm，填列时进行换算。

在`EndOfEventAction()`中填充本事例的一行。

```cpp
#include "G4AnalysisManager.hh"
#include "G4Event.hh"
#include "G4SystemOfUnits.hh"

void EventAction::EndOfEventAction(const G4Event* event)
{
    auto analysis = G4AnalysisManager::Instance();
    analysis->FillH1(0, fEnergyAbs);
    analysis->FillH1(1, fEnergyGap);

    analysis->FillNtupleIColumn(0, event->GetEventID());
    analysis->FillNtupleDColumn(1, fEnergyAbs / GeV);
    analysis->FillNtupleDColumn(2, fTrackLAbs / cm);
    analysis->FillNtupleDColumn(3, fEnergyGap / GeV);
    analysis->FillNtupleDColumn(4, fTrackLGap / cm);
    analysis->AddNtupleRow();
}
```

`FillNtuple...Column()`设置这一行各列的值，`AddNtupleRow()`提交整行。将`AddNtupleRow()`放在每一步中，会得到逐Step的行数，统计单位也随之改变。

前面独立的不同列类型示例可以对应如下填充方式。向量`fCellEnergy`须先更新为本事例的数据。

```cpp
analysisManager->FillNtupleIColumn(0, eventID);
analysisManager->FillNtupleSColumn(1, cellID);
analysisManager->FillNtupleFColumn(2, energy / MeV);
analysisManager->FillNtupleDColumn(3, trackLength / cm);
analysisManager->AddNtupleRow();
```

多个ntuple时，在填充接口中显式给出ntuple ID和列ID，例如

```cpp
analysisManager->FillNtupleIColumn(ntupleID, columnID, value);
analysisManager->AddNtupleRow(ntupleID);
```

创建分析对象和列时，保存`Create...`接口返回的ID，填充时复用这些ID，减少以后调整列顺序时产生的错配。`Fill...`接口返回填充是否成功的布尔值。

=== 多线程中的输出归属

多线程运行时，`Build()`为各工作线程建立各自的动作对象。每个工作线程有独立的`EventAction`累加器，避免不同事例同时写同一份标量状态。

主线程通过`BuildForMaster()`注册Run动作。

```cpp
void ActionInitialization::BuildForMaster() const
{
    SetUserAction(new RunAction());
}
```

主线程与工作线程的`RunAction`构造函数建立一致的分析结构。ROOT ntuple使用`SetNtupleMerging(true)`时，由分析管理器处理支持的合并流程。事例数据在实际处理Event的工作线程中填充，主线程不额外提交相同事例的行。合并后的行顺序不保证按`eventID`排列，按编号关联或筛选数据时应读取相应分支。

向量列也需要各线程有各自的存储及明确的对象寿命。B5中的向量绑定涉及额外对象组织，使用时应连同相应的`ActionInitialization`和`RunAction`一起理解。

完整模拟的运行设置还应与探测器位置、粒子枪方向和能量单位一致。例如，在使用该量能器且粒子枪已接入的应用中，可以采用

```text
/run/initialize
/gun/particle e-
/gun/energy 100 GeV
/run/beamOn 1000
```

输出检查包括ntuple行数、分支名称与单位、能量和路程是否非负，以及零响应事例是否保留。只有在响应量明确且电子实际射入量能器后，才能进一步研究能量响应与分辨率。

#figure(
  image("pic/chap8-lab/b4-results.png", width: 78%),
  caption: [B4量能器的径迹和能量分布示例。图中的束流设置与横轴能区属于原示例，100 GeV题应使用对应的实际运行配置。],
)

分析管理器与ROOT输出可参考#link("https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/Analysis/managers.html")[Geant4分析管理器]，以及#link("https://github.com/Geant4/geant4/tree/v11.4.0/examples/basic/B4")[B4示例]与#link("https://github.com/Geant4/geant4/tree/v11.4.0/examples/basic/B5")[B5示例]。

== 敏感探测器与Hit

=== Sensitive Detector的接口

// 第40页。
B4c通过敏感探测器把相关逻辑体的Step信息组织为Hit。其基本组成包括

+ 从`G4VSensitiveDetector`派生的探测器类。
+ 从`G4VHit`派生的命中数据类，例如`CalorHit`。
+ 容纳Hit的`G4THitsCollection<CalorHit>`。
+ 在探测器构造中完成注册与逻辑体关联。

敏感探测器主要重载以下接口。

```cpp
void Initialize(G4HCofThisEvent* collections) override;
G4bool ProcessHits(G4Step* step,
                   G4TouchableHistory* history) override;
void EndOfEvent(G4HCofThisEvent* collections) override;
```

`Initialize()`准备本Event的命中集合。`ProcessHits()`接收敏感区域中的Step，提取沉积能量、步长及复制号，把结果写入对应的Hit。`EndOfEvent()`提供事例末尾的整理入口。各接口使用的指针类型与用户的Stepping回调有所不同，重载时应保持函数签名一致。

B4c的Hit可以按层保存累加量。其核心操作为

```cpp
void CalorHit::Add(G4double energy, G4double length)
{
    fEnergyDeposit += energy;
    fTrackLength += length;
}
```

`ProcessHits()`仍然从`G4Step`读取`GetTotalEnergyDeposit()`和`GetStepLength()`等信息，再根据应用定义的单元编号选择累加目标。Hit保存哪些字段由用户决定，也可以记录时间、位置或粒子信息。

=== 注册、关联与事例末尾输出

// 第41页。
在`DetectorConstruction::ConstructSDandField()`中创建并注册敏感探测器，然后关联到相应的逻辑体。B4c式实现的核心为

```cpp
void DetectorConstruction::ConstructSDandField()
{
    auto absorberSD = new CalorimeterSD(
        "AbsorberSD", "AbsorberHitsCollection", fNofLayers);
    G4SDManager::GetSDMpointer()->AddNewDetector(absorberSD);
    SetSensitiveDetector("AbsoLV", absorberSD);
}
```

这段代码需要`G4SDManager.hh`以及用户的`CalorimeterSD`头文件，逻辑体名称`AbsoLV`须与几何定义一致。探测器类、Hit类和集合的构造方式可参考B4c的`CalorimeterSD`与`CalorHit`。

Event的命中集合通过`G4HCofThisEvent`统一组织。在`EventAction::EndOfEventAction()`中，可以取得并整理本Event的集合，填充直方图或ntuple。读取集合前应确认集合已建立，输出所需数据应在其所属Event被清理前提取。

多线程应用在对应线程的`ConstructSDandField()`中建立敏感探测器，避免把可变的Hit累加状态作为共享全局对象使用。

=== SteppingAction与SD的比较

// 第42页。
#figure(three-line-table[
  | 维度 | SteppingAction | Sensitive Detector |
  | --- | --- | --- |
  | 信息来源 | 每个Step，可选择不同体积 | 所关联逻辑体中的Step |
  | 数据组织 | 用户直接累加与输出 | Hit、HitsCollection及事件集合 |
  | 灵活性 | 适合跨区域筛选和关联 | 适合按读出单元组织响应 |
  | 代码组织 | 原型较集中 | Hit、SD、几何关联各有职责 |
  | 常见用途 | 教学、快速原型、定制分析 | 多敏感单元、标准读出与长期维护 |
  | 性能要求 | 优化逐步筛选和输出 | 优化Hit创建、查找与管理 |
])

两种方式都从Step提取物理信息。选择时可考虑读出结构、分析范围和维护方式。简单原型可以直接在Stepping中累加，读出单元增多以后，Hit与SD有助于整理探测器各部分的职责。性能还取决于各自的具体实现。

=== 运行与记录的小结

// 第43页。
- Run动作管理分析对象和输出文件。
- Event动作在事例开始清零，在事例结束汇总并填行。
- Tracking动作在一次跟踪处理的前后访问粒子状态。
- Stepping动作读取每一步的沉积能量、路程、位置与粒子信息。
- Stacking动作管理新Track及等待队列的处理顺序。

观测量的统计单位应与所选接口一致。事例总量依赖全部相关Step的累加，而ROOT结构需要明确每一行和每一个分支所代表的物理量。

== 堆栈与步进流程补充

// 第44页为空白。第45页为Stacking机制图。
紧急栈向事件管理器提供下一个待处理Track。跟踪管理器完成当前Track的一段处理后，会把产生的次级Track及需重新调度的Track交回堆栈管理器，再由分类规则决定去向。

紧急栈清空后，等待栈中的Track可转入下一阶段。用户可以在`NewStage()`中重新分类。推迟栈则把保留的Track带到下一Event，这样会改变通常把Event看作相互独立输入的简单组织方式，使用时要明确时间与统计口径。

#figure(
  image("pic/chap8-lab/stacking-flow.png", width: 95%),
  caption: [事件管理器、跟踪管理器与紧急、等待、推迟栈的关系。原图由Makoto Asai提供。],
)

// 第46页。
一次步进中，过程向步进管理器提出候选的作用长度或步长限制。确定实际步长后，相关过程执行作用，通过`G4ParticleChange`提交变化，并更新Step和Track。若对应逻辑体关联了敏感探测器，还会进入Hit生成流程。

#figure(
  image("pic/chap8-lab/stepping-flow.png", width: 96%),
  caption: [从候选长度、过程作用和状态更新到敏感探测器命中生成的示意。实际调度还包含沿步、步末及静止过程的相应阶段。],
)

== 可视化与调试

=== 可视化的对象

// 第47—48页。
Geant4可以显示几何组件、探测器、粒子轨迹及其组成步，也可以显示Hit和能量沉积、辐射剂量等计分结果。

用户还可以加入坐标轴、三维标记和文字，用于描述跟踪时的动态特征，添加标题、比例尺或其他标记。可视化内容来自应用提供的数据及所添加的场景模型。

=== 驱动程序与外部浏览器

// 第49—51页。
不同驱动有各自的使用方式和输出能力，常见名称包括OpenGL、OpenInventor、HepRep、DAWN、VRML、RayTracer、gMocren与ASCIITree。

#figure(three-line-table[
  | 方式 | 示例 | 工作方式 |
  | --- | --- | --- |
  | 交互与直接绘制 | Qt结合OpenGL、OpenInventor | 在应用中查看、旋转并选择显示内容 |
  | 几何渲染或文本 | RayTracer、ASCIITree | 渲染几何或输出体积层次 |
  | 文件与外部浏览器 | HepRep、DAWN、VRML、gMocren | 导出对应格式，再由外部工具读取 |
])

驱动的可用性与Geant4编译选项、平台及外部软件有关。应根据本机列出的驱动和相应版本的可视化文档选择。

#figure(
  image("pic/chap8-lab/visual-drivers.png", width: 96%),
  caption: [不同驱动的能力对照，来自2008年的可视化资料。该表反映当时的实现，当前可用功能需结合实际构建核对。],
)

#figure(
  image("pic/chap8-lab/visual-gallery.png", width: 91%),
  caption: [RayTracer、gMocren、OpenInventor、DAWN与HepRep等方式的显示示例。],
)

=== Qt与OpenGL

// 第52页。
打开OpenGL视窗并绘制几何。

```text
/vis/open OGL 600x600-0+0
/vis/drawVolume
```

显示风格可以设置为线框或表面。

```text
/vis/viewer/set/style wireframe
/vis/viewer/set/style surface
```

OpenGL驱动提供相应的导出命令，例如

```text
/vis/ogl/set/printMode vectored
/vis/ogl/set/transparency true
/vis/ogl/export show.eps
```

`printMode vectored`用于相应的PostScript导出风格，具体支持的导出格式与当前驱动有关。透明度显示还需要几何体自身设置了相应的透明颜色。

#figure(image("pic/chap8-lab/qt-opengl.png", width: 84%), caption: [Qt界面中的几何树、视窗和命令区。])

=== 一组vis.mac设置

// 第53页。
下面使用逻辑体名称设置可见性和颜色，并累积显示多个事例。名称`logic-World`与`logic-Target`应替换为应用的实际逻辑体名称。

```text
/vis/open OGL
/vis/drawVolume

/vis/geometry/set/visibility logic-World 0 false
/vis/geometry/set/colour logic-Target 0 0 0 1 0.3

/vis/scene/add/trajectories smooth
/vis/scene/endOfEventAction accumulate 100
```

颜色命令中的参数依次为逻辑体名称、几何深度、红、绿、蓝和不透明度。RGB与不透明度采用$[0,1]$范围，上例为不透明度0.3的蓝色。`accumulate 100`控制事例显示的累积数量。

若只显示光子的轨迹，可以创建粒子过滤器。

```text
/vis/filtering/trajectories/create/particleFilter
/vis/filtering/trajectories/particleFilter-0/add gamma
```

将这一过滤条件反转，可显示其他粒子的轨迹。

```text
/vis/filtering/trajectories/particleFilter-0/invert true
```

过滤器名称取决于创建顺序，已有其他过滤器时应使用实际生成的名称。可视化过滤控制画面中的对象，物理跟踪、计分和输出还由应用本身的设置决定。更多设置可参考相应示例的`vis.mac`。

=== ASCIITree文本输出

// 第54页。
在图形界面不可用、远程连接较慢或只需检查几何层次时，可以使用文本驱动。

```text
/vis/open ATree
/vis/drawVolume
/vis/viewer/flush
```

其输出显示体积的层次、复制号与敏感探测器关联，例如

```text
"World":0 / "World"
  "Target":0 / "Target"
  "Tracker":0 / "Tracker"
    "Chamber_PV":0 / "Chamber_LV" (SD="TrackerChamberSD")
    "Chamber_PV":1 / "Chamber_LV" (SD="TrackerChamberSD")
    "Chamber_PV":2 / "Chamber_LV" (SD="TrackerChamberSD")
    "Chamber_PV":3 / "Chamber_LV" (SD="TrackerChamberSD")
    "Chamber_PV":4 / "Chamber_LV" (SD="TrackerChamberSD")
```

该驱动用于检查几何目录结构，粒子径迹的空间形状需要相应的图形显示。

== 作业与练习

=== 桶形CsI量能器

// 第55—56页。
#block(breakable: false)[
  #exercise(subname: [搭建分段量能器并模拟质子])[
    用一组CsI晶体构成桶形量能器，几何可由`G4Tubs`构造。
    - 方位角方向分为20组，$z$方向分为20组。
    - 内半径0.8 m，外半径1.1 m，$z$方向总长2 m。
    - 沿轴向加0.5 T磁场。
    - 从几何中心向外发射一个质子，使其打到量能器上。
    - 完成构建并成功运行，观察粒子在磁场和材料中的运动。
  ]
]

#figure(image("pic/chap8-lab/csi-barrel.png", width: 67%), caption: [方位角和轴向均分段的桶形量能器。])

按总长$L_z=2 "m"$理解尺寸，可以采用
$
  N_phi=20, quad N_z=20, quad N_("cell")=400 \
  Delta phi=(2pi)/N_phi=18 degree, quad
  Delta z=L_z/N_z=0.1 "m"
$
每块晶体在`G4Tubs`中的$z$半长为
$ z_("half")=(Delta z)/2=0.05 "m". $
第$j$层晶体中心和第$i$个方位单元的起始角可取
$
  z_j=-L_z/2+(j+1/2)Delta z, quad j=0,...,19 \
  phi_i=i Delta phi, quad i=0,...,19
$
复制号可以约定为$k=20j+i$，便于从体积复制号找回单元位置。使用共同的扇形Solid时，也可以通过绕$z$轴旋转放置20个方位单元。

材料可从NIST数据库取得。

```cpp
auto nist = G4NistManager::Instance();
auto cesiumIodide = nist->FindOrBuildMaterial("G4_CESIUM_IODIDE");
```

World应包含全部量能器及粒子源，轴向磁场设置为$(0,0,0.5) "T"$。可沿用前章的全局磁场messenger或在适当区域配置局部磁场。

题目没有指定质子能量。实际运行时需要选定并记录动能和方向，确认磁场弯曲后的轨迹能够到达桶体。沿轴线发射会从空心桶的轴向开口通过。研究径向出射时可先选取垂直于$z$轴的方向，并检查对应的轨迹曲率和材料相互作用。

#figure(
  image("pic/chap8-lab/proton-barrel.png", width: 65%),
  caption: [质子从中心出射后在磁场和桶形量能器中的径迹示例。具体运动还取决于初始能量与方向。],
)

=== 运行并理解B2a

// 第57页为空白，第58页。
- 安装并配置Geant4。
- 阅读B2a，找到定义材料和几何形状的位置。
- 编译并运行程序，查看探测器与粒子轨迹。
- 分别观察`mu+`、`gamma`、`proton`和`neutron`的模拟结果。

B2a中的探测器构造、初级粒子产生和可视化设置可以分别对应到`DetectorConstruction`、`PrimaryGeneratorAction`和相关宏文件。更换粒子种类时，应保持或明确记录能量、方向、位置等其他条件，再比较轨迹和次级粒子的差异。

#figure(image("pic/chap8-lab/b2a-tracks.png", width: 83%), caption: [B2a中跟踪探测器的几何和粒子径迹显示。])

== 文件型可视化的补充

=== DAWN

// 第59—60页。
DAWN面向技术渲染，可用于制作几何结构图。`DAWNFILE`驱动先导出DAWN的`.prim`描述文件，再由DAWN渲染为EPS等输出。典型文件名为`g4.prim`和`g4.eps`。

```text
/vis/open DAWNFILE
/vis/drawVolume
/vis/viewer/flush
```

DAWN还提供本地与网络相关的使用方式，可对来自远程的描述数据进行处理。实际运行需要可用的外部渲染程序及相应配置。

#figure(image("pic/chap8-lab/dawn-geometry.png", width: 58%), caption: [DAWN的几何线框渲染示例。])

#figure(
  image("pic/chap8-lab/dawn-dialog.png", width: 93%),
  caption: [DAWN的配置界面，可设置视角、目标点、放大比例和显示方式。],
)

=== HepRep

// 第61页。
HepRep用于描述可浏览的几何与事例显示数据。使用相应的文件驱动可以导出HepRep文件。

```text
/vis/open HepRepFile
/vis/drawVolume
/vis/viewer/flush
```

HepRApp等外部浏览器可读取这些数据，也可以处理通过网络取得的数据文件。HepRApp需要兼容的Java运行环境，其安装方式与具体版本配套。

#figure(image("pic/chap8-lab/heprep.png", width: 82%), caption: [HepRApp中的几何树与桶形量能器浏览界面。])

可视化驱动、命令与文件输出的详细说明见#link("https://geant4.web.cern.ch/documentation/dev/bfad_html/ForApplicationDevelopers/Visualization/visualization.html")[Geant4可视化文档]。
