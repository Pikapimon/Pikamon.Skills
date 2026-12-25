# The original: iGym's plan card

What changed in iGym to get this effect, and where each piece is in the template. Search by symbol, because line numbers move. iGym calls the two iOS 27.1 APIs directly; the template adds availability checks so it also builds for iOS 26.

## `iGym/PlanTransition.swift` (new)

| iGym | Template | Role |
| --- | --- | --- |
| `PlanZoom` | `CardZoom` | Shared state, `prepare`, `present`, `close` |
| `PlanZoom.cardRadius` (static, 22) | `CardZoom(cardRadius:)` | Radius of the card |
| `IGymTheme` background in the controller | `CardZoom(background:)` | Color behind the content |
| `PlanZoom.Source` | `CardZoom.Source` | Invisible controller marking the card's place |
| `PlanRest` | `CardZoomRest` | Closing spring without its bounce |
| `PlanPageController` | `CardZoomController` | Presentation, springs, gestures |

## `iGym/AtlasPlans.swift`

| iGym | Template | Role |
| --- | --- | --- |
| `PlanDeck.zoom` | `@State var zoom` | One instance for the whole deck, because its cards share a slot |
| `planCard(_:next:depth:compact:)` | `CardZoomCard` | The resting card |
| `PlanPressStyle` | `CardZoomPressStyle` | Reports the press; the card scales as a whole |
| `PlanPreparation` | `CardZoomPreparation` | Builds the top card's page ahead of its tap |
| `PlanCardBorder`, `PlanCardShape` | `CardZoomBorder`, `CardZoomShape` | Border-only bounce |
| `PlanCardVisibility` | `CardZoomVisibility` | Hides the card while the page stands in for it |
| `PlanDetail` | `CardZoomPage` | The two-layout page, one or two columns |
| `PlanDetailCorner` | `CardZoomInnerCorner` | The hero's corner between the columns |
| `PlanToolbarVisibility` | `CardZoomControls` | Fades the controls with the pull |
| `PlanWash(gradientSize:)` | `backdrop: (CGSize?) -> View` | Color fills the area; gradients use the card's size |
| `FeaturedPlan(exerciseWidth:)` | `zoom.cardWidth` | Rows do not rewrap |
| `FeaturedPlan(hideStartButton:)` | `opacity` in the hero, plus `actions` | Start moves from the card to the toolbar |
| `FeaturedPlan(enabled: zoom.lifted)` | Your own check of `zoom.lifted` | A prepared page must not react to Start |
| `startWorkout` → `zoom.close { action() }` | `zoom.close { … }` | Closes first, then starts the workout |

### Order of modifiers on the card

The order matters more than any single modifier. From the inside out:

1. Content, with the opening button **behind** it, so exercise rows and Start keep their own taps.
2. `Source`: inside everything that moves the card, so it reports the place where the card is seen.
3. `PlanWash`, the background.
4. `PlanCardBorder`, the clip that bounces.
5. Deck brightness and shadow, then rotation, scale, and offset.
6. Press scale 0.96.
7. `PlanCardVisibility`, outermost, so the shadow hides too.

`CardZoomCard` keeps this order, without the deck's own effects.

### Deck details

- `isTop: depth == 0` goes to `Source`, the border, and the visibility modifier, on **every** card.
- Only the top card of a collapsed deck has the opening button and the preparation.
- A tap is ignored while a card is flying to the back of the deck.

## `iGym/ExercisesView.swift`

When the iPhone Duo folds, the selected exercise is normally pushed onto the compact navigation path. That is skipped while a plan page is open (`!deck.zoom.isPresented`), so the page still has its card to return to.

## How it got here

Each step replaced something that did not work:

1. A page that scrolled past its top before it shrank → no overscroll at the top; the same finger goes from scrolling to shrinking.
2. A transparent banner at the top while pulling → scale the layer, not the view, and use fixed insets.
3. Timing that felt unlike the App Store → values measured from a screen recording, with early blur, press feedback, and a close that commits without release.
4. Everything shaking at the end → only the border bounces.
5. A pause after the tap → the page is prepared ahead.
6. A dead tap after swapping cards → a slot on every card.
7. A flash when closing by gesture → springs start after the touch has been delivered.
