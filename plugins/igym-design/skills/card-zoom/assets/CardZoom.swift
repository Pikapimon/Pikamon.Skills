import SwiftUI
import UIKit

// State shared by the resting card, its expanded page and the controller moving between them.
// Give each card in a list its own instance. Cards that share one slot, such as a deck, share one.
@MainActor @Observable final class CardZoom {
    let cardRadius: CGFloat
    // Shows behind the content where it does not fill the page.
    let background: UIColor

    @ObservationIgnored weak var source: UIViewController?
    @ObservationIgnored fileprivate weak var page: CardZoomController?
    var isPresented: Bool { page != nil }
    var insets = UIEdgeInsets.zero
    // The resting card is hidden while the page stands in for it.
    var lifted = false
    // Expanded layout and controls. False while the page has the card's layout.
    var expanded = false
    // The card's layout size, set only while the page has the card's layout.
    var cardSize: CGSize?
    // How far the page has been pulled toward its return, from 0 to 1.
    var pull: CGFloat = 0
    // The border of the hidden resting card follows the page home on the same
    // spring, so it can take over in mid-flight and finish the bounce itself. `travel`
    // runs from 1 at the page's place to 0 at the card's own.
    var travel: CGFloat = 0
    var landing: Landing?

    struct Landing {
        let offset: CGSize
        let scale: CGSize
    }

    init(cardRadius: CGFloat = 22, background: UIColor = .systemBackground) {
        self.cardRadius = cardRadius
        self.background = background
    }

    // The resting card's layout width. Read it when making the page, for content that must
    // not rewrap while the page widens.
    var cardWidth: CGFloat? {
        guard let width = source?.viewIfLoaded?.bounds.width, width > 0 else { return nil }
        return width
    }

    // The next page, already drawn in the card's layout behind the app. Building it takes
    // several frames, which would otherwise be a pause between the tap and the opening.
    @ObservationIgnored private var prepared: UIViewController?
    @ObservationIgnored private var preparedID: AnyHashable?
    // Counts the pages that have closed, so the card can prepare the next one.
    private(set) var closed = 0

    func prepare(_ content: some View, for id: AnyHashable) {
        guard page == nil, let card = source?.viewIfLoaded, let window = card.window else { return }
        discardPrepared()
        expanded = false
        cardSize = card.bounds.size
        insets = window.safeAreaInsets
        let host = UIHostingController(rootView: content)
        host.view.frame = window.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.isUserInteractionEnabled = false
        host.view.accessibilityElementsHidden = true
        window.insertSubview(host.view, at: 0)
        host.view.layoutIfNeeded()
        prepared = host
        preparedID = id
    }

    // A card that leaves the top disappears after the next card has prepared its page.
    func discardPrepared(for id: AnyHashable) {
        if preparedID == id { discardPrepared() }
    }

    private func discardPrepared() {
        prepared?.view.removeFromSuperview()
        prepared = nil
        preparedID = nil
    }

    fileprivate func pageClosed() { closed += 1 }

    private func host<Content: View>(for content: Content) -> UIViewController {
        guard let host = prepared as? UIHostingController<Content> else { return UIHostingController(rootView: content) }
        discardPrepared()
        host.rootView = content
        host.view.isUserInteractionEnabled = true
        host.view.accessibilityElementsHidden = false
        return host
    }

    func present(_ content: some View) {
        guard page == nil, let source, source.viewIfLoaded?.window != nil,
              source.presentedViewController == nil else { return }
        let controller = CardZoomController(zoom: self, content: host(for: content))
        page = controller
        // The controller runs its own animation, so the page can be pulled or
        // closed before the opening spring has settled.
        source.present(controller, animated: false)
    }

    func close(completion: (() -> Void)? = nil) {
        page?.close(completion: completion)
    }

    // Every card has a slot, and the top one is the source, including its scroll, press and
    // sidebar offsets. A slot on just the top card would outlive a swipe to the next card
    // and could take the source back before it goes.
    struct Source: UIViewControllerRepresentable {
        let zoom: CardZoom
        let isTop: Bool

