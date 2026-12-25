# How it works

## The idea

The page is a normal SwiftUI view in a `UIHostingController`, presented `.overFullScreen` with `animated: false`. The controller draws no snapshot and moves no card. It puts the page exactly over the card, already in the card's layout, hides the card, and then animates two things on the same spring:

- **UIKit** animates one clipped view, `page`, from the card's frame to the screen.
- **SwiftUI** animates the content from the card's layout to the open layout, by changing `zoom.cardSize` from a size to `nil`.

`withAnimation(animation)` and `UIView.animate(animation, changes:)` accept the same SwiftUI `Animation`, so the clip and the content stay together. A new spring picks up the position and velocity of the one it replaces, so every stage can be interrupted.

## View hierarchy

```
view               full screen, clear, holds the pan gesture
├─ backdrop        blur over the app
├─ dimming         black, alpha 0.33
└─ stage           a pull scales its sublayerTransform
   └─ page         the clip: frame, corner radii, background color
      └─ anchor    on the way home, cancels the clip's motion
         └─ carrier    on the way home, moves the content instead
            └─ content.view   always the full screen's size
```

## Stages

| Stage | What happens |
| --- | --- |
| Prepare (optional) | 400 ms after the screen comes to rest, the page is built in the card's layout and drawn behind the app at index 0 of the window. It has no interaction or accessibility |
| Tap | The card shrinks to 0.96 while pressed. The page starts from the card's *presentation* layer, so it begins at the size the finger sees |
| `viewIsAppearing` | Content laid out at `cardSize`, clip on the card, automatic scroll insets off |
| `expand()` | On the turn after `viewDidAppear`, because UIKit disables animations during a presentation that is not animated. Sets `lifted` (hides the card), `cardSize = nil`, `expanded = true` |
| Open | The controls fade in over 0.4 s. The page scrolls normally, with no bounce at the top |
| Pull | The finger moves `pull` from 0 to 1. Only the layer's scale, the corner radii, and the controls' opacity change. The content is pinned to its top |
| Commit | At `pull == 1` the page closes at once, even if the finger stays down. Releasing earlier springs back |
| `leave()` | Hides the bar, stops scrolling, moves the pull's scale from the stage to the content, then starts two springs (below) |
| Handover | 0.38 s after the start the real card appears underneath, and the page fades over 0.12 s and is dismissed |

### Why closing uses two springs

The border bounces past the card's place and settles. The content must not, or text visibly shakes. So:

- `moving` drives the border: `page` bounds, center, and radius.
- `resting` (`CardZoomRest`) drives the content through `carrier`, and SwiftUI's layout. It equals `moving` until near the end, then eases to zero exactly when the border turns back.
- `anchor` moves opposite to `page`, so the content does not inherit the border's motion.

The page is handed over in the middle of the bounce. `CardZoomBorder` gives the resting card a clip that runs the same spring at the same time (`travel` 1 → 0 between `landing` and its own frame), so the real card finishes the bounce that the page started.

### Gestures

One `UIPanGestureRecognizer` on the whole view, recognized together with the scroll view's own.

- **Vertical**: nothing until the scroll view under the finger is at its top and the finger moves down. The pull is measured from that point, so one movement can scroll and then shrink. Moving back restores the page and then scrolls again.
- **Edge**: a mostly horizontal pan that started within 24 pt of the left edge. It drives the same `pull`.
- A KVO observer on `contentOffset` pins the content while pulling and prevents any offset above the top. `bouncesVertically` is on only in the lower half of the content, so the bottom still bounces.

## Values

Measured frame by frame from a recording of App Store Today cards on an iPhone Duo, then adjusted by eye.

| Value | Setting | Where |
| --- | --- | --- |
| Spring, both ways | duration 0.45, bounce 0.18 | `CardZoomController.moving`, and the same numbers in `resting` |
| Pull that closes | 120 pt | `pullDistance` |
| Smallest pulled scale | 0.82 | `pulledScale` |
| Edge swipe start | within 24 pt | `gestureRecognizerShouldBegin` |
| Press scale | 0.96, spring 0.4 / 0.15 | `CardZoomCard` |
| Card radius | 22 pt | `CardZoom(cardRadius:)` |
| Blur in | 0.13 s, ease out | `expand()` |
| Blur out | 0.17 s after a 0.16 s delay | `leave()` |
| Dimming | 0.33 black under `.systemUltraThinMaterial` | `showBackdrop` |
| Handover | 0.05 s after the blur ends, then a 0.12 s fade | `leave()`, `finish()` |
| Without a source, or Reduce Motion | 0.2 s ease-out fade | `fading` |
| Controls | in 0.4 s; opacity `1 - 1.6 × pull` | `CardZoomControls` |
| Hero's inner corner, two columns | `14 × pull` while open, card radius otherwise | `CardZoomInnerCorner` |
| Preparation delay | 400 ms, then an idle run loop | `CardZoomPreparation` |

If you change the spring, change `moving` and `resting` together, and retime the blur-out delay and the handover: the handover should fall where the border is furthest past its place, when it is almost still.

## State in `CardZoom`

| Property | Meaning |
| --- | --- |
| `source` | The top card's slot, weak |
| `isPresented` | A page exists |
| `lifted` | The page stands in for the card, so the card is hidden |
| `expanded` | Open layout and controls |
| `cardSize` | Set only while the page has the card's layout |
| `cardWidth` | The card's width now, for content that must not rewrap |
| `pull` | 0 to 1 |
| `travel`, `landing` | The resting card's border on its way home |
| `insets` | The screen's safe area, fixed while the page moves |
| `closed` | Counts closed pages, which restarts preparation |

Views that read `pull` or `travel` update on every frame. Read them only inside small modifiers, as the supplied ones do.

## Performance

Simulator, Release build, from the tap to the first moving frame in iGym: iPhone about 112 ms → 56 ms with preparation, iPhone Duo outer display about 130 ms → 81 ms. These compare the two versions with each other. They do not predict a real device.

- The cost is building the page, so keep `detail` light or lazy.
- Read `zoom` in small modifiers so that a transition does not re-evaluate the whole list or deck.
- Animate a gradient's frame and position. Changing a `RadialGradient`'s center can jump to its final value.
