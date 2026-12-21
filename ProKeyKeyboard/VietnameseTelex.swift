import Foundation

struct VietnameseTelex {
    static let vowelMap: [Character: [Character]] = [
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
    
    static let toneKeys: [Character: Int] = [
        "s": 1, "f": 2, "r": 3, "x": 4, "j": 5
    ]
    
    private static func splitPrefixAndActiveWord(_ text: String) -> (prefix: String, word: String) {
        let allVietnameseLetters = "aăâbcdđeêghiklmnoôơpqrstuưvxyfwzj"
        var wordChars: [Character] = []
        var splitIndex = text.endIndex
        
        var idx = text.endIndex
        while idx > text.startIndex {
            idx = text.index(before: idx)
            let ch = text[idx]
            let lower = Character(ch.lowercased())
            if allVietnameseLetters.contains(lower) || decompose(ch) != nil {
                wordChars.insert(ch, at: 0)
                splitIndex = idx
            } else {
                break
            }
        }
        
        let prefix = String(text[..<splitIndex])
        return (prefix, String(wordChars))
    }
    
    static func process(currentWord: String, inputChar: Character) -> String {
        let (prefix, activeWord) = splitPrefixAndActiveWord(currentWord)
        let processed = processSingleWord(currentWord: activeWord, inputChar: inputChar)
        return prefix + processed
    }

    private static func processSingleWord(currentWord: String, inputChar: Character) -> String {
        let lowerInput = Character(inputChar.lowercased())
        let isUpper = inputChar.isUppercase
        
        if lowerInput == "w" {
            if currentWord.isEmpty {
                return isUpper ? "Ư" : "ư"
            }
            if let lastChar = currentWord.last {
                let lowerLast = Character(lastChar.lowercased())
                if lowerLast == "ư" {
                    var res = currentWord
                    res.removeLast()
                    return res + (isUpper ? "W" : "w")
                }
                let allVowels = "aăâeêioôơuưy"
                if !allVowels.contains(lowerLast) && lowerLast.isLetter {
                    return currentWord + (isUpper ? "Ư" : "ư")
                }
            }
        }
        
        var chars = Array(currentWord)
        guard !chars.isEmpty else {
            return String(inputChar)
        }
        
        if lowerInput == "d" {
            if let lastIdx = chars.indices.last {
                let lastLower = Character(chars[lastIdx].lowercased())
                if lastLower == "d" {
                    chars[lastIdx] = chars[lastIdx].isUppercase ? "Đ" : "đ"
                    return String(chars)
                } else if lastLower == "đ" {
                    chars[lastIdx] = chars[lastIdx].isUppercase ? "D" : "d"
                    return String(chars) + String(inputChar)
                }
            }
        }
        
        if lowerInput == "z" {
            var changed = false
            for i in chars.indices.reversed() {
                if let (base, tone) = decompose(chars[i]), tone > 0 {
                    chars[i] = applyCase(to: base, isUpper: chars[i].isUppercase)
                    changed = true
                    break
                }
            }
            return changed ? String(chars) : currentWord + String(inputChar)
        }

        if ["a", "e", "o", "w"].contains(lowerInput) {
            for i in chars.indices.reversed() {
                if let (base, tone) = decompose(chars[i]) {
                    var newBase: Character? = nil
                    if lowerInput == "a" && base == "a" { newBase = "â" }
                    else if lowerInput == "a" && base == "â" { newBase = "a" }
                    else if lowerInput == "e" && base == "e" { newBase = "ê" }
                    else if lowerInput == "e" && base == "ê" { newBase = "e" }
                    else if lowerInput == "o" && base == "o" { newBase = "ô" }
                    else if lowerInput == "o" && base == "ô" { newBase = "o" }
                    else if lowerInput == "w" {
                        if base == "a" { newBase = "ă" }
                        else if base == "ă" { newBase = "a" }
                        else if base == "o" { newBase = "ơ" }
                        else if base == "ơ" { newBase = "o" }
                        else if base == "u" { newBase = "ư" }
                        else if base == "ư" { newBase = "u" }
                    }
                    
                    if let nb = newBase {
                        if nb == base {
                            chars[i] = compose(base: nb, tone: tone, isUpper: chars[i].isUppercase)
                            return String(chars) + String(inputChar)
                        } else {
                            chars[i] = compose(base: nb, tone: tone, isUpper: chars[i].isUppercase)
                            return String(chars)
                        }
                    }
                } else {
                    break
                }
            }
        }
        
        if let targetTone = toneKeys[lowerInput] {
            var vowelIndices: [Int] = []
            for i in chars.indices {
                if decompose(chars[i]) != nil {
                    vowelIndices.append(i)
                }
            }
            
            if !vowelIndices.isEmpty {
                let targetIdx = findMainVowelIndex(chars: chars, vowelIndices: vowelIndices)
                if let (base, currentTone) = decompose(chars[targetIdx]) {
                    if currentTone == targetTone {
                        chars[targetIdx] = compose(base: base, tone: 0, isUpper: chars[targetIdx].isUppercase)
                        return String(chars) + String(inputChar)
                    } else {
                        for idx in vowelIndices {
                            if let (b, _) = decompose(chars[idx]) {
                                chars[idx] = compose(base: b, tone: 0, isUpper: chars[idx].isUppercase)
                            }
                        }
                        chars[targetIdx] = compose(base: base, tone: targetTone, isUpper: chars[targetIdx].isUppercase)
                        return String(chars)
                    }
                }
            }
        }
        
        return currentWord + String(inputChar)
    }

    private static func decompose(_ char: Character) -> (Character, Int)? {
        let lower = Character(char.lowercased())
        for (base, variants) in vowelMap {
            if let idx = variants.firstIndex(of: lower) {
                return (base, idx)
            }
        }
        return nil
    }
    
    private static func compose(base: Character, tone: Int, isUpper: Bool) -> Character {
        guard let variants = vowelMap[base], tone >= 0, tone < variants.count else {
            return base
        }
        return applyCase(to: variants[tone], isUpper: isUpper)
    }
    
    private static func applyCase(to char: Character, isUpper: Bool) -> Character {
        return isUpper ? Character(char.uppercased()) : char
    }
    
    private static func findMainVowelIndex(chars: [Character], vowelIndices: [Int]) -> Int {
        if vowelIndices.count == 1 {
            return vowelIndices[0]
        }
        for idx in vowelIndices {
            if let (base, _) = decompose(chars[idx]), ["ă", "â", "ê", "ô", "ơ", "ư"].contains(base) {
                return idx
            }
        }
        let lastVowelIdx = vowelIndices.last!
        if lastVowelIdx < chars.count - 1 {
            return lastVowelIdx
        }
        if vowelIndices.count >= 2 {
            let firstIdx = vowelIndices[0]
            if firstIdx > 0 {
                let prev = Character(chars[firstIdx - 1].lowercased())
                let firstBase = decompose(chars[firstIdx])?.0
                if (prev == "q" && firstBase == "u") || (prev == "g" && firstBase == "i") {
                    return vowelIndices[1]
                }
            }
            return vowelIndices[vowelIndices.count - 2]
        }
        return lastVowelIdx
    }
}

