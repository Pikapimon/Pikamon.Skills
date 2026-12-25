# Pitfalls

Every row was seen in iGym or in this template. The template already contains the fixes, so use this list when you change it or debug a similar transition.

## Flashes and jumps

| Symptom | Cause | Fix |
| --- | --- | --- |
| Content jumps to its final width when closing by pull or edge swipe, but never with the button | A spring started while a touch is being delivered is merged into SwiftUI's non-animated update for that touch. In iGym the width went from 476 to 316 at once in 3 of 4 real gestures | Start the spring on the next main-queue turn: `afterTouch { self.leave() }`, and the same for `settle()`. Calling `layoutIfNeeded` before the spring did not help. A timer-driven pull does not reproduce it, so test with real touches |
| The opening does not animate | UIKit turns animations off during a presentation with `animated: false` | Expand on the turn after `viewDidAppear` |
| Text shakes when the card lands | The content bounces with the border | Two springs, with `anchor` and `carrier`. See [how-it-works.md](how-it-works.md) |
| The bounce ends early or is missing | SwiftUI ends a spring once the remaining distance is tiny, and `travel` only runs from 1 to 0 | `CardZoomShape.animatableData` multiplies by 1000 |
| A light strip below the hero while the page grows | The backdrop has only the card's size, and the clip is slightly ahead of it | Fill the area with color. Size only the gradient or artwork |
| A transparent band at the top while pulling, or content moves down | UIKit moves bars and changes the safe area as soon as a *view* leaves the screen's edges | Scale `stage.layer.sublayerTransform`, not the view. Turn automatic insets off and pad with `zoom.insets` |
| Toolbar buttons collapse into a menu while closing | The navigation bar adapts to the narrowing page | Hide everything around the content at once in `hideBar(in:)` |
| The page drifts after it lands | A scroll fling is still running | `stopScrolling(in:)` before the spring, then return the hero to its top on it |
| The card flickers at the handover | The page was removed before the card had drawn | Clear `lifted`, wait one turn, then fade the page over 0.12 s |
| The page starts slightly too large | The card is still shrunk by the press | Measure the presentation layer, and put `Source` inside the press scale |
| Wrong corner radius on the Duo's outer display | Its corners differ, and `.allCorners` applies the largest | Resolve each corner with `effectiveRadius(corner:)` |

## Nothing happens on tap

| Symptom | Cause | Fix |
| --- | --- | --- |
| After swiping a deck, the new top card does not open | Only the top card had a `Source`. The leaving card's slot updated last and took back the weak `zoom.source`, then went away | A `Source` on every card, with only `isTop` setting `zoom.source` |
| A tap within about 0.1 s of a swap opens the previous card, or nothing | The tap arrives before SwiftUI has drawn the new order. Seen once each in a test deck, right after launch | Ignore taps while cards change place. iGym checks `deck.flying` |
| The next card's prepared page vanishes | The leaving card's `onDisappear` discarded it | `discardPrepared(for: id)` compares the id |
| A second tap does nothing while the page closes | `isPresented` is still true until dismissal | Expected. Run follow-up work in `close(completion:)` |

## Prepared pages

| Symptom | Cause | Fix |
| --- | --- | --- |
| An alert or action fires twice, or from the hidden page | The prepared page shares the card's state and reacts to it | Check `zoom.lifted` before acting |
| Scrolling stutters just after it starts | The page is built during the scroll | Wait 400 ms, then for the run loop's default mode |
| Preparation is not used | `present` receives a different view type from `prepare` | Build both from the same function or `page()` closure |

## iPhone Duo

- **Custom toolbar controls vanish when the outer display turns.** Give them `.id(landscape)` so they are rebuilt.
- **Side-by-side columns** depend on `reservedRegions(kind: .division, options: .includeInactive)`, not on size classes. The unfolded display reports the division in both orientations.
- **Folding with a page open** must not push another screen under it. The page then has no card to return to, and the pushed screen can get a blank, inactive back button.
- **Orientation.** The controller allows all orientations and prefers the scene's current one. Without this, presentation can turn the inner display.

## Known limits

- After folding with a page open, blank glass circles can stay on the outer screen. The system zoom transition has the same problem. Not fixed.
- With the outer display in landscape, the page's title and buttons can overlap the camera area or nearby cards.
- `hideBar(in:)` walks the hosting controller's children and hides a `UINavigationController`'s subviews. It uses public API but depends on SwiftUI's current structure. If a future iOS changes it, the bar will be visible while the page closes, and nothing else breaks.

## Find a bug that lasts one frame

1. Record with `scripts/record.sh` and lay out the frames with `scripts/frames.swift`. Do not sample at a fixed rate: simulator video has a variable frame rate, and the bad frame is the one that gets skipped.
2. Compare a close by button with a close by gesture. If only the gesture fails, suspect the touch update described above.
3. To see whether SwiftUI animates a value or jumps, attach an animatable shape that logs it:

   ```swift
   struct Probe: Shape {
       var width: CGFloat
       var animatableData: CGFloat {
           get { width }
           set { width = newValue; print(CACurrentMediaTime(), newValue) }
       }
       func path(in rect: CGRect) -> Path { Path() }
   }
   // .background { Probe(width: heroWidth) }
   ```

   Many values mean it animates. A single final value means the change was applied without an animation.
4. Remove the probe before you measure performance.
