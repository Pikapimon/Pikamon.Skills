# Pikamon.Skills

A collection of skills you can install in Codex. You need read access to this private GitHub repository to install them.

## DesignDashboard

Use [DesignDashboard](plugins/igym-design/skills/design-dashboard/SKILL.md) to bring the iGym Design System's visual style to a documentation site, component library, or asset browser. Restyle the whole site or focus on the sidebar, preview frame, segmented controls, or filters.

Install the skill directly or through the iGym Design plugin. Both methods provide the same `$design-dashboard` skill.

### Install the skill directly

Paste this prompt into Codex.

```text
$skill-installer Install https://github.com/Pikapimon/Pikamon.Skills/tree/main/plugins/igym-design/skills/design-dashboard
```

After installation, try the following prompt in a new conversation.

```text
$design-dashboard Restyle the sidebar and preview toolbar on this site. Keep the existing routes, content, and interactions. Check the mobile layout and both light and dark themes.
```

### Install through the plugin marketplace

To manage the plugin through the Codex CLI, run these commands.

```sh
codex plugin marketplace add Pikapimon/Pikamon.Skills
codex plugin add igym-design@pikamon-skills
```

Run `codex plugin list --marketplace pikamon-skills` to check the installation. Start a new Codex session to use the plugin.

## Explore the demo

After cloning the repository, open [assets/preview.html](plugins/igym-design/skills/design-dashboard/assets/preview.html) in a browser. Try search, theme switching, and mobile navigation. The demo runs offline without a development server.

| Resource | Purpose |
| --- | --- |
| [tokens.css](plugins/igym-design/skills/design-dashboard/assets/tokens.css) | Colors, typography, and dimensions |
| [viewer.css](plugins/igym-design/skills/design-dashboard/assets/viewer.css) | Header, sidebar, content area, and preview frame |
| [controls.css](plugins/igym-design/skills/design-dashboard/assets/controls.css) | Segmented controls, filters, buttons, and floating toolbars |
| [Dark theme](plugins/igym-design/skills/design-dashboard/references/viewer-dark.png) · [Light theme](plugins/igym-design/skills/design-dashboard/references/viewer-light.png) | Screenshots of the original iGym viewer |

## Repository setup

The [marketplace catalog](.agents/plugins/marketplace.json) points to the [plugin manifest](plugins/igym-design/plugin.json). For details on adding more skills and plugins, see the [skills guide](https://learn.chatgpt.com/docs/build-skills) and the [plugin packaging guide](https://developers.openai.com/plugins/build/plugins).
