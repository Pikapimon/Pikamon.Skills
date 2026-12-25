import SwiftUI
import UIKit

// The resting card. Tapping it opens `page` out of its place.
struct CardZoomCard<Label: View, Page: View>: View {
    let zoom: CardZoom
    let id: AnyHashable
    // In a deck, only the top card. Every card keeps its slot, see `CardZoom.Source`.
    var isSource = true
    // Draws the page ahead of its tap. Costs memory, so use it for the most likely card only.
    var preparesPage = false
    @ViewBuilder let label: () -> Label
    @ViewBuilder let page: () -> Page

    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button { zoom.present(page()) } label: { label().contentShape(Rectangle()) }
            .buttonStyle(CardZoomPressStyle(pressed: $pressed))
            .disabled(!isSource)
            // Inside the press scale and any offset, so the page starts where the card is seen.
            .background { CardZoom.Source(zoom: zoom, isTop: isSource).allowsHitTesting(false) }
            .modifier(CardZoomPreparation(zoom: zoom, id: id, enabled: isSource && preparesPage) {
                zoom.prepare(page(), for: id)
            })
            .modifier(CardZoomBorder(zoom: zoom, isSource: isSource))
            .scaleEffect(pressed && !reduceMotion ? 0.96 : 1)
            .animation(.spring(duration: 0.4, bounce: 0.15), value: pressed)
            .modifier(CardZoomVisibility(zoom: zoom, isSource: isSource))
    }
}

// The expanded page. It has the card's layout while `zoom.cardSize` is set, and the full
// layout otherwise. The controller animates between the two on the clip's own spring.
struct CardZoomPage<Hero: View, Backdrop: View, Detail: View, Actions: View>: View {
    let zoom: CardZoom
    // The same view as the resting card's content, without its background.
    @ViewBuilder let hero: () -> Hero
    // The card's background. Fill all the space it gets, or a light strip shows below the hero
    // while the page grows. Lay out gradients or artwork in the given size, or in the whole
    // space when it is nil, so they match the resting card.
    @ViewBuilder let backdrop: (CGSize?) -> Backdrop
    @ViewBuilder let detail: () -> Detail
    @ViewBuilder let actions: () -> Actions
    // The bar loses custom controls when the Duo's outer display turns, so rebuild them then.
    @State private var landscape = false

    var body: some View {
        NavigationStack {
            content
                .ignoresSafeArea()
                .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { landscape = $0 }
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    if zoom.expanded {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button { zoom.close() } label: {
                                Image(systemName: "xmark")
                                    .font(.body.weight(.semibold))
                                    .frame(width: 44, height: 44)
                                    .glassEffect(.regular.interactive(), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Close")
                            .id(landscape)
                            .modifier(CardZoomControls(zoom: zoom))
                        }
                        .sharedBackgroundVisibility(.hidden)
                        .cardZoomVerticalBar()

                        ToolbarItem(placement: .topBarTrailing) {
                            actions()
                                .id(landscape)
                                .modifier(CardZoomControls(zoom: zoom))
                        }
                        .sharedBackgroundVisibility(.hidden)
                        .cardZoomVerticalBar()
                    }
                }
        }
    }

    private var content: some View {
        GeometryReader { screen in
            let size = screen.size
            // Two columns only on an unfolded display that is wider than tall.
            let sideBySide = size.width > size.height && screen.cardZoomHasHinge
            let column = sideBySide ? size.width / 2 : size.width
            let resting = zoom.cardSize != nil
            let heroWidth = zoom.cardSize?.width ?? column
            ScrollView {
                VStack(spacing: 0) {
                    hero()
                        // The controller turns off automatic insets. Pad for the bars here, and
                        // not in the card's layout, so the hero matches the card exactly.
                        .padding(.top, resting ? 0 : zoom.insets.top)
                        .padding(.bottom, sideBySide && !resting ? zoom.insets.bottom : 0)
                        .frame(width: heroWidth)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background { if !sideBySide { backdrop(zoom.cardSize) } }
                    if !sideBySide { paddedDetail(sideBySide: false) }
                }
            }
            .scrollEdgeEffectHidden(true, for: .top)
            .scrollBounceBehavior(.basedOnSize)
            .frame(width: sideBySide ? heroWidth : size.width, height: size.height)
            .background { if sideBySide { backdrop(zoom.cardSize) } }
            .modifier(CardZoomInnerCorner(zoom: zoom))

            if sideBySide {
                ScrollView { paddedDetail(sideBySide: true) }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(width: column, height: size.height)
                    // Stay beside the hero, so the page's clip uncovers it.
                    .offset(x: heroWidth)
            }
        }
        .background(Color(uiColor: zoom.background).ignoresSafeArea())
    }

