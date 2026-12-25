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

## CardZoom

Use [CardZoom](plugins/igym-design/skills/card-zoom/SKILL.md) to make any SwiftUI card open into a full page like an App Store Today card. It includes pull to close, a left edge swipe, a border-only bounce, and layouts for iPhone and iPhone Duo. It needs iOS 26 or later, and the iOS 27.1 SDK to build.

### Install the skill directly

```text
$skill-installer Install https://github.com/Pikapimon/Pikamon.Skills/tree/main/plugins/igym-design/skills/card-zoom
```

After installation, try the following prompt in a new conversation. The iGym Design plugin also includes this skill.

```text
$card-zoom Make the recipe cards on this screen open into a full page. Keep the buttons inside each card working, and check every frame of opening and closing.
```

To see it, boot a simulator and run the demo. It does not need an Xcode project.

```sh
plugins/igym-design/skills/card-zoom/scripts/run-demo.sh "iPhone 17 Pro"
```

| Resource | Purpose |
| --- | --- |
| [CardZoom.swift](plugins/igym-design/skills/card-zoom/assets/CardZoom.swift) · [CardZoomViews.swift](plugins/igym-design/skills/card-zoom/assets/CardZoomViews.swift) | The two files to copy into an app |
| [How it works](plugins/igym-design/skills/card-zoom/references/how-it-works.md) | Stages, view hierarchy, and every timing value |
| [Pitfalls](plugins/igym-design/skills/card-zoom/references/pitfalls.md) | Causes and fixes for flashes, jumps, and dead taps |
| [iGym plan card](plugins/igym-design/skills/card-zoom/references/igym-plan-card.md) | The original changes and where they are in the template |

## Explore the DesignDashboard demo

After cloning the repository, open [assets/preview.html](plugins/igym-design/skills/design-dashboard/assets/preview.html) in a browser. Try search, theme switching, and mobile navigation. The demo runs offline without a development server.

| Resource | Purpose |
| --- | --- |
| [tokens.css](plugins/igym-design/skills/design-dashboard/assets/tokens.css) | Colors, typography, and dimensions |
| [viewer.css](plugins/igym-design/skills/design-dashboard/assets/viewer.css) | Header, sidebar, content area, and preview frame |
| [controls.css](plugins/igym-design/skills/design-dashboard/assets/controls.css) | Segmented controls, filters, buttons, and floating toolbars |
| [Dark theme](plugins/igym-design/skills/design-dashboard/references/viewer-dark.png) · [Light theme](plugins/igym-design/skills/design-dashboard/references/viewer-light.png) | Screenshots of the original iGym viewer |

## Repository setup

The [marketplace catalog](.agents/plugins/marketplace.json) points to the [plugin manifest](plugins/igym-design/plugin.json). For details on adding more skills and plugins, see the [skills guide](https://learn.chatgpt.com/docs/build-skills) and the [plugin packaging guide](https://developers.openai.com/plugins/build/plugins).
