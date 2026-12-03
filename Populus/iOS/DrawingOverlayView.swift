import UIKit


/// One finger draws or moves a shape. The Pan tool passes touches to MapKit.
final class DrawingOverlayView: UIView {
    var tool: Tool = .freehand {
        didSet { if tool != oldValue { cancel() } }
    }
    var isInteractive = true {
        didSet { if !isInteractive { cancel() } }
    }
    var shapePath: (() -> CGPath?)?
    var onCommit: (([CGPoint]) -> Void)?
    var onMoveBegan: (() -> Void)?
    var onMoveEnded: ((CGSize) -> Void)?

    private let fill = CAShapeLayer()
    private let stroke = CAShapeLayer()
    private var points: [CGPoint] = []
    private var polygon: [CGPoint] = []
    private var start: CGPoint?
    private var movingPath: CGPath?
    var isBusy: Bool { start != nil || !polygon.isEmpty }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        isMultipleTouchEnabled = true
        fill.fillColor = Palette.shape.withAlphaComponent(0.16).cgColor
        fill.fillRule = .evenOdd
        stroke.fillColor = nil
        stroke.strokeColor = UIColor.white.cgColor
        stroke.lineWidth = 3
        stroke.lineJoin = .round
        stroke.lineCap = .round
        stroke.lineDashPattern = [9, 6]
        layer.addSublayer(fill)
        layer.addSublayer(stroke)
        accessibilityLabel = "Drawing area"
        accessibilityHint = "Drag to draw. For polygons, tap points, then tap the first point to close. Select Pan to move or zoom the map."
    }

    required init?(coder: NSCoder) { fatalError() }

    func installGestures() {
        let drag = UIPanGestureRecognizer(target: self, action: #selector(dragged))
        drag.maximumNumberOfTouches = 1
        addGestureRecognizer(drag)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        isInteractive && super.point(inside: point, with: event)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if stroke.frame.size != bounds.size { cancel() }
        fill.frame = bounds
        stroke.frame = bounds
    }

    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        guard tool == .polygon, isInteractive else { return }
        let p = gesture.location(in: self)
        if polygon.count >= 3, let first = polygon.first, hypot(p.x - first.x, p.y - first.y) < 24 {
            finishPolygon()
        } else {
            polygon.append(p)
            let path = CGMutablePath()
            path.addLines(between: polygon)
            for (i, point) in polygon.enumerated() {
                let radius: CGFloat = i == 0 ? 10 : 4
                path.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
            }
            show(path, closed: false)
        }
    }

    @objc private func dragged(_ gesture: UIPanGestureRecognizer) {
        let p = gesture.location(in: self)
        switch gesture.state {
        case .began:
            let delta = gesture.translation(in: self)
            let origin = CGPoint(x: p.x - delta.x, y: p.y - delta.y)
            if polygon.isEmpty, let path = shapePath?(), path.contains(origin) {
                start = origin
                movingPath = path
                onMoveBegan?()
            } else if tool != .polygon {
                start = origin
                points = [origin]
            }
            updateDrag(p)
        case .changed:
            updateDrag(p)
        case .ended:
            updateDrag(p)
            if let start, movingPath != nil {
                onMoveEnded?(CGSize(width: p.x - start.x, height: p.y - start.y))
            } else if start != nil {
                let final = tool == .freehand ? ShapeTools.smoothFreehand(points) : points
                if ShapeTools.isUsable(final) { onCommit?(final) }
            }
            start = nil
            movingPath = nil
            points = []
            show(nil, closed: false)
        case .cancelled, .failed:
            cancel()
        default: break
        }
    }

    private func updateDrag(_ p: CGPoint) {
        guard let start else { return }
        if let path = movingPath {
            var transform = CGAffineTransform(translationX: p.x - start.x, y: p.y - start.y)
            show(path.copy(using: &transform), closed: true)
        } else if tool == .freehand {
            if let last = points.last, hypot(p.x - last.x, p.y - last.y) >= 2 { points.append(p) }
            show(ShapeTools.path(points, closed: false), closed: false)
        } else {
            points = ShapeTools.shape(tool, from: start, to: p, shift: false, alt: false)
            show(ShapeTools.path(points, closed: true), closed: true)
        }
    }

    private func finishPolygon() {
        let ring = ShapeTools.densify(polygon)
        polygon = []
        if ShapeTools.isUsable(ring) { onCommit?(ring) }
        show(nil, closed: false)
    }

    func cancel() {
        if movingPath != nil { onMoveEnded?(.zero) }
        start = nil
        movingPath = nil
        points = []
        polygon = []
        show(nil, closed: false)
    }

    private func show(_ path: CGPath?, closed: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        stroke.path = path
        fill.path = closed ? path : nil
        CATransaction.commit()
    }
}
