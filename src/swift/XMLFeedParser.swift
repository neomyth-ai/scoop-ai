import Foundation

struct RawXMLFeedEntry: Sendable {
    var title: String = ""
    var link: String = ""
    var summary: String = ""
    var pubDate: String = ""
    var author: String = ""
    var imageURL: String? = nil
    var sourceTitle: String = ""
    var categories: [String] = []
}

final class XMLFeedParser: NSObject, XMLParserDelegate {
    private var entries: [RawXMLFeedEntry] = []
    private var currentEntry: RawXMLFeedEntry?
    private var currentElement: String = ""
    private var currentText: String = ""
    private var isAtom = false

    func parse(data: Data) -> [RawXMLFeedEntry] {
        entries = []
        currentEntry = nil
        currentElement = ""
        currentText = ""
        isAtom = false

        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldResolveExternalEntities = false
        parser.parse()
        return entries
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        let lower = elementName.lowercased()
        currentElement = lower
        currentText = ""

        if lower == "feed" {
            isAtom = true
        } else if lower == "item" || lower == "entry" {
            currentEntry = RawXMLFeedEntry()
        } else if currentEntry != nil {
            if lower == "link", let href = attributeDict["href"], !href.isEmpty {
                let rel = attributeDict["rel"]?.lowercased() ?? "alternate"
                if rel == "alternate" || currentEntry?.link.isEmpty == true {
                    currentEntry?.link = href
                }
            } else if lower == "media:content" || lower == "media:thumbnail" || lower == "enclosure" || lower == "itunes:image" {
                let rawURL = attributeDict["url"] ?? attributeDict["href"]
                if let raw = rawURL, !raw.isEmpty {
                    let url = Self.cleanImageURL(raw)
                    let type = attributeDict["type"]?.lowercased() ?? ""
                    let medium = attributeDict["medium"]?.lowercased() ?? ""
                    if medium == "image" || type.contains("image") || (type.isEmpty && Self.looksLikeImageURL(url)) {
                        if currentEntry?.imageURL == nil {
                            currentEntry?.imageURL = url
                        }
                    }
                }
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if let str = String(data: CDATABlock, encoding: .utf8) {
            currentText += str
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let lower = elementName.lowercased()
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        if lower == "item" || lower == "entry" {
            if let entry = currentEntry, !entry.title.isEmpty, !entry.link.isEmpty {
                entries.append(entry)
            }
            currentEntry = nil
            currentText = ""
            return
        }

        guard var entry = currentEntry else {
            currentText = ""
            return
        }

        switch lower {
        case "title":
            if entry.title.isEmpty { entry.title = trimmed }
        case "link":
            if entry.link.isEmpty && !trimmed.isEmpty { entry.link = trimmed }
        case "description", "summary", "content", "content:encoded":
            if entry.imageURL == nil {
                entry.imageURL = Self.extractFirstImageURL(fromHTML: trimmed)
            }
            if entry.summary.isEmpty || (lower == "description" && trimmed.count > entry.summary.count) {
                entry.summary = trimmed
            }
        case "pubdate", "published", "updated", "dc:date":
            if entry.pubDate.isEmpty { entry.pubDate = trimmed }
        case "author", "dc:creator", "name":
            if entry.author.isEmpty && !trimmed.isEmpty { entry.author = trimmed }
        case "source":
            if !trimmed.isEmpty { entry.sourceTitle = trimmed }
        case "category":
            if !trimmed.isEmpty { entry.categories.append(trimmed) }
        default:
            break
        }

        currentEntry = entry
        currentText = ""
    }

    static func extractFirstImageURL(fromHTML html: String) -> String? {
        let patterns = [
            #"<img[^>]+src=[\"']([^\"']+)[\"']"#,
            #"<img[^>]+data-src=[\"']([^\"']+)[\"']"#
        ]
        let range = NSRange(html.startIndex..., in: html)
        for pat in patterns {
            guard let regex = try? NSRegularExpression(pattern: pat, options: .caseInsensitive) else { continue }
            let matches = regex.matches(in: html, options: [], range: range)
            for match in matches where match.numberOfRanges > 1 {
                guard let urlRange = Range(match.range(at: 1), in: html) else { continue }
                let found = cleanImageURL(String(html[urlRange]))
                let lower = found.lowercased()
                if (lower.hasPrefix("http://") || lower.hasPrefix("https://"))
                    && !lower.contains("pixel.")
                    && !lower.contains("1x1")
                    && !lower.contains("gravatar.com/avatar")
                    && !lower.contains("feedburner")
                    && !lower.hasSuffix(".svg") {
                    return found
                }
            }
        }
        return nil
    }

    static func cleanImageURL(_ raw: String) -> String {
        return raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#038;", with: "&")
            .replacingOccurrences(of: "&#38;", with: "&")
    }

    static func looksLikeImageURL(_ url: String) -> Bool {
        let lower = url.lowercased()
        return lower.contains(".jpg") || lower.contains(".jpeg") || lower.contains(".png") || lower.contains(".webp") || lower.contains("image") || lower.contains("uploads/")
    }

    static func cleanHTML(_ raw: String) -> String {
        var str = raw
        // Strip script/style blocks first
        if let blockRegex = try? NSRegularExpression(pattern: "<(script|style)[^>]*>[\\s\\S]*?</\\1>", options: .caseInsensitive) {
            str = blockRegex.stringByReplacingMatches(in: str, range: NSRange(str.startIndex..., in: str), withTemplate: " ")
        }
        // Strip HTML tags
        if let tagRegex = try? NSRegularExpression(pattern: "<[^>]+>", options: []) {
            str = tagRegex.stringByReplacingMatches(in: str, range: NSRange(str.startIndex..., in: str), withTemplate: " ")
        }
        // Decode common HTML entities
        let entities: [(String, String)] = [
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;", "\""),
            ("&#39;", "'"),
            ("&apos;", "'"),
            ("&nbsp;", " "),
            ("&mdash;", "—"),
            ("&ndash;", "–"),
            ("&hellip;", "…"),
            ("&rsquo;", "’"),
            ("&lsquo;", "‘"),
            ("&rdquo;", "”"),
            ("&ldquo;", "“"),
            ("&#8217;", "’"),
            ("&#8216;", "‘"),
            ("&#8220;", "“"),
            ("&#8221;", "”"),
            ("&#8211;", "–"),
            ("&#8212;", "—"),
            ("&#038;", "&")
        ]
        for (k, v) in entities {
            str = str.replacingOccurrences(of: k, with: v)
        }
        // Collapse whitespace
        if let wsRegex = try? NSRegularExpression(pattern: "\\s+", options: []) {
            str = wsRegex.stringByReplacingMatches(in: str, range: NSRange(str.startIndex..., in: str), withTemplate: " ")
        }
        return str.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func parseDate(_ raw: String) -> Double {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return Date().timeIntervalSince1970 - 3600 }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: trimmed) { return d.timeIntervalSince1970 }

        let isoBasic = ISO8601DateFormatter()
        isoBasic.formatOptions = [.withInternetDateTime]
        if let d = isoBasic.date(from: trimmed) { return d.timeIntervalSince1970 }

        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",
            "EEE, d MMM yyyy HH:mm:ss Z",
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "EEE, d MMM yyyy HH:mm:ss zzz",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "dd MMM yyyy HH:mm:ss Z"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        for fmt in formats {
            formatter.dateFormat = fmt
            if let d = formatter.date(from: trimmed) {
                return d.timeIntervalSince1970
            }
        }
        return Date().timeIntervalSince1970 - 86400 * 3
    }
}
