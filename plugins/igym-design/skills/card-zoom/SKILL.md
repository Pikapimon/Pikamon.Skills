---
name: card-zoom
description: "Add the App Store Today-style card zoom to any SwiftUI card, tile, row, or deck on iOS 26 or later: the card grows into a full-screen page, a pull past the top or a left edge swipe shrinks it, and it lands back in place with a small border bounce. Use when the user asks for the plan card zoom, card expand and collapse, App Store card animation, hero expansion, or pull to close, or when an existing card zoom stutters, flashes, jumps, or breaks on iPhone Duo."
---

# CardZoom

A reusable version of the iGym plan card transition. Copy two Swift files, describe the card's content once, and reuse that content in the open page.

What it looks like, frame by frame: [opening on iPhone](references/frames-iphone-open.jpg), [pull to close on iPhone](references/frames-iphone-pull-close.jpg), [opening on an unfolded iPhone Duo](references/frames-duo-open.jpg).

## Choose the approach

| Need | Use |
| --- | --- |
| The page must follow the App Store: grows out of the card's own layout, pulls with no overscroll, commits without release, border-only bounce, two columns on an unfolded Duo | This skill |
| A standard zoom from a thumbnail to a pushed or presented page, with the least code | `.matchedTransitionSource(id:in:)` with `.navigationTransition(.zoom(sourceID:in:))`. Apple maintains the animation and gestures, but their timing and the card's own layout during the zoom cannot be changed |

If the user has not asked for the App Store behavior specifically, mention the system option before adding this much code.

## Files

| File | Copy it? | Contents |
| --- | --- | --- |
| [CardZoom.swift](assets/CardZoom.swift) | Yes | Shared state, page preparation, the presented controller, springs, gestures |
| [CardZoomViews.swift](assets/CardZoomViews.swift) | Yes | `CardZoomCard`, `CardZoomPage`, and the modifiers they are made of |
| [DemoApp.swift](assets/demo/DemoApp.swift) | No, read it | A complete example with three cards |
| [run-demo.sh](scripts/run-demo.sh) | No | Builds and launches the demo in a booted simulator, without an Xcode project |
| [record.sh](scripts/record.sh), [frames.swift](scripts/frames.swift) | No | Record a simulator and lay out every real frame |

Read these when you need them:

- [how-it-works.md](references/how-it-works.md): stages of the transition, view hierarchy, every timing value. Read it before you change `CardZoom.swift`.
- [pitfalls.md](references/pitfalls.md): symptom, cause, and fix for each problem already solved. Read it first when something flashes, jumps, or does not respond.
- [igym-plan-card.md](references/igym-plan-card.md): every change made to the original plan card, and where each one lives in the template.

## Apply it to a card

1. **Look at the card.** Find its content, background, corner radius, tap action, inner buttons, and any offset, rotation, or scale applied by a list or deck. Check the deployment target: the files need iOS 26.0. The two iPhone Duo APIs need iOS 27.1 and are already behind availability checks, but compiling them needs the iOS 27.1 SDK.
2. **Copy** both Swift files into the app target. Rename the types only if they clash.
3. **Split the card into a hero and a backdrop.** The hero is the content with its padding and without a background. The backdrop is the background alone. Both the card and the page draw these same two views, which is what makes the handover invisible.
4. **Create one `CardZoom` per card slot** and keep it in `@State`, or in the model that owns the deck. In a list, every card has its own. In a deck, all cards share one.
5. **Wrap the resting card** in `CardZoomCard`, and the page in `CardZoomPage`:

   ```swift
   struct RecipeCard: View {
       let recipe: Recipe
       @State private var zoom = CardZoom(cardRadius: 22, background: .systemBackground)

       var body: some View {
           CardZoomCard(zoom: zoom, id: recipe.id) {
               RecipeHero(recipe: recipe).background { RecipeBackdrop(recipe: recipe) }
           } page: {
               CardZoomPage(zoom: zoom) {
                   RecipeHero(recipe: recipe)
               } backdrop: { size in
                   RecipeBackdrop(recipe: recipe, size: size)
               } detail: {
                   RecipeDetail(recipe: recipe)
               } actions: {
                   ShareButton(recipe: recipe)
               }
           }
       }
   }
   ```

   In real code, make the page its own `View` struct, as the demo does. The page must read `zoom` in its own body.
