import QtQuick
import Quickshell
import qs.theme

// AppIcon: an app's icon with Kiri's duotone skin (ADR 0009). The icon comes from the app
// (its theme icon, a file or an image URL); a small static shader maps its lightness onto
// two palette colours, so any app matches the shell the moment it appears, in Kiri and in
// Dusk alike. The shader draws only when the icon, its size or the theme changes. It shows
// nothing when there's no image: `missing` tells the caller to draw its fallback glyph.
Item {
    id: root

    /// The icon: a theme icon name, an absolute path, or a URL (file://, image://).
    property string source
    /// False draws the icon faded, as a control that can't be used.
    property bool available: true
    /// Loads the image off the main thread. The tray turns it off (see TrayPopup.qml).
    property bool asynchronous: true
    /// The image URL `source` resolves to, or "" if the theme has no such icon.
    readonly property string url: {
        const s = root.source;
        if (s === "")
            return "";
        if (s.startsWith("/"))
            return "file://" + s;
        if (s.includes("://"))
            return s;
        return Quickshell.hasThemeIcon(s) ? Quickshell.iconPath(s) : "";
    }
    /// True when there's no image to show, so the caller draws its fallback.
    readonly property bool missing: root.url === "" || image.status === Image.Error

    Image {
        id: image

        anchors.fill: parent
        // Drawn only through the skin below.
        visible: false
        // Loaded once laid out: a 0×0 size asks for the image's natural size, and an SVG
        // drawn at that size can be huge (Qt warns "requested buffer size is too big").
        source: root.width > 0 && root.height > 0 ? root.url : ""
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectFit
        asynchronous: root.asynchronous
    }

    ShaderEffect {
        /// The icon image the skin reads.
        readonly property Image source: image
        /// The skin's dark end.
        readonly property color dark: Tokens.iconSkinDark
        /// The skin's light end.
        readonly property color light: Tokens.iconSkinLight
        /// Lightness at and below which a pixel is dark.
        readonly property real low: Tokens.iconSkinLow
        /// Lightness at and above which a pixel is light.
        readonly property real high: Tokens.iconSkinHigh

        // The shader stretches the whole image over itself, so it covers just the part the
        // image fills: a wide icon keeps its shape.
        anchors.centerIn: parent
        width: image.paintedWidth
        height: image.paintedHeight
        visible: image.status === Image.Ready
        opacity: root.available ? 1 : Tokens.disabledOpacity
        fragmentShader: Qt.resolvedUrl("shaders/duotone.frag.qsb")
    }
}
