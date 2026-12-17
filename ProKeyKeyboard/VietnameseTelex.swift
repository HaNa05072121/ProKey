import Foundation

class VietnameseTelex {
    private static let toneMarks: [Character: Int] = ["s": 1, "f": 2, "r": 3, "x": 4, "j": 5]
    
    private static let vowelTable: [Character: [Character]] = [
        "a": ["a", "á", "à", "ả", "ã", "ạ"],
        "ă": ["ă", "ắ", "ằ", "ẳ", "ẵ", "ặ"],
        "â": ["â", "ấ", "ầ", "ẩ", "ẫ", "ậ"],
        "e": ["e", "é", "è", "ẻ", "ẽ", "ẹ"],
        "ê": ["ê", "ế", "ề", "ể", "ễ", "ệ"],
        "i": ["i", "í", "ì", "ỉ", "ĩ", "ị"],
        "o": ["o", "ó", "ò", "ỏ", "õ", "ọ"],
        "ô": ["ô", "ố", "ồ", "ổ", "ỗ", "ộ"],
        "ơ": ["ơ", "ớ", "ờ", "ở", "ỡ", "ợ"],
        "u": ["u", "ú", "ù", "ủ", "ũ", "ụ"],
        "ư": ["ư", "ứ", "ừ", "ử", "ữ", "ự"],
        "y": ["y", "ý", "ỳ", "ỷ", "ỹ", "ỵ"]
    ]
    
    static func process(word: String, input: String) -> (newWord: String, replaced: Bool) {
        guard let key = input.lowercased().first, !word.isEmpty else {
            return (word + input, false)
        }
        
        var chars = Array(word)
        let isUpperInput = input.first?.isUppercase ?? false
        
        // Xóa dấu bằng phím z
        if key == "z" {
            var changed = false
            for i in 0..<chars.count {
                let (base, tone, isCap) = decompose(chars[i])
                if tone != 0 {
                    chars[i] = compose(base: base, tone: 0, isUpper: isCap)
                    changed = true
                }
            }
            return changed ? (String(chars), true) : (word + input, false)
        }
        
        // Dấu thanh (s, f, r, x, j)
        if let newTone = toneMarks[key] {
            if let targetIdx = findToneTargetIndex(in: chars) {
                let (base, currentTone, isCap) = decompose(chars[targetIdx])
                if currentTone == newTone {
                    chars[targetIdx] = compose(base: base, tone: 0, isUpper: isCap)
                    return (String(chars) + input, true)
                } else {
                    for i in 0..<chars.count {
                        let (b, t, c) = decompose(chars[i])
                        if t != 0 { chars[i] = compose(base: b, tone: 0, isUpper: c) }
                    }
                    chars[targetIdx] = compose(base: base, tone: newTone, isUpper: isCap)
                    return (String(chars), true)
                }
            }
        }
        
        // dd -> đ
        if key == "d" {
            for i in stride(from: chars.count - 1, through: 0, by: -1) {
                let lower = chars[i].lowercased().first!
                if lower == "d" {
                    chars[i] = chars[i].isUppercase ? "Đ" : "đ"
                    return (String(chars), true)
                } else if lower == "đ" {
                    chars[i] = chars[i].isUppercase ? "D" : "d"
                    return (String(chars) + input, true)
                }
            }
        }
        
        // aa, ee, oo -> â, ê, ô
        if ["a", "e", "o"].contains(key) {
            let targetMap: [Character: Character] = ["a": "â", "e": "ê", "o": "ô"]
            let upgradedBase = targetMap[key]!
            for i in stride(from: chars.count - 1, through: 0, by: -1) {
                let (base, tone, isCap) = decompose(chars[i])
                if base == key {
                    chars[i] = compose(base: upgradedBase, tone: tone, isUpper: isCap)
                    return (rebalanceTone(in: chars), true)
                } else if base == upgradedBase {
                    chars[i] = compose(base: key, tone: tone, isUpper: isCap)
                    return (String(chars) + input, true)
                }
            }
        }
        
        // w -> ă, ơ, ư
        if key == "w" {
            let wMap: [Character: Character] = ["a": "ă", "o": "ơ", "u": "ư"]
            let revMap: [Character: Character] = ["ă": "a", "ơ": "o", "ư": "u"]
            
            if chars.count >= 2 {
                for i in 0..<(chars.count - 1) {
                    let (b1, t1, c1) = decompose(chars[i])
                    let (b2, t2, c2) = decompose(chars[i+1])
                    if b1 == "u" && b2 == "o" {
                        chars[i] = compose(base: "ư", tone: t1, isUpper: c1)
                        chars[i+1] = compose(base: "ơ", tone: t2, isUpper: c2)
                        return (rebalanceTone(in: chars), true)
                    }
                }
            }
            
            for i in stride(from: chars.count - 1, through: 0, by: -1) {
                let (base, tone, isCap) = decompose(chars[i])
                if let nextBase = wMap[base] {
                    chars[i] = compose(base: nextBase, tone: tone, isUpper: isCap)
                    return (rebalanceTone(in: chars), true)
                } else if let origBase = revMap[base] {
                    chars[i] = compose(base: origBase, tone: tone, isUpper: isCap)
                    return (String(chars) + input, true)
                }
            }
        }
        
        return (word + (isUpperInput ? input.uppercased() : input), false)
    }
    
