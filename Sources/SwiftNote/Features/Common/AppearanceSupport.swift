import AppKit

/// 跟随系统外观的取色支持。
///
/// 核心坑：`layer.backgroundColor = NSColor.xxx.cgColor` **只解析一次**。
/// 动态色（`controlBackgroundColor` 之类）在赋值那一刻就被折算成固定的 RGBA，
/// 之后系统从浅色切到深色，图层仍是白天的颜色 —— 表现为「标题栏变暗了，
/// 但标签栏、状态栏、搜索栏还是亮的」。
///
/// 规矩：凡是把 NSColor 写进 CALayer 的地方，都走 `setDynamicLayerBackground`；
/// 对应视图在 `viewDidChangeEffectiveAppearance` 里调 `refreshDynamicLayerBackgrounds()`。
private var dynamicBackgroundKey: UInt8 = 0

extension NSView {
    /// 动态色 → CGColor。必须在 `performAsCurrentDrawingAppearance` 里解析：
    /// 没有外观上下文时 `NSColor.xxx.cgColor` 会按 aqua 折算，切到暗色也拿到白。
    private func resolvedCGColor(_ color: NSColor) -> CGColor {
        var resolved: CGColor?
        effectiveAppearance.performAsCurrentDrawingAppearance {
            resolved = color.cgColor
        }
        return resolved ?? color.cgColor
    }

    /// 给图层铺动态色，并记住原始色值以便外观切换后重新解析
    func setDynamicLayerBackground(_ color: NSColor) {
        wantsLayer = true
        layer?.backgroundColor = resolvedCGColor(color)
        objc_setAssociatedObject(self, &dynamicBackgroundKey, color,
                                 .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    /// 重新解析自己这一层登记过的动态色
    func refreshDynamicLayerBackground() {
        guard let color = objc_getAssociatedObject(self, &dynamicBackgroundKey) as? NSColor else { return }
        layer?.backgroundColor = resolvedCGColor(color)
    }

    /// 自身与子树里所有登记过的动态图层色一起刷新（开销只跟「登记过的视图数」有关）
    func refreshDynamicLayerBackgrounds() {
        refreshDynamicLayerBackground()
        for sub in subviews { sub.refreshDynamicLayerBackgrounds() }
    }

    /// 自绘视图在 appearance 变化后必须重绘：layer 缓存的是旧外观下画出来的像素
    func needsDisplayRecursively() {
        needsDisplay = true
        for sub in subviews { sub.needsDisplayRecursively() }
    }

    /// 在最底层铺一块跟随外观的底色（contentView 是系统实例，没法 override 外观回调）
    @discardableResult
    func installAppearanceBackground(_ color: NSColor) -> AppearanceBackgroundView {
        let bg = AppearanceBackgroundView(color: color)
        bg.frame = bounds
        bg.autoresizingMask = [.width, .height]
        addSubview(bg, positioned: .below, relativeTo: nil)
        return bg
    }
}

/// 窗口底色视图：`contentView` 是系统给的实例，无法 override 外观回调，
/// 用一块铺满的最底层视图承担背景色
final class AppearanceBackgroundView: NSView {
    init(color: NSColor) {
        super.init(frame: .zero)
        setDynamicLayerBackground(color)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        refreshDynamicLayerBackgrounds()
    }
}
