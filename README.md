# Pikamon.Skills

用于 Codex 的个人 Skill 集合。安装前，请确保当前环境能读取这个 GitHub 私有仓库。

## iGym Design

[`igym-viewer-restyle`](plugins/igym-design/skills/igym-viewer-restyle/SKILL.md) 将 iGym 设计系统的视觉风格迁移到文档站、组件库和素材库。可以改造整站，也可以单独调整左侧分组导航、预览区、分段选项和筛选按钮。

### 直接安装 Skill

将下面这行发给 Codex。

```text
$skill-installer 请安装 https://github.com/Pikapimon/Pikamon.Skills/tree/main/plugins/igym-design/skills/igym-viewer-restyle
```

安装完成后，在新对话里试用。

```text
$igym-viewer-restyle 请改造当前网站的左侧导航和预览工具栏，保留已有路由、内容和交互，并检查移动端及深浅色主题。
```

### 通过插件市场安装

如果希望通过插件市场管理更新，选择这个方式即可，无需重复安装单独的 Skill。

```sh
codex plugin marketplace add Pikapimon/Pikamon.Skills
codex plugin add igym-design@pikamon-skills
```

用 `codex plugin list --marketplace pikamon-skills` 查看安装状态。新开 Codex 会话后使用插件。

## 查看示例

克隆仓库后，用浏览器直接打开 [assets/preview.html](plugins/igym-design/skills/igym-viewer-restyle/assets/preview.html)。示例支持搜索、主题切换和移动端导航，无需启动开发服务器。

| 资源 | 用途 |
| --- | --- |
| [tokens.css](plugins/igym-design/skills/igym-viewer-restyle/assets/tokens.css) | 颜色、字体、间距与尺寸 |
| [viewer.css](plugins/igym-design/skills/igym-viewer-restyle/assets/viewer.css) | 顶栏、侧栏、内容区和预览框 |
| [controls.css](plugins/igym-design/skills/igym-viewer-restyle/assets/controls.css) | 分段选择、筛选、按钮与浮动工具栏 |
| [深色原站](plugins/igym-design/skills/igym-viewer-restyle/references/viewer-dark.png) · [浅色原站](plugins/igym-design/skills/igym-viewer-restyle/references/viewer-light.png) | 对照原始设计 |

插件由 [市场目录](.agents/plugins/marketplace.json) 和 [插件清单](plugins/igym-design/plugin.json) 描述，两种安装方式使用同一份 Skill 文件。扩展仓库时可参阅 [Skills 指南](https://learn.chatgpt.com/docs/build-skills) 和 [插件打包指南](https://developers.openai.com/plugins/build/plugins)。
