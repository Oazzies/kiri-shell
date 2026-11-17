// Unit tests for src/services/LauncherModel.js: the launcher's ranking tiers, field weights,
// the recently used bonus, categories, ordering and the recently used list. Made-up entries.
import QtQuick
import QtTest
import "../../src/services/LauncherModel.js" as LauncherModel

TestCase {
    function app(id, name, extra) {
        return Object.assign({
            "id": id,
            "name": name,
            "genericName": "",
            "keywords": [],
            "categories": []
        }, extra ?? {});
    }

    function names(list) {
        return list.map(e => e.name);
    }

    function test_fold() {
        compare(LauncherModel.fold("  Élan Café "), "elan cafe");
        compare(LauncherModel.fold(undefined), "");
    }

    function test_tiers() {
        const q = "term";
        const exact = LauncherModel.score(app("a", "Term"), q, -1);
        const prefix = LauncherModel.score(app("b", "Terminal"), q, -1);
        const word = LauncherModel.score(app("c", "Cool Terminal"), q, -1);
        const sub = LauncherModel.score(app("d", "Xterm"), q, -1);
        const fuzzy = LauncherModel.score(app("e", "Tea Room"), q, -1);
        verify(exact > prefix, "exact beats prefix");
        verify(prefix > word, "prefix beats word start");
        verify(word > sub, "word start beats substring");
        verify(sub > fuzzy, "substring beats fuzzy");
        verify(fuzzy > 0, "letters in order match fuzzily");
        compare(LauncherModel.score(app("f", "Firefox"), q, -1), 0);
    }

    function test_wordStartLaterInText() {
        // "ox" first appears mid-word in "Boxes", then at the start of "Oxide".
        const later = LauncherModel.score(app("a", "Boxes Oxide"), "ox", -1);
        const inside = LauncherModel.score(app("b", "Boxes"), "ox", -1);
        verify(later > inside);
    }

    function test_fuzzyTightness() {
        const tight = LauncherModel.score(app("a", "Kwrite"), "kwr", -1);
        verify(tight > 0);
        const loose = LauncherModel.score(app("b", "Kate Writer"), "ktw", -1);
        const looser = LauncherModel.score(app("c", "Kate Network Writer"), "ktw", -1);
        verify(loose > looser, "fewer letters between scores higher");
    }

    function test_fuzzyNeedsTwoLetters() {
        compare(LauncherModel.score(app("a", "Krita"), "a", -1) > 0, true);
        compare(LauncherModel.score(app("b", "Spectacle"), "z", -1), 0);
        // One letter matches only as a prefix, word start or substring, never fuzzily.
        compare(LauncherModel.match("abc", "z", true).tier, 0);
    }

    function test_fields() {
        const byName = LauncherModel.score(app("a", "Browser"), "browser", -1);
        const byGeneric = LauncherModel.score(app("b", "Firefox", {
            "genericName": "Browser"
        }), "browser", -1);
        const byKeyword = LauncherModel.score(app("c", "Falkon", {
            "keywords": ["browser"]
        }), "browser", -1);
        verify(byName > byGeneric, "the name counts more than the generic name");
        verify(byGeneric > byKeyword, "the generic name counts more than a keyword");
        verify(byKeyword > 0);
        // Generic names and keywords don't match fuzzily.
        compare(LauncherModel.score(app("d", "Firefox", {
            "genericName": "Web Browser"
        }), "wbsr", -1), 0);
    }

    function test_recentStaysInItsTier() {
        const recentSub = LauncherModel.score(app("a", "Xterm"), "term", 0);
        const oldWord = LauncherModel.score(app("b", "Cool Terminal"), "term", -1);
        verify(oldWord > recentSub, "recency never lifts an app into a better tier");
        const recentPrefix = LauncherModel.score(app("c", "Terminal"), "term", 0);
        const olderPrefix = LauncherModel.score(app("d", "Terminator"), "term", 3);
        const unusedPrefix = LauncherModel.score(app("e", "Termius"), "term", -1);
        verify(recentPrefix > olderPrefix && olderPrefix > unusedPrefix, "within a tier, recent first");
    }

    function test_tighterFuzzyBeatsRecent() {
        const tight = LauncherModel.score(app("a", "Kate Writer"), "ktw", -1);
        const looseButRecent = LauncherModel.score(app("b", "Kate Network Writer"), "ktw", 0);
        verify(tight > looseButRecent, "recency only breaks ties within a match's kind and tightness");
    }

    function test_results() {
        const all = [app("k", "Kate", {
                "categories": ["Development", "Utility"]
            }), app("w", "KWrite", {
                "categories": ["Utility"]
            }), app("s", "Steam", {
                "categories": ["Game"]
            }), app("z", "Zed")];
        compare(names(LauncherModel.results(all, "", "All", [])), ["Kate", "KWrite", "Steam", "Zed"]);
        compare(names(LauncherModel.results(all, "", "Utilities", [])), ["Kate", "KWrite"]);
        compare(names(LauncherModel.results(all, "", "Games", [])), ["Steam"]);
        compare(names(LauncherModel.results(all, "", "Internet", [])), []);
        compare(names(LauncherModel.results(all, "kwr", "All", []))[0], "KWrite");
        compare(names(LauncherModel.results(all, "k", "All", [])), ["Kate", "KWrite"]);
        compare(names(LauncherModel.results(all, "k", "All", ["w"])), ["KWrite", "Kate"]);
        compare(names(LauncherModel.results(all, "nothing here", "All", [])), []);
        compare(names(LauncherModel.results(undefined, "", "All", undefined)), []);
    }

    function test_categories() {
        compare(LauncherModel.categoriesOf(["AudioVideo", "Audio", "Player"]), ["Multimedia"]);
        compare(LauncherModel.categoriesOf(["Network", "WebBrowser"]), ["Internet"]);
        compare(LauncherModel.categoriesOf(["Settings", "System", "Office"]), ["System", "Utilities"]);
        compare(LauncherModel.categoriesOf([]), []);
        compare(LauncherModel.categoriesOf(undefined), []);
        compare(LauncherModel.inCategory([], "All"), true);
        compare(LauncherModel.inCategory(["Game"], "Games"), true);
        compare(LauncherModel.inCategory(["Game"], "System"), false);
        compare(LauncherModel.CATEGORIES, ["All", "Development", "Games", "Internet", "Multimedia", "System", "Utilities"]);
    }

    function test_remember() {
        compare(LauncherModel.remember([], "a"), ["a"]);
        compare(LauncherModel.remember(["a", "b", "c"], "c"), ["c", "a", "b"]);
        compare(LauncherModel.remember(undefined, "a"), ["a"]);
        compare(LauncherModel.remember(["a"], ""), ["a"]);
        const many = [];
        for (let i = 0; i < 30; i++)
            many.push("app" + i);
        const kept = LauncherModel.remember(many, "new");
        compare(kept.length, LauncherModel.RECENT_LIMIT);
        compare(kept[0], "new");
    }

    name: "LauncherModel"
}
