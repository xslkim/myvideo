# 《仙剑奇侠传1》经典CG次世代重制工程 (`myvideo`)

本仓库包含《仙剑奇侠传1》4 部原版参考 CG、5 套高清重制与剧情扩充完整导演策划案、以及 **5 大角色 × 10 套差异化风格（共 50 张）定妆候选图** 的生成配置与 Base64 内嵌选片工作台。

## 一、目录结构

- `祈雨仪式.mp4` / `酒剑仙.mp4` / `锁妖塔倒塌.mp4` / `飞往蜀山.mp4`：4 部《仙剑1》原始参考 CG
- `角色定妆选片台.html` & `cg_frames/index.html`：**Base64 图片内嵌直显选片网页**（任何机器浏览器双击直接显示全部已出图片，无裂图，支持一键选片与复制提示词）
- `cg_frames/character_candidates/`：**5 大角色 × 各 10 张 = 50 张差异化角色定妆候选图输出目录**
  - `01_jiujianxian/`（酒剑仙 `v01.jpg` ~ `v10.jpg`，已完成 6 张 + 初版 1 张）
  - `02_zhaolinger_saintess/`（赵灵儿·圣女祈雨造型 `v01.jpg` ~ `v10.jpg`，已完成 1 张 + 初版 1 张）
  - `03_zhaolinger_classic/`（赵灵儿·仙灵岛/锁妖塔素衣造型 `v01.jpg` ~ `v10.jpg`）
  - `04_lixiaoyao/`（李逍遥 `v01.jpg` ~ `v10.jpg`）
  - `05_linyueru/`（林月如 `v01.jpg` ~ `v10.jpg`）
- `prompts_and_plans/`：全部策划案、50 张角色提示词 JSON 与断点续跑脚本
  - `01_五套重制扩充CG完整导演方案与分镜提示词.md`：五套完整 CG 重制方案（45 组分镜的首尾帧、Veo 3.1 视频与双层音效/配乐提示词）
  - `02_五大角色50套差异化定妆方案说明.md`
  - `chars_wave1_20.json`：前 2 个角色共 20 张差异化定妆提示词配置（相对路径，跨机器通用）
  - `chars_wave2_30.json`：后 3 个角色共 30 张差异化定妆提示词配置（相对路径，跨机器通用）
  - `gen_char_candidates.py`：Antigravity `run_workflow` 断点续跑批量生图脚本（自动跳过已存在图片，仅生成剩余未出图片）
  - `build_self_contained_html.ps1`：将全部已生成的定妆图重新打包为 Base64 内嵌直显版 `index.html` 与 `角色定妆选片台.html`

## 二、在另一台机器上继续生成剩余 43 张角色定妆图的方法

在另一台机器拉取本仓库后，只需在 Antigravity 中打开本目录并对 AI 说：

> **“请读取 `README.md`，用 `run_workflow` 依次运行 `prompts_and_plans/gen_char_candidates.py` 跑完 `chars_wave1_20.json` 和 `chars_wave2_30.json` 里剩余的 43 张角色定妆图（已有的会自动跳过），跑完后执行 `prompts_and_plans/build_self_contained_html.ps1` 更新内嵌选片网页。”**

（注：当前阶段仅生成 50 张角色定妆候选图供挑选；待 5 个角色定妆图选定后，再以选定的定妆图为锚点生成各分镜首尾帧。）
