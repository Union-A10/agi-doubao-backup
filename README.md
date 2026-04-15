# AGI-DouBao 服务器备份

本仓库包含AGI-DouBao系统的核心代码备份。

## 目录结构

```
├── skills/          # Skill系统核心代码 (57个CLI工具)
│   ├── cli-tools/   # CLI工具脚本
│   ├── core/        # 核心模块 (orchestrator, fin-research)
│   ├── db/          # SQLite数据库
│   ├── registry/    # 注册表
│   └── scripts/      # 各类Skill脚本
├── hermes-scheduler/# 任务调度器
├── scripts/         # 通用脚本
├── configs/         # 配置文件
├── projects/        # 项目代码
│   ├── AI-Agent-git/
│   └── lightpanda/
├── openharness/     # OpenHarness副手配置
└── ohmo/            # 飞书Gateway配置
```

## 备份时间
- 备份日期: 2026-04-15
- 系统版本: v8.6
- 核心数据库: skill_memory.db (536KB)
