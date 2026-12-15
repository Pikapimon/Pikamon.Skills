---
name: design-dashboard
description: "Apply the iGym Design System viewer style to an existing design system, component library, documentation site, prototype gallery, or asset browser. Use for a full redesign or for grouped sidebars, header search, preview frames, segmented controls, filters, and light and dark themes when the user refers to DesignDashboard, iGym Design, iGym.Deisgn, or the iGym Design Viewer."
---

# DesignDashboard

Help visitors see where they are, find content, and switch preview options. Preserve the target site's branding, language, data, routes, and workflows. Limit changes to the areas the user requested.

## Choose the references and styles

- For a site or navigation redesign, compare the original [dark](references/viewer-dark.png) and [light](references/viewer-light.png) screenshots. Use the target site's own content in place of the sample devices, exercise data, and labels.
- Open the [offline demo](assets/preview.html) directly in a browser to see the same styles applied to an asset library. Read the [demo script](assets/preview.js) for examples of search, drawer behavior, theme switching, and selection state. The routes, artwork, and storage keys belong to the demo.
- Start with [theme tokens](assets/tokens.css). Add [viewer styles](assets/viewer.css) for navigation, content, and preview frames, or [control styles](assets/controls.css) for preview options and buttons. Either stylesheet works independently with the tokens.

## Integrate with the target project

1. Locate the page entry point, shared layout, navigation data, stylesheet imports, theme state, and event handlers. Check a typical page and a complex one. Record how deep links, filters, edits, downloads, and keyboard shortcuts work. Keep site navigation separate from navigation inside the preview.
2. Prefer the project's existing components and theme variables. If keeping its class names, map the rules below to the existing selectors. If using the supplied CSS, copy the files into the project and import `tokens.css` before the layout and control styles. Use the project's asset pipeline so the result works without the skill directory, the original site, or external fonts.
3. Put `.iv` on the nearest common ancestor of the elements you are restyling. Add `.iv-site` for a full site. Set `data-iv-theme="light"` or `data-iv-theme="dark"` on that same element. With CSS Modules, keep the class names global or map them to local names. Use the existing theme service. For a new site, honor a saved preference first, then the system setting. Preserve the current page, filters, and form state when switching themes.
4. Test one page with real content at desktop and mobile widths before moving shared rules into common components. Connect controls to real data and actions. For embedded previews, keep the existing isolation and messaging model. Use the existing interfaces to synchronize theme and height. Scope the outer CSS so it leaves the preview's own typography intact.

## Match the visual hierarchy

| Area | Classes | Layout and behavior |
| --- | --- | --- |
| Header | `.iv-top`, `.iv-brand`, `.iv-search`, `.iv-top-button` | Use a translucent 56px header with a fine bottom border. Put the brand on the left and a 280 × 36px search field and circular theme button on the right. Keep the original search scope. |
| Navigation | `.iv-nav` and `.iv-main` side by side inside `.iv-shell` | Let the 260px desktop sidebar scroll independently below the header. Use `.iv-nav-group` and `.iv-nav-label` with muted 11px headings. Keep the original link order. Mark the current link with `aria-current="page"`, a full-width raised background, 9px corners, and accent text. |
| Content | `.iv-eyebrow`, `.iv-title`, `.iv-lead` | Left-align the main column and cap its width at 1080px. Use 12px for the category, 34px for the title, and 17px for the introduction. Keep prose near 78ch. Let wide tables and code blocks scroll within their own bounds. |
| Preview | `.iv-frame`, `.iv-frame-bar`, `.iv-tools` | Use 16px corners and a 1px border. Put the name, short description, and existing open or download links in the header strip. Center option groups below it. Put supporting notes or source code in `.iv-details` below the frame. |
| Overview | `.iv-cards`, `.iv-card` | Use a grid for peer items visitors can browse. Allow at least 240px per column with 12px gaps where space permits. Keep long articles in a continuous reading layout. |

Hide empty navigation groups while filtering and restore the original order when the search clears. At 860px and below, collapse the sidebar into a drawer using `.iv-menu` and `.iv-scrim`. Add the boolean attribute `data-iv-open` to `.iv` when the drawer opens and remove it when the drawer closes. Keep `aria-expanded` in sync. Prevent focus from moving behind the overlay. Close the drawer on link selection, a click on the scrim, or Escape. Return focus to the menu button on keyboard dismissal.

## Style the controls

- For **segmented controls**, wrap `.iv-label` and `.iv-segment` in `.iv-field`. Bind each group to one choice, such as layout, size, or view. Use 3px of inner padding and a solid pill with a subtle shadow for the selected option. Let groups wrap on small screens and allow horizontal scrolling within a long group. Preserve the keyboard behavior of existing radio groups and tabs.
- Build **filters** with `.iv-chips` and `.iv-chip`. Pair text labels with optional category dots using `--iv-category` and `.iv-dot`. Change the border and fill on selection. Preserve the original single-select or multi-select behavior.
- Use `.iv-button` for **actions**. Add `.iv-primary` for the main action or `.iv-quiet` for a low-emphasis action. Give each circular `.iv-icon` button an accessible name. Reserve `.iv-glass` for controls floating above content. Keep content panels solid with fine borders.
- For **color contrast**, pair the lime `--iv-accent` fill with dark `--iv-on-accent` text. Use `--iv-link` for links and active navigation text. It switches to dark green in the light theme. For other brand colors, check the fill, its foreground, and link contrast in both themes separately.

Use the existing application state to drive the controls and the visible result. For this two-way toggle, update both buttons' `aria-pressed` values and the layout together.

```html
<div class="iv-field">
  <span class="iv-label" id="layout-label">View</span>
  <div class="iv-segment" role="group" aria-labelledby="layout-label">
    <button type="button" aria-pressed="true" value="grid">Grid</button>
    <button type="button" aria-pressed="false" value="list">List</button>
  </div>
</div>
```

## Verify the result

- Compare the header, sidebar alignment, current link, spacing, preview toolbar, and text contrast with the reference screenshots. Check desktop widths, both sides of the breakpoint, narrow phones, and long titles.
- Test deep links, browser history, search, empty results, theme switching, and key actions. Confirm that changing views preserves input, controls match the visible content, disabled actions stay inactive, and hidden navigation cannot receive focus.
- Run the project's existing checks. Look for console errors, broken asset paths, horizontal page overflow, and styles leaking outside the requested scope. Report what changed, which interactions you verified, and anything left untested.
