.pragma library

// LauncherModel: the launcher's search, ranking and categories, kept as plain JS so
// qmltestrunner can test them. services/Launcher.qml copies desktop entries into plain
// objects { id, name, genericName, keywords, categories } and asks this file which to show
// and in what order.

/** The launcher's categories, in the design's order (design/Launcher.dc.html). */
const CATEGORIES = ["All", "Development", "Games", "Internet", "Multimedia", "System", "Utilities"];

/**
 * Which launcher category each freedesktop main category falls under. Apps with none of these
 * show under All only (docs/design-notes.md, Phase 5).
 */
const CATEGORY_OF = {
    "Development": "Development",
    "Game": "Games",
    "Network": "Internet",
    "AudioVideo": "Multimedia",
    "Audio": "Multimedia",
    "Video": "Multimedia",
    "Graphics": "Multimedia",
    "System": "System",
    "Settings": "System",
    "Utility": "Utilities",
    "Office": "Utilities",
    "Education": "Utilities",
    "Science": "Utilities"
};

/** How many recently used apps are remembered. */
const RECENT_LIMIT = 20;

// Match tiers, best first. Everything else in a score stays below TIER_STEP, so an app in a
// better tier always ranks first, whatever field it matched in or how recently it was used.
const TIER_EXACT = 5;
const TIER_PREFIX = 4;
const TIER_WORD = 3;
const TIER_SUBSTRING = 2;
const TIER_FUZZY = 1;
const TIER_STEP = 1000;
// Within a tier: the field matched (the name counts most), then how tight a fuzzy match is,
// then how recently the app was used. Each part stays below the one before.
const FIELD_NAME = 600;
const FIELD_GENERIC = 300;
const FIELD_KEYWORD = 0;
const FUZZY_MAX = 199;
const FUZZY_GAP_COST = 20;
const RECENT_MAX = RECENT_LIMIT - 1;
const RECENT_STEP = 1;
/** Queries shorter than this match only by tiers above fuzzy: one letter matches too much. */
const FUZZY_MIN_LENGTH = 2;

/** Returns `text` folded for matching: lower case, without accents, trimmed. */
function fold(text) {
    return (text ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().trim();
}

/** Returns the launcher categories an app with freedesktop `categories` belongs to. */
function categoriesOf(categories) {
    const found = [];
    for (const c of categories ?? []) {
        const mapped = CATEGORY_OF[c];
        if (mapped && found.indexOf(mapped) < 0)
            found.push(mapped);
    }
    return found;
}

/** Returns true if an app with freedesktop `categories` shows under launcher `category`. */
function inCategory(categories, category) {
    return category === "All" || categoriesOf(categories).indexOf(category) >= 0;
}

/**
 * Returns how `query` matches `text` (both folded): { tier, gaps }, tier 0 for no match.
 * `fuzzy` allows the query's letters in order with others between; gaps counts those others.
 */
function match(text, query, fuzzy) {
    if (text === "" || query === "")
        return {
            "tier": 0,
            "gaps": 0
        };
    if (text === query)
        return {
            "tier": TIER_EXACT,
            "gaps": 0
        };
    if (text.startsWith(query))
        return {
            "tier": TIER_PREFIX,
            "gaps": 0
        };
    let at = text.indexOf(query);
    if (at > 0) {
        // Any later occurrence at a word's start ranks the match as a word start.
        let tier = TIER_SUBSTRING;
        for (; at > 0; at = text.indexOf(query, at + 1)) {
            if (/[^a-z0-9]/.test(text[at - 1])) {
                tier = TIER_WORD;
                break;
            }
        }
        return {
            "tier": tier,
            "gaps": 0
        };
    }
    if (!fuzzy || query.length < FUZZY_MIN_LENGTH)
        return {
            "tier": 0,
            "gaps": 0
        };
    let i = 0;
    let first = -1;
    let last = -1;
    for (let j = 0; j < text.length && i < query.length; j++) {
        if (text[j] === query[i]) {
            if (first < 0)
                first = j;
            last = j;
            i++;
        }
    }
    if (i < query.length)
        return {
            "tier": 0,
            "gaps": 0
        };
    return {
        "tier": TIER_FUZZY,
        "gaps": last - first + 1 - query.length
    };
}

/**
 * Returns how well `entry` matches `query` (already folded), higher is better, 0 for no
 * match. `recentRank` is the app's place in the recently used list (0 is the latest), or -1.
 * Only the name matches fuzzily; generic names and keywords need the letters together.
 */
function score(entry, query, recentRank) {
    let best = 0;
    const consider = (text, field, fuzzy) => {
        const m = match(fold(text), query, fuzzy);
        if (m.tier === 0)
            return;
        const tightness = m.tier === TIER_FUZZY ? Math.max(0, FUZZY_MAX - m.gaps * FUZZY_GAP_COST) : FUZZY_MAX;
        best = Math.max(best, m.tier * TIER_STEP + field + tightness);
    };
    consider(entry.name, FIELD_NAME, true);
    consider(entry.genericName, FIELD_GENERIC, false);
    for (const k of entry.keywords ?? [])
        consider(k, FIELD_KEYWORD, false);
    if (best === 0)
        return 0;
    const recent = recentRank >= 0 ? Math.max(0, RECENT_MAX - recentRank * RECENT_STEP) : 0;
    return best + recent;
}

/** Orders two entries by name, A to Z, case and accents ignored. */
function byName(a, b) {
    const x = fold(a.name);
    const y = fold(b.name);
    return x < y ? -1 : x > y ? 1 : 0;
}

/**
 * Returns the entries to show for `query` in `category`, best first: A to Z for an empty
 * query, else by score, then A to Z. `recent` is the recently used apps' IDs, latest first.
 */
function results(entries, query, category, recent) {
    const q = fold(query);
    const inCat = (entries ?? []).filter(e => inCategory(e.categories, category));
    if (q === "")
        return inCat.slice().sort(byName);
    const scored = [];
    for (const e of inCat) {
        const s = score(e, q, (recent ?? []).indexOf(e.id));
        if (s > 0)
            scored.push({
                "entry": e,
                "score": s
            });
    }
    scored.sort((a, b) => b.score - a.score || byName(a.entry, b.entry));
    return scored.map(s => s.entry);
}

/** Returns the recently used list with `id` moved to the front, without repeats, capped. */
function remember(recent, id) {
    if (!id)
        return (recent ?? []).slice(0, RECENT_LIMIT);
    return [id].concat((recent ?? []).filter(r => r !== id)).slice(0, RECENT_LIMIT);
}