        func makeUIViewController(context: Context) -> UIViewController {
            let controller = UIViewController()
            controller.view.backgroundColor = .clear
            return controller
        }

        func updateUIViewController(_ controller: UIViewController, context: Context) {
            if isTop { zoom.source = controller }
        }
    }
}

// The closing spring without its bounce. The content keeps to the border all the way home,
// then comes to rest where the border turns back, so only the border bounces.
nonisolated private struct CardZoomRest: CustomAnimation {
    let duration: Double
    let bounce: Double

    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
        let damping = 1 - bounce
        let frequency = 2 * Double.pi / duration
        let damped = frequency * (1 - damping * damping).squareRoot()
        let turn = Double.pi / damped
        guard time < turn else { return nil }
        let overshoot = exp(-damping * frequency * turn)
        let remaining = 1 - Spring(duration: duration, bounce: bounce).value(target: 1.0, time: time)
        // Meets the spring smoothly and reaches zero, at zero speed, at the turn.
        let rest = remaining > overshoot ? remaining : pow(remaining + overshoot, 2) / (4 * overshoot)
        return value.scaled(by: 1 - rest)
    }
}

// An App Store style card page. It has one clipped container and three states:
//   card  - the clip matches the resting card and the content has the card's layout
//   open  - the clip matches the screen
//   pull  - the whole page shrinks around its center while a finger pulls past the top
// Pulling far enough goes straight from the pull to the card, without waiting for release.
final class CardZoomController: UIViewController, UIGestureRecognizerDelegate {
    private enum Phase { case waiting, open, closing }

    // Measured frame by frame from a recording of the App Store's Today cards on an
    // iPhone Duo. One spring moves the page both ways. On the way back it carries the
    // card slightly past its place, then lets it settle.
    private static let pullDistance: CGFloat = 120
    private static let pulledScale: CGFloat = 0.82
    private static let moving = Animation.spring(duration: 0.45, bounce: 0.18)
    private static let resting = Animation(CardZoomRest(duration: 0.45, bounce: 0.18))
    private static let fading = Animation.easeOut(duration: 0.2)

