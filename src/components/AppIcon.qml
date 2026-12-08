import QtQuick
import Quickshell
import qs.services
import qs.theme

// AppIcon: an app's icon in Kiri's style (ADR 0010): the app's own logo as one ink shape with
// the logo cut out, or its initials in the shape for its kind when the logo can't be
// converted. AppIcons makes the image once per icon and colour theme; this only shows it, so
// switching to Dusk swaps the file. It shows nothing while the image is being made or can't
// be: `missing` tells the caller to draw the generic app glyph. With the app icon style
// switched to the apps' own, or in a session without the converter, it shows the app's own
// icon as it is.
Item {
    id: root

    /// The icon: a theme icon name, an absolute path, or a URL (file://, image://).
    property string source
    /// The app's desktop ID (without ".desktop"), so config icons.apps can fix its icon.
    property string appId
    /// The app's name: its initials stand in for an icon that can't be converted.
    property string name
    /// The app's desktop entry categories: they pick the shape for its initials.
    property list<string> categories
    /// False draws the icon faded, as a control that can't be used.
    property bool available: true
    /// Loads the image off the main thread. The tray turns it off (see TrayPopup.qml).
    property bool asynchronous: true
    /// The image URL shown, or "" while there's none.
    readonly property string url: AppIcons.converting ? AppIcons.url(root.source, root.appId, root.name, root.categories) : root.ownUrl()
    /// True when there's no image to show, so the caller draws its fallback.
    readonly property bool missing: root.url === "" || image.status === Image.Error

    /// Returns the URL of the app's own icon, or "" if the theme has no such icon.
    function ownUrl(): string {
        const s = root.source;
        if (s === "")
            return "";
        if (s.startsWith("/"))
            return "file://" + s;
        if (s.includes("://"))
            return s;
        return Quickshell.hasThemeIcon(s) ? Quickshell.iconPath(s) : "";
    }

    Image {
        id: image

        anchors.fill: parent
        // Loaded once laid out: a 0×0 size asks for the image's natural size, and an SVG
        // drawn at that size can be huge (Qt warns "requested buffer size is too big").
        source: root.width > 0 && root.height > 0 ? root.url : ""
        // Loaded at the item's own size, an icon was blurred on a screen at scale 1.5 (Qt
        // 6.12, seen in headless screenshots): a 40 px icon covers 60 real pixels, and the
        // image was stretched to them. A converted file is loaded whole (it's made larger
        // than any icon is drawn at scale 2), an app's own icon at a multiple of its size.
        sourceSize: AppIcons.converting ? Qt.size(Tokens.appIconFileSize, Tokens.appIconFileSize) : Qt.size(root.width * Tokens.appIconLoadScale, root.height * Tokens.appIconLoadScale)
        // Drawn smaller than it was loaded: mipmaps keep the edges smooth, not jagged.
        mipmap: true
        fillMode: Image.PreserveAspectFit
        asynchronous: root.asynchronous
        visible: image.status === Image.Ready
        opacity: root.available ? 1 : Tokens.disabledOpacity
        // A converted file that can't be loaded was removed from the cache while the shell
        // ran: it's made again.
        onStatusChanged: {
            if (image.status === Image.Error && AppIcons.converting && image.source.toString().startsWith("file://"))
                AppIcons.reload(image.source.toString());
        }
    }
}
