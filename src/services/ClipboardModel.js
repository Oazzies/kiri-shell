.pragma library

// ClipboardModel: the clipboard history's entries as the popup lists them, from
// `cliphist list` output, kept apart from Quickshell so qmltestrunner can test it.
// services/Clipboard.qml runs cliphist.

// cliphist's preview of something that isn't text: "[[ binary data 79 B png 20x10 ]]" for an
// image (size, format, pixels), "[[ binary data 2 KiB ]]" or with a format for other data.
const BINARY = /^\[\[ binary data (\d+(?:\.\d+)? \S+)(?: (\S+))?(?: (\d+)x(\d+))? \]\]$/;

/**
 * Returns the entries in `cliphist list` output, newest first as cliphist lists them: a list
 * of { id, text, binary }. text is the preview (line breaks already spaces); binary is null
 * for text, else { size, format, width, height }, format "" and width/height 0 when unknown.
 * Lines without an ID are skipped.
 */
function parse(output) {
    const entries = [];
    for (const line of output.split("\n")) {
        const tab = line.indexOf("\t");
        if (tab < 1)
            continue;
        const id = Number(line.slice(0, tab));
        if (!Number.isInteger(id) || id < 0)
            continue;
        const text = line.slice(tab + 1);
        const m = BINARY.exec(text);
        entries.push({
            "id": id,
            "text": m ? "" : text,
            "binary": m ? {
                "size": m[1],
                "format": (m[2] ?? "").toUpperCase(),
                "width": Number(m[3] ?? 0),
                "height": Number(m[4] ?? 0)
            } : null
        });
    }
    return entries;
}

/**
 * Returns the line the popup shows for `entry`: its text, or for an image "Image · PNG ·
 * 12 KiB", for other data "Data · 2 KiB". `imageWord` and `dataWord` are the translated
 * words.
 */
function label(entry, imageWord, dataWord) {
    const b = entry.binary;
    if (!b)
        return entry.text;
    const isImage = b.width > 0 && b.height > 0;
    return [isImage ? imageWord : dataWord].concat(b.format !== "" ? [b.format] : [], [b.size]).join(" · ");
}

// A link: a web, FTP or file address and nothing else.
const LINK = /^(?:https?|ftp|file):\/\/(?:[^\/\s?#@]*@)?([^\/\s?#:@]*)\S*$/i;

/**
 * Returns what kind of entry `entry` is, for the popup's icon and second line: "link" (text
 * that's one address), "text", "image" (data with a size in pixels) or "data".
 */
function kind(entry) {
    const b = entry.binary;
    if (b)
        return b.width > 0 && b.height > 0 ? "image" : "data";
    return LINK.test(entry.text.trim()) ? "link" : "text";
}

/**
 * Returns the first line the popup shows for `entry`: its text without the spaces around it,
 * or for data the word for its kind. `words` holds the translated words: { image, data }.
 */
function title(entry, words) {
    const k = kind(entry);
    return k === "image" ? words.image : k === "data" ? words.data : entry.text.trim();
}

/**
 * Returns the second, muted line for `entry`: "Text" for text, a link's host
 * ("example.com", or "Link" when it has none, as a file address), an image's format,
 * pixels and size ("PNG · 640×480 · 12 KiB"), other data's format and size. `words` holds
 * the translated words: { text, link }.
 */
function detail(entry, words) {
    const k = kind(entry);
    const b = entry.binary;
    if (k === "text")
        return words.text;
    if (k === "link")
        return LINK.exec(entry.text.trim())[1] || words.link;
    const parts = b.format !== "" ? [b.format] : [];
    if (k === "image")
        parts.push(b.width + "×" + b.height);
    parts.push(b.size);
    return parts.join(" · ");
}