    private static func findToneTargetIndex(in chars: [Character]) -> Int? {
        var vowelIndices: [Int] = []
        for (i, ch) in chars.enumerated() {
            let (base, _, _) = decompose(ch)
            if vowelTable[base] != nil {
                if base == "u" && i > 0 && chars[i-1].lowercased() == "q" { continue }
                if base == "i" && i > 0 && chars[i-1].lowercased() == "g" && i + 1 < chars.count {
                    let (nextB, _, _) = decompose(chars[i+1])
                    if vowelTable[nextB] != nil { continue }
                }
                vowelIndices.append(i)
            }
        }
        
        guard !vowelIndices.isEmpty else { return nil }
        if vowelIndices.count == 1 { return vowelIndices[0] }
        
        let specialVowels: Set<Character> = ["â", "ă", "ê", "ô", "ơ", "ư"]
        for idx in vowelIndices {
            let (base, _, _) = decompose(chars[idx])
            if specialVowels.contains(base) { return idx }
        }
        
        if vowelIndices.count == 2 {
            let lastVowelIdx = vowelIndices[1]
            let hasTrailingConsonant = lastVowelIdx < chars.count - 1
            return hasTrailingConsonant ? vowelIndices[1] : vowelIndices[0]
        }
        
        return vowelIndices[1]
    }
    
    private static func rebalanceTone(in chars: [Character]) -> String {
        var mutable = chars
        var activeTone = 0
        for i in 0..<mutable.count {
            let (b, t, c) = decompose(mutable[i])
            if t != 0 {
                activeTone = t
                mutable[i] = compose(base: b, tone: 0, isUpper: c)
            }
        }
        if activeTone != 0, let target = findToneTargetIndex(in: mutable) {
            let (b, _, c) = decompose(mutable[target])
            mutable[target] = compose(base: b, tone: activeTone, isUpper: c)
        }
        return String(mutable)
    }
    
    private static func decompose(_ ch: Character) -> (base: Character, tone: Int, isUpper: Bool) {
        let isUpper = ch.isUppercase
        let lower = ch.lowercased().first!
        for (base, variants) in vowelTable {
            if let idx = variants.firstIndex(of: lower) {
                return (base, idx, isUpper)
            }
        }
        return (lower, 0, isUpper)
    }
    
    private static func compose(base: Character, tone: Int, isUpper: Bool) -> Character {
        let result = vowelTable[base]?[tone] ?? base
        return isUpper ? result.uppercased().first! : result
    }
}
