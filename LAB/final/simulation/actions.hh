#pragma once
class Detector;
class G4RunManager;
class TTree;
struct Event;

/// 正式模拟和单事例径迹导出共用同一套粒子枪设置。
void registerPrimary(G4RunManager &run, Event &event, double coneAngle);

/// 向运行管理器注册粒子枪、事例和逐步计分回调：三者共享同一份Event，每个完整事例写入tree的一行
void registerActions(G4RunManager &run, Event &event, TTree &tree,
                     const Detector &detector, double coneAngle);
