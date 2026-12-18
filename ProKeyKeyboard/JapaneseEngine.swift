import Foundation

struct JapaneseEngine {
    enum Mode {
        case hiragana
        case katakana
    }
    
    static let romajiToHiragana: [String: String] = [
        "a": "あ", "i": "い", "u": "う", "e": "え", "o": "お",
        "ka": "か", "ki": "き", "ku": "く", "ke": "け", "ko": "こ",
        "sa": "さ", "shi": "し", "si": "し", "su": "す", "se": "せ", "so": "そ",
        "ta": "た", "chi": "ち", "ti": "ち", "tsu": "つ", "tu": "つ", "te": "て", "to": "と",
        "na": "な", "ni": "に", "nu": "ぬ", "ne": "ね", "no": "の",
        "ha": "は", "hi": "ひ", "fu": "ふ", "hu": "ふ", "he": "へ", "ho": "ほ",
        "ma": "ま", "mi": "み", "mu": "む", "me": "め", "mo": "も",
        "ya": "や", "yu": "ゆ", "yo": "よ",
        "ra": "ら", "ri": "り", "ru": "る", "re": "れ", "ro": "ろ",
        "wa": "わ", "wo": "を", "nn": "ん",
        "ga": "が", "gi": "ぎ", "gu": "ぐ", "ge": "げ", "go": "ご",
        "za": "ざ", "ji": "じ", "zi": "じ", "zu": "ず", "ze": "ぜ", "zo": "ぞ",
        "da": "だ", "di": "ぢ", "du": "づ", "de": "で", "do": "ど",
        "ba": "ば", "bi": "び", "bu": "ぶ", "be": "べ", "bo": "ぼ",
        "pa": "ぱ", "pi": "ぴ", "pu": "ぷ", "pe": "ぺ", "po": "ぽ",
        "kya": "きゃ", "kyu": "きゅ", "kyo": "きょ",
        "sha": "しゃ", "shu": "しゅ", "sho": "しょ",
        "cha": "ちゃ", "chu": "ちゅ", "cho": "ちょ",
        "nya": "にゃ", "nyu": "にゅ", "nyo": "にょ",
        "hya": "ひゃ", "hyu": "ひゅ", "hyo": "ひょ",
        "mya": "みゃ", "myu": "みゅ", "myo": "みょ",
        "rya": "りゃ", "ryu": "りゅ", "ryo": "りょ",
        "gya": "ぎゃ", "gyu": "ぎゅ", "gyo": "ぎょ",
        "ja": "じゃ", "ju": "じゅ", "jo": "じょ",
        "bya": "びゃ", "byu": "びゅ", "byo": "びょ",
        "pya": "ぴゃ", "pyu": "ぴゅ", "pyo": "ぴょ",
        "-": "ー"
    ]
    
    static func processRomaji(buffer: String, newChar: Character, mode: Mode) -> (output: String, remainingBuffer: String) {
        let lower = newChar.lowercased()
        let combined = buffer + lower
        
        if combined.count >= 2 {
            let chars = Array(combined)
            let prev = chars[chars.count - 2]
            let curr = chars[chars.count - 1]
            let consonants = "bcdfghjklmpqrstvwxyz"
            if prev == curr && consonants.contains(prev) && prev != "n" {
                let smallTsu = (mode == .hiragana) ? "っ" : "ッ"
                return (smallTsu, String(curr))
            }
        }
        
        if combined.count >= 2 {
            let chars = Array(combined)
            if chars[chars.count - 2] == "n" {
                let next = chars[chars.count - 1]
                if !"aiueoyn".contains(next) {
                    let nChar = (mode == .hiragana) ? "ん" : "ン"
                    let nextRes = processRomaji(buffer: "", newChar: next, mode: mode)
                    return (nChar + nextRes.output, nextRes.remainingBuffer)
                }
            }
        }
        
        if let hira = romajiToHiragana[combined] {
            let finalStr = (mode == .hiragana) ? hira : toKatakana(hira)
            return (finalStr, "")
        }
        
        if combined.count > 3 {
            let dropped = String(combined.dropFirst())
            if let hira = romajiToHiragana[dropped] {
                let finalStr = (mode == .hiragana) ? hira : toKatakana(hira)
                return (finalStr, "")
            }
            return (String(combined.first!), dropped)
        }
        
        return ("", combined)
    }
    
    static func toKatakana(_ text: String) -> String {
        let mutable = NSMutableString(string: text) as CFMutableString
        CFStringTransform(mutable, nil, kCFStringTransformHiraganaKatakana, false)
        return mutable as String
    }
    
    static func toFullWidth(_ text: String) -> String {
        let mutable = NSMutableString(string: text) as CFMutableString
        CFStringTransform(mutable, nil, kCFStringTransformFullwidthHalfwidth, true)
        return mutable as String
    }
    
    static func toHalfWidth(_ text: String) -> String {
        let mutable = NSMutableString(string: text) as CFMutableString
        CFStringTransform(mutable, nil, kCFStringTransformFullwidthHalfwidth, false)
        return mutable as String
    }
    
    static func fetchKanjiCandidates(for hiragana: String, completion: @escaping ([String]) -> Void) {
        let trimmed = hiragana.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://google.com|ja&text=\(encoded)") else {
            completion([])
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [Any],
                  let firstGroup = json.first as? [Any],
                  firstGroup.count >= 2,
                  let candidates = firstGroup[1] as? [String] else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            DispatchQueue.main.async {
                completion(candidates)
            }
        }.resume()
    }
}
