pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

// SharePicker: the cards that ask which screen to share, one on each screen the app was
// offered (services/ScreenShare.qml holds the request). The design doesn't draw it; each card
// is a popup card with the design's buttons. Loaded only while a request is open or its cards
// are fading out.
Scope {
    id: root

    /// The screens with a card, kept while the cards fade out after an answer.
    property list<string> names: ScreenShare.offered
    /// How many cards are still fading out.
    property int leaving: 0

    // Called by each card when its closing fade has finished.
    function cardClosed(): void {
        root.leaving = Math.max(0, root.leaving - 1);
        if (root.leaving === 0 && !ScreenShare.pending)
            ScreenShare.closed();
    }

    Connections {
        function onPendingChanged() {
            if (ScreenShare.pending) {
                root.names = ScreenShare.offered;
            } else {
                // Keep the cards while they fade; the request's screens are gone from the
                // service already.
                root.names = root.names.slice();
                root.leaving = cards.instances.length;
                if (root.leaving === 0)
                    ScreenShare.closed();
            }
        }

        function onOfferedChanged() {
            if (ScreenShare.pending)
                root.names = ScreenShare.offered;
        }

        target: ScreenShare
    }

    Component.onCompleted: {
        if (!ScreenShare.pending)
            ScreenShare.closed();
    }

    Variants {
        id: cards

        model: Quickshell.screens.filter(s => root.names.indexOf(s.name) >= 0)

        delegate: ShareCard {
            id: card

            /// Whether this card has reported its fade-out.
            property bool reported: false

            onFadedOut: {
                card.reported = true;
                root.cardClosed();
            }
            // A screen unplugged while its card fades takes the card before it reports; it
            // counts as closed, or the picker would wait on it forever.
            Component.onDestruction: {
                if (!card.reported && !ScreenShare.pending && root.leaving > 0)
                    root.cardClosed();
            }
        }
    }
}