6. **Remove what this replaces**: the old sheet or navigation push, `matchedGeometryEffect`, the card's own `clipShape`, and its own press animation. `CardZoomCard` clips and scales the card itself.
7. **Move the effects that belong to the whole card outside it.** Put shadows, deck offsets, and rotations after `CardZoomCard`. A shadow inside it is cut off by its clip.
8. **Run it** and go through [Check the result](#check-the-result).

## Rules the page must follow

- **Two layouts, one view.** `zoom.cardSize` is set while the page has the card's layout, and `nil` while it is open. At `cardSize`, the hero must look exactly like the resting card. Choose between the layouts with values such as padding, width, and opacity, not with `if`, so SwiftUI animates one view.
- **Fill the backdrop.** The `backdrop` closure receives the card's size or `nil`. Cover the whole area with color, and lay out only the gradient or artwork in that size. Otherwise a light strip follows the hero's lower edge.
- **Keep text from rewrapping.** Pass `zoom.cardWidth`, minus the hero's padding, into rows whose text would wrap differently on a wider page.
- **Do not fade the detail in.** The page's clip uncovers it.
- **Pad with `zoom.insets`.** Automatic scroll insets are turned off. `CardZoomPage` already pads the hero and the detail.
- **Move a card's button to the toolbar** by passing it as `actions` and hiding the hero's copy with `opacity` when `zoom.cardSize == nil`. Removing it would change the layout.
- **To leave the page for something else**, close it first: `zoom.close { startWorkout() }`. The closure runs after the card has landed.
- **Pass environment values explicitly.** The page is in its own `UIHostingController`, so it does not get custom `.environment` values, tint, or button styles from around the card. Set them again on the page.
- **Do not act from a prepared page.** With `preparesPage`, the page exists before it is opened and shares the card's state. Anything that reacts to that state by itself must check `zoom.lifted`.

## Variations

- **Card with several inner buttons.** Buttons inside the label keep working. When VoiceOver must reach them separately, or areas of the card must not open it, put the opening button *behind* the content as iGym does: `content.background { Button { zoom.present(page) } label: { Color.clear.contentShape(Rectangle()) }.buttonStyle(CardZoomPressStyle(pressed: $pressed)) }`, then apply `Source`, `CardZoomBorder`, the press scale, and `CardZoomVisibility` in the order `CardZoomCard` uses.
- **Deck.** Share one `CardZoom` and pass `isSource: true` only for the top card. Keep `CardZoomCard` on every card. A slot on only the top card breaks taps after a swipe. Ignore taps while a card is changing place, for example with `.allowsHitTesting(!isSwapping)` on the deck.
- **Faster start.** The first frame waits for the page to be built. Set `preparesPage: true` for the one card most likely to be opened, such as the top of a deck. Each prepared page stays in memory, so do not set it on a whole list.
- **Navigation rows and grid tiles.** The source can have any size. Set `cardRadius` to the tile's own radius.
- **Folding.** If the app rebuilds its navigation when an iPhone Duo folds, leave the screen under an open page alone: check `zoom.isPresented`.
- **One column everywhere.** Set `sideBySide` to `false` in `CardZoomPage`.

## Check the result

Record the simulator and look at every frame. Bugs here last one or two frames, and a screenshot or the naked eye misses them.

```sh
scripts/record.sh start "iPhone 17 Pro" /tmp/zoom.mp4
# open and close the card, then:
scripts/record.sh stop /tmp/zoom.mp4
swift scripts/frames.swift /tmp/zoom.mp4 /tmp/zoom.png
```

- [ ] The first frame of the page is identical to the card. The last frame before the handover is too.
- [ ] Opening, tapping again while it opens, and closing before it settles all stay continuous.
- [ ] Close with the button, with a pull, and with a left edge swipe, using real touch input. A gesture close fails in ways that a button close does not.
- [ ] A short pull springs back. A long pull closes without waiting for release.
- [ ] Scroll down, then pull back up in one movement: the content reaches its top, then the page shrinks. There is no gap above the content.
- [ ] Scroll down and close with the button while the page is still scrolling.
- [ ] Inner buttons work and do not open the card. In a deck, tap the new top card right after a swipe.
- [ ] Rotate with the page open. On iPhone Duo, check the outer display and both inner orientations, and fold with the page open.
- [ ] Check dark mode, Reduce Motion (fades in place), and VoiceOver (the escape gesture closes the page).

Report which of these you ran and which you did not.