    // Always drawn. The page's clip reveals and covers it, so it needs no fade of its own.
    private func paddedDetail(sideBySide: Bool) -> some View {
        detail()
            .padding(.trailing, zoom.insets.right)
            .padding(.top, sideBySide ? zoom.insets.top : 0)
            .padding(.bottom, zoom.insets.bottom)
    }
}

// Reports the press and leaves the look to the card, which scales as a whole.
struct CardZoomPressStyle: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onChange(of: configuration.isPressed) { _, isPressed in pressed = isPressed }
    }
}

// Observing the lift in a modifier keeps the rest of the card out of the transition.
struct CardZoomVisibility: ViewModifier {
    let zoom: CardZoom
    let isSource: Bool

    func body(content: Content) -> some View {
        content.opacity(isSource && zoom.lifted ? 0 : 1)
    }
}

// Only the card's border bounces as it lands. Its content stays where it is.
struct CardZoomBorder: ViewModifier {
    let zoom: CardZoom
    let isSource: Bool

    func body(content: Content) -> some View {
        content.clipShape(CardZoomShape(radius: zoom.cardRadius, travel: isSource ? zoom.travel : 0,
                                        landing: isSource ? zoom.landing : nil))
    }
}

struct CardZoomShape: Shape {
    let radius: CGFloat
    var travel: CGFloat
    let landing: CardZoom.Landing?

    // In roughly points. SwiftUI would end a spring from 1 to 0 before its small bounce.
    var animatableData: CGFloat {
        get { travel * 1000 }
        set { travel = newValue / 1000 }
    }

    func path(in rect: CGRect) -> Path {
        var border = rect
        if let landing {
            let width = rect.width * (1 + (landing.scale.width - 1) * travel)
            let height = rect.height * (1 + (landing.scale.height - 1) * travel)
            border = CGRect(x: rect.midX + landing.offset.width * travel - width / 2,
                            y: rect.midY + landing.offset.height * travel - height / 2,
                            width: width, height: height)
        }
        return RoundedRectangle(cornerRadius: radius).path(in: border)
    }
}

// Draws the page ahead of its tap, once the screen is at rest.
struct CardZoomPreparation: ViewModifier {
    private struct Key: Equatable {
        let id: AnyHashable
        let enabled: Bool
        let closed: Int
    }

    let zoom: CardZoom
    let id: AnyHashable
    let enabled: Bool
    let prepare: () -> Void

    func body(content: Content) -> some View {
        content
            .task(id: Key(id: id, enabled: enabled, closed: zoom.closed)) {
                guard enabled else { return zoom.discardPrepared(for: id) }
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
                // The default mode waits for a scroll or a swipe to end.
                await withCheckedContinuation { resume in
                    RunLoop.main.perform(inModes: [.default]) { resume.resume() }
                }
                if !Task.isCancelled { prepare() }
            }
            .onDisappear { zoom.discardPrepared(for: id) }
    }
}

// The hero's inner corner is outside the page's rounded clip when it has a column beside it.
struct CardZoomInnerCorner: ViewModifier {
    let zoom: CardZoom

    func body(content: Content) -> some View {
        content.clipShape(UnevenRoundedRectangle(
            bottomTrailingRadius: zoom.cardSize == nil ? 14 * zoom.pull : zoom.cardRadius
        ))
    }
}

// A pull fades the controls out. They leave at once when the page starts its return,
// because the bar moves them as soon as the page leaves the screen's edges.
struct CardZoomControls: ViewModifier {
    let zoom: CardZoom

    func body(content: Content) -> some View {
        let visible = zoom.expanded
        content
            .opacity(max(0, 1 - 1.6 * zoom.pull))
            .opacity(visible ? 1 : 0)
            .animation(visible ? .easeInOut(duration: 0.4) : nil, value: visible)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}

private extension GeometryProxy {
    // True on an unfolded display, whichever way it is turned.
    var cardZoomHasHinge: Bool {
        guard #available(iOS 27.1, *) else { return false }
        return !reservedRegions(kind: .division, options: .includeInactive).isEmpty
    }
}

private extension ToolbarContent {
    // On the Duo the bar can stand beside the status icons.
    @ToolbarContentBuilder func cardZoomVerticalBar() -> some ToolbarContent {
        if #available(iOS 27.1, *) { axisBehavior(.verticalPreferred) } else { self }
    }
}