    private let zoom: CardZoom
    private let content: UIViewController
    private let backdrop = UIVisualEffectView()
    private let dimming = UIView()
    private let stage = UIView()
    private let page = UIView()
    // On the way home `anchor` cancels the border's motion and `carrier` moves the content
    // instead. Otherwise both stay at the page's origin.
    private let anchor = UIView()
    private let carrier = UIView()
    private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan))

    private var phase = Phase.waiting
    private var pull: CGFloat = 0
    private var closeActions: [() -> Void] = []

    // The scroll view under the finger, and where in the pan the pull took over from it.
    private weak var scroll: UIScrollView?
    private var pullOrigin: CGFloat?
    private var lastTranslation: CGFloat = 0
    private var fromEdge = false
    private var pinning = false
    private var offsets: [ObjectIdentifier: NSKeyValueObservation] = [:]

    fileprivate init(zoom: CardZoom, content: UIViewController) {
        self.zoom = zoom
        self.content = content
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalPresentationCapturesStatusBarAppearance = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // The inner display can use either portrait orientation. Leave the allowed
    // orientations to the scene and keep its current orientation on presentation.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }

    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        let window = zoom.source?.viewIfLoaded?.window ?? viewIfLoaded?.window
        guard let orientation = window?.windowScene?.effectiveGeometry.interfaceOrientation,
              orientation != .unknown else { return super.preferredInterfaceOrientationForPresentation }
        return orientation
    }

    // MARK: Layout

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        // Resolve the display curvature on the stationary container. The moving
        // page animates its own radius alongside its frame.
        view.cornerConfiguration = .corners(radius: .containerConcentric(minimum: 0))
        backdrop.frame = view.bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(backdrop)
        dimming.frame = view.bounds
        dimming.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        dimming.backgroundColor = .black
        dimming.alpha = 0
        view.addSubview(dimming)
        page.clipsToBounds = true
        page.layer.cornerCurve = .continuous
        page.backgroundColor = zoom.background
        stage.frame = view.bounds
        stage.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(stage)
        stage.addSubview(page)
        addChild(content)
        content.view.autoresizingMask = []
        anchor.anchorPoint = .zero
        carrier.anchorPoint = .zero
        page.addSubview(anchor)
        anchor.addSubview(carrier)
        carrier.addSubview(content.view)
        content.didMove(toParent: self)
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        view.addGestureRecognizer(pan)
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        zoom.insets = view.safeAreaInsets
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard content.view.bounds.size != view.bounds.size else { return }
        // Rotation or a change of display.
        content.view.frame = CGRect(origin: .zero, size: view.bounds.size)
        switch phase {
        case .waiting: showStart()
        case .open: showPage(pull: pull)
        // The card has moved too, so the page cannot finish its old path.
        case .closing: finish()
        }
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        guard phase == .waiting else { return }
        zoom.insets = view.safeAreaInsets
        // Lay out once as the card, exactly over the original, before expanding.
        content.view.frame = CGRect(origin: .zero, size: view.bounds.size)
        zoom.expanded = false
        showStart()
        content.view.layoutIfNeeded()
        // Before the first frame, so the page never shows the system's own top inset.
        observeScrollViews(in: content.view)
    }

    private func showStart() {
        let card = card()
        zoom.cardSize = card?.size
        if let card { showCard(card) } else {
            showPage(pull: 0)
            page.alpha = 0
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // UIKit turns animations off during a presentation that is not animated.
        DispatchQueue.main.async { self.expand() }
    }

    private func expand() {
        guard phase == .waiting else { return }
        phase = .open
        observeScrollViews(in: content.view)
        zoom.lifted = true
        zoom.landing = nil
        zoom.travel = 1
        animate(page.alpha == 0 ? Self.fading : Self.moving) {
            self.zoom.cardSize = nil
            self.zoom.expanded = true
        } views: {
            self.page.alpha = 1
            self.showPage(pull: 0)
        }
        // The screen behind blurs at once, well before the page covers it.
        UIView.animate(withDuration: 0.13, delay: 0, options: .curveEaseOut) { self.showBackdrop(true) }
    }

    // The blur has its own timing, ahead of the page when opening and behind it when closing.
    private func showBackdrop(_ visible: Bool) {
        backdrop.effect = visible ? UIBlurEffect(style: .systemUltraThinMaterial) : nil
        dimming.alpha = visible ? 0.33 : 0
    }

    private struct Card {
        let frame: CGRect
        let size: CGSize
    }

    // The card as it is on screen now, or nil when there is nothing to grow from,
    // such as a closed sidebar after unfolding or with Reduce Motion.
    private func card() -> Card? {
        guard !UIAccessibility.isReduceMotionEnabled,
              let source = zoom.source?.viewIfLoaded, let window = source.window,
              window === view.window, !source.bounds.isEmpty else { return nil }
        // The presentation layers include a press animation that is still running.
        let onScreen = source.layer.presentation().flatMap { layer in
            window.layer.presentation().map { layer.convert(layer.bounds, to: $0) }
        }
        let frame = view.convert(onScreen ?? source.convert(source.bounds, to: window), from: window)
        guard frame.width > 1, frame.intersects(view.bounds) else { return nil }
        return Card(frame: frame, size: source.bounds.size)
    }

    private func showCard(_ card: Card) {
        let scale = card.frame.width / card.size.width
        place(size: card.size, center: CGPoint(x: card.frame.midX, y: card.frame.midY), scale: scale)
        page.cornerConfiguration = .corners(radius: .fixed(zoom.cardRadius))
    }

    private static func scale(pull: CGFloat) -> CGFloat {
        UIAccessibility.isReduceMotionEnabled ? 1 : 1 - (1 - pulledScale) * pull
    }

    private func showPage(pull: CGFloat) {
        self.pull = pull
        let amount = UIAccessibility.isReduceMotionEnabled ? 0 : pull
        let scale = Self.scale(pull: pull)
        place(size: view.bounds.size, center: CGPoint(x: view.bounds.midX, y: view.bounds.midY), scale: 1)
        stage.layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1)
        page.cornerConfiguration = corners(pull: amount, scale: scale)
    }

    private func corners(pull amount: CGFloat, scale: CGFloat) -> UICornerConfiguration {
        // The Duo cover display has asymmetric corners. Asking for .allCorners
        // would apply the largest radius to every corner.
        func radius(_ corner: UIRectCorner) -> UICornerRadius {
            let full = view.effectiveRadius(corner: corner)
            return .fixed((full + (zoom.cardRadius - full) * amount) / scale)
        }
        return .corners(
            topLeftRadius: radius(.topLeft), topRightRadius: radius(.topRight),
            bottomLeftRadius: radius(.bottomLeft), bottomRightRadius: radius(.bottomRight)
        )
    }

    // A pull scales the page's layer, not its view. On the Duo a bar beside the status
    // icons moves, and the safe area changes, as soon as UIKit sees a view leave the
    // screen's edges. Springs animate the view, so they start by taking over the scale.
    private func releaseStage() {
        guard pull > 0 else { return }
        UIView.performWithoutAnimation {
            let scale = Self.scale(pull: pull)
            stage.layer.sublayerTransform = CATransform3DIdentity
            page.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
    }

    // The content always has the full screen's size and starts at the page's top left.
    // SwiftUI moves the hero between its two layouts inside the clip.
    private func place(size: CGSize, center: CGPoint, scale: CGFloat) {
        page.transform = CGAffineTransform(scaleX: scale, y: scale)
        page.bounds = CGRect(origin: .zero, size: size)
        page.center = center
        for view in [anchor, carrier] {
            view.bounds = CGRect(origin: .zero, size: self.view.bounds.size)
            view.center = .zero
        }
        carrier.transform = .identity
        content.view.frame = CGRect(origin: .zero, size: view.bounds.size)
    }

    // The same spring drives the SwiftUI layout and the UIKit clip. Each new spring
    // picks up the position and velocity of the one it replaces.
    private func animate(_ animation: Animation, state: () -> Void, views: @escaping () -> Void) {
        withAnimation(animation, state)
        UIView.animate(animation, changes: views)
    }

    // MARK: Closing

    override func accessibilityPerformEscape() -> Bool {
        close()
        return true
    }

    func close(completion: (() -> Void)? = nil) {
        if let completion { closeActions.append(completion) }
        guard phase == .open else { return }
        phase = .closing
        pullOrigin = nil
        // A rotation may have replaced the scroll views since the page opened.
        observeScrollViews(in: content.view)
        // The return is committed. Release the finger even if it stays down.
        pan.isEnabled = false
        page.isUserInteractionEnabled = false
        if pull > 0 { afterTouch { self.leave() } } else { leave() }
    }

    // While a touch is being delivered, SwiftUI updates the page without animation. A spring
    // started then is merged into that update and lost, so the content jumps to its end.
    private func afterTouch(_ action: @escaping @MainActor @Sendable () -> Void) {
        DispatchQueue.main.async(execute: action)
    }

    private func leave() {
        let card = card()
        hideBar(in: content)
        if let card { land(on: card) } else {
            releaseStage()
            animate(Self.fading) {
                self.zoom.expanded = false
                self.zoom.pull = 0
                self.zoom.travel = 0
            } views: {
                self.page.alpha = 0
            }
        }
        // Stay blurred until the card is nearly home, then clear as it lands.
        let delay = card == nil ? 0 : 0.16
        UIView.animate(withDuration: 0.17, delay: delay, options: .curveLinear) {
            self.showBackdrop(false)
        } completion: { _ in
            // Hand over at the far end of the bounce, where both cards are almost still.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.finish() }
        }
    }

    private func land(on card: Card) {
        // Hand a pull's scale to the content, so the border is a plain rectangle and
        // moves in proportion to its spring.
        UIView.performWithoutAnimation {
            let scale = Self.scale(pull: pull)
            stage.layer.sublayerTransform = CATransform3DIdentity
            page.transform = .identity
            page.bounds.size = CGSize(width: view.bounds.width * scale, height: view.bounds.height * scale)
            page.cornerConfiguration = corners(pull: UIAccessibility.isReduceMotionEnabled ? 0 : pull, scale: 1)
            carrier.transform = CGAffineTransform(scaleX: scale, y: scale)
            stopScrolling(in: content.view)
        }
        let start = page.frame
        let end = card.frame
        let scale = end.width / card.size.width
        withAnimation(Self.moving) {
            zoom.travel = 0
            zoom.landing = .init(
                offset: CGSize(width: start.midX - end.midX, height: start.midY - end.midY),
                scale: CGSize(width: start.width / end.width, height: start.height / end.height)
            )
        }
        UIView.animate(Self.moving) {
            self.page.bounds.size = end.size
            self.page.center = CGPoint(x: end.midX, y: end.midY)
            self.page.cornerConfiguration = .corners(radius: .fixed(zoom.cardRadius * scale))
            self.anchor.center = CGPoint(x: start.minX - end.minX, y: start.minY - end.minY)
        }
        animate(Self.resting) {
            self.zoom.expanded = false
            self.zoom.pull = 0
            self.zoom.cardSize = card.size
        } views: {
            self.carrier.center = CGPoint(x: end.minX - start.minX, y: end.minY - start.minY)
            self.carrier.transform = CGAffineTransform(scaleX: scale, y: scale)
            self.scrollToTop(in: self.content.view)
        }
    }

    // The bar would collapse its buttons into a menu, in view, as the page narrows.
    private func hideBar(in controller: UIViewController) {
        if let navigation = controller as? UINavigationController, let top = navigation.topViewController?.view {
            // Beside the status icons the buttons are outside `navigationBar`, so hide
            // everything around the content.
            UIView.performWithoutAnimation {
                for view in navigation.view.subviews where !top.isDescendant(of: view) { view.alpha = 0 }
            }
        }
        controller.children.forEach(hideBar)
    }

    // A fling that is still running would move the content away again after it lands.
    private func stopScrolling(in view: UIView) {
        if let scroll = view as? UIScrollView {
            scroll.isScrollEnabled = false
            scroll.setContentOffset(scroll.contentOffset, animated: false)
        } else {
            view.subviews.forEach(stopScrolling)
        }
    }

    // The hero slides back to its top on the closing spring. A second column
    // stays where it is and is covered.
    private func scrollToTop(in view: UIView) {
        if let scroll = view as? UIScrollView {
            guard scroll.convert(scroll.bounds, to: content.view).minX < 1 else { return }
            scroll.contentOffset.y = Self.top(of: scroll)
        } else {
            view.subviews.forEach(scrollToTop)
        }
    }

    private func finish() {
        guard phase == .closing, zoom.lifted else { return }
        zoom.lifted = false
        // Let the card draw underneath before the identical page above it fades. The fade
        // shows only where something covers the card, such as under the tab bar.
        DispatchQueue.main.async {
            UIView.animate(withDuration: 0.12) { self.page.alpha = 0 } completion: { _ in
                self.dismiss(animated: false) {
                    self.offsets.removeAll()
                    self.zoom.cardSize = nil
                    self.closeActions.forEach { $0() }
                    self.closeActions.removeAll()
                    self.zoom.pageClosed()
                }
            }
        }
    }

    // MARK: Pulling

    private static func top(of scroll: UIScrollView) -> CGFloat { -scroll.adjustedContentInset.top }

    // The page has no overscroll at the top: the pull takes its place, and a fling
    // stops there. The bottom keeps its normal bounce.
    private func observe(_ scroll: UIScrollView) {
        guard offsets[ObjectIdentifier(scroll)] == nil else { return }
        // The content already pads for `zoom.insets`. Automatic insets would push the
        // content down as soon as the page leaves the screen's edges.
        // An inset applied before this leaves its offset behind, so return to the top.
        let atTop = scroll.contentOffset.y <= Self.top(of: scroll) + 0.5
        scroll.contentInsetAdjustmentBehavior = .never
        if atTop { scroll.contentOffset.y = -scroll.contentInset.top }
        updateBounce(scroll)
        offsets[ObjectIdentifier(scroll)] = scroll.observe(\.contentOffset) { [weak self] scroll, _ in
            MainActor.assumeIsolated { self?.updateBounce(scroll) }
        }
    }

    private func observeScrollViews(in view: UIView) {
        if let scroll = view as? UIScrollView { observe(scroll) } else {
            view.subviews.forEach(observeScrollViews)
        }
    }

    private func updateBounce(_ scroll: UIScrollView) {
        let top = Self.top(of: scroll)
        let offset = scroll.contentOffset.y
        let range = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height - top
        let bounces = range > 0 && offset - top > range / 2
        if scroll.bouncesVertically != bounces { scroll.bouncesVertically = bounces }
        // While pulling, the finger moves the page and the content stays at its top.
        let pinned = pullOrigin != nil && scroll === self.scroll && !fromEdge
        // Setting the offset notifies this observer again, and the scroll view may round
        // the value, so never correct a correction.
        guard !pinning, offset < top - 0.5 || (pinned && offset > top + 0.5) else { return }
        pinning = true
        scroll.contentOffset.y = top
        pinning = false
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        scroll = nil
        var ancestor = touch.view
        while let view = ancestor, view !== page {
            if let candidate = view as? UIScrollView { scroll = candidate }
            ancestor = view.superview
        }
        if let scroll { observe(scroll) }
        return true
    }

    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        guard gesture === pan, phase == .open else { return false }
        let velocity = pan.velocity(in: view)
        fromEdge = abs(velocity.x) > abs(velocity.y)
        guard fromEdge else { return true }
        // Test the touch origin, before the pan exceeded its recognition distance.
        let startX = pan.location(in: view).x - pan.translation(in: view).x
        return startX <= 24 && velocity.x > 0
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        other is UIPanGestureRecognizer
    }

    @objc private func handlePan() {
        guard phase == .open else { return }
        let point = pan.translation(in: view)
        let translation = fromEdge ? point.x : point.y
        switch pan.state {
        case .began:
            lastTranslation = translation
            pullOrigin = fromEdge ? 0 : nil
            track(translation)
        case .changed:
            track(translation)
        case .ended, .cancelled, .failed:
            pullOrigin = nil
            if pull > 0 { afterTouch { self.settle() } }
        default: break
        }
    }

    // One continuous gesture: the content scrolls until it reaches the top, then the
    // same finger shrinks the page. Moving back restores the page, then scrolls again.
    private func track(_ translation: CGFloat) {
        defer { lastTranslation = translation }
        if pullOrigin == nil {
            let atTop = scroll.map { $0.contentOffset.y <= Self.top(of: $0) + 0.5 } ?? true
            guard atTop, translation > lastTranslation else { return }
            pullOrigin = lastTranslation
        }
        guard let origin = pullOrigin else { return }
        let next = min(1, max(0, (translation - origin) / Self.pullDistance))
        if next != pull {
            zoom.pull = next
            showPage(pull: next)
        }
        if next >= 1 {
            close()
        } else if next == 0 && !fromEdge {
            pullOrigin = nil
        }
    }

    private func settle() {
        guard phase == .open, pullOrigin == nil else { return }
        releaseStage()
        animate(Self.moving) {
            self.zoom.pull = 0
        } views: {
            self.showPage(pull: 0)
        }
    }
}
