---
name: model-tiered-subagents
description: 将设计、实现、测试或调试工作委派给子代理时使用，按任务类型选择不同模型以节省成本。设计用 `cliproxyapi/lantian/coding-smart`，实现、测试和调试用 `cliproxyapi/lantian/coding-fast`；coding-fast 反复无法解决时才升级到 coding-smart。
---

# 子代理双模型分工

主代理负责拆分任务、校验结果和向用户汇报，具体工作尽量交给子代理。按任务性质选择模型，控制成本：

| 子代理任务 | 模型 |
| ---------- | ---- |
| 设计：方案、架构、接口、实现计划 | `cliproxyapi/lantian/coding-smart` |
| 实现、测试、调试、验证 | `cliproxyapi/lantian/coding-fast` |
| 升级：coding-fast 反复无法解决 | `cliproxyapi/lantian/coding-smart` |

## 委派规则

- 每次调用子代理都必须显式传入 `model`，不要依赖默认模型。
- 先让 coding-smart 子代理产出设计或实现计划，再交给 coding-fast 子代理执行。
- 实现、测试、调试默认用 coding-fast，不要为了小改动升级模型。
- coding-fast 连续两次尝试仍失败，或明确卡在同一个错误上时，把任务、已尝试的方案和失败证据交给 coding-smart 子代理；不要继续让 coding-fast 盲试。
- coding-smart 解决设计或定位问题后，后续机械性的实现与验证交回 coding-fast。

## 调用示例

```json
{
  "agent": "worker",
  "model": "cliproxyapi/lantian/coding-smart",
  "prompt": "设计该功能的实现方案，给出改动文件和接口设计，不修改代码。"
}
```

```json
{
  "agent": "worker",
  "model": "cliproxyapi/lantian/coding-fast",
  "prompt": "按上述方案实现改动并运行相关测试，报告实际命令和结果。"
}
```
