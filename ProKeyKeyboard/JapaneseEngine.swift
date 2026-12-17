import Foundation

enum InputLangMode: String {
    case vn = "VN"
    case hiragana = "あ"
    case katakana = "ア"
}

class JapaneseEngine {
    private static let map: [String: String] = [
        "kya":"きゃ","kyu":"きゅ","kyo":"きょ","sha":"しゃ","shu":"しゅ","sho":"しょ",
        "cha":"ちゃ","chu":"ちゅ","cho":"ちょ","nya":"にゃ","nyu":"にゅ","nyo":"にょ",
        "hya":"ひゃ","hyu":"ひゅ","hyo":"ひょ","mya":"みゃ","myu":"みゅ","myo":"みょ",
        "rya":"りゃ","ryu":"りゅ","ryo":"りょ","gya":"ぎゃ","gyu":"ぎゅ","gyo":"ぎょ",
        "ja":"じゃ","ju":"じゅ","jo":"じょ","bya":"びゃ","byu":"びゅ","byo":"びょ",
        "pya":"ぴゃ","pyu":"ぴゅ","pyo":"ぴょ","tsu":"つ","chi":"ち","shi":"し","fu":"ふ",
        "ka":"か","ki":"き","ku":"く","ke":"け","ko":"こ",
        "sa":"さ","su":"す","se":"せ","so":"そ",
        "ta":"た","te":"て","to":"と",
        "na":"な","ni":"に","nu":"ぬ","ne":"ね","no":"の",
        "ha":"は","hi":"ひ","he":"へ","ho":"ほ",
        "ma":"ま","mi":"み","mu":"む","me":"め","mo":"も",
        "ya":"や","yu":"ゆ","yo":"よ",
        "ra":"ら","ri":"り","ru":"る","re":"れ","ro":"ろ",
        "wa":"わ","wo":"を","nn":"ん",
        "ga":"が","gi":"ぎ","gu":"ぐ","ge":"げ","go":"ご",
        "za":"ざ","ji":"じ","zu":"ず","ze":"ぜ","zo":"ぞ",
        "da":"だ","di":"ぢ","du":"づ","de":"で","do":"ど",
        "ba":"ば","bi":"び","bu":"ぶ","be":"べ","bo":"ぼ",
        "pa":"ぱ","pi":"ぴ","pu":"ぷ","pe":"ぺ","po":"ぽ",
        "a":"あ","i":"い","u":"う","e":"え","o":"お"
    ]
    
    static func process(buffer: String, toKatakana: Bool) -> String {
        var res = buffer.lowercased()
        // Xử lý âm ngắt (vd: kk -> っk, tt -> っと)
        let consonants = "kstnhmyrwgzdbp"
        for c in consonants {
            let pair = "\(c)\(c)"
            if res.contains(pair) && c != "n" {
                res = res.replacingOccurrences(of: pair, with: "っ\(c)")
            }
        }
        // Sắp xếp khóa dài trước (3 ký tự -> 2 -> 1)
        for key in map.keys.sorted(by: { $0.count > $1.count }) {
            if let kana = map[key] {
                res = res.replacingOccurrences(of: key, with: kana)
            }
        }
        if toKatakana {
            res = res.applyingTransform(.hiraganaToKatakana, reverse: false) ?? res
        }
        return res
    }
    
    static func toFullWidth(_ text: String) -> String {
        text.applyingTransform(.fullwidthToHalfwidth, reverse: true) ?? text
    }
    
    static func toHalfWidth(_ text: String) -> String {
        text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
    }
}
