import Foundation

/// 状态栏右下角的字数统计。
///
/// 口径说明：按 **UTF-16 单元**计（等于 `NSString.length`、JavaScript `length`、
/// NSTextView 的 `textStorage.length`）。这样才能做到「每次键入 O(1)」——
/// 逐字符数 grapheme cluster 在 4MB 文档上要几十毫秒，会拖慢输入。
/// 代价是 BMP 外的字符（emoji、少数生僻字）按 2 计，因此对外文案用「字符」而不是「字」。
public enum TextStatistics {
    public static func characterCount(_ text: String) -> Int {
        (text as NSString).length
    }

    /// 千分位分组：1234567 → "1,234,567"。不用 NumberFormatter 是避免 Locale 差异
    /// 让测试与界面在不同环境下给出不同写法（某些地区分组符是空格或点号）。
    public static func grouped(_ value: Int) -> String {
        let negative = value < 0
        var digits = String(negative ? -value : value)
        var parts: [String] = []
        while digits.count > 3 {
            let cut = digits.index(digits.endIndex, offsetBy: -3)
            parts.insert(String(digits[cut...]), at: 0)
            digits = String(digits[..<cut])
        }
        parts.insert(digits, at: 0)
        return (negative ? "-" : "") + parts.joined(separator: ",")
    }

    /// 状态栏展示文案；空文档显示 "0 字符"（有文档但空，和「没文档」要区分）
    public static func displayText(for count: Int) -> String {
        grouped(count) + " 字符"
    }
}
