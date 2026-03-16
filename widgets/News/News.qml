import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    readonly property var rssFeeds: [
        { name: "BBC",        url: "https://feeds.bbci.co.uk/news/world/rss.xml" },
        { name: "Guardian",   url: "https://www.theguardian.com/world/rss" },
        { name: "Semafor",    url: "https://www.semafor.com/rss.xml" },
        { name: "Al Jazeera", url: "https://www.aljazeera.com/xml/rss/all.xml" },
        { name: "TIME",       url: "https://time.com/feed/" }
    ]
    property int activeFeed: 0
    property var articles: []
    property bool loading: false
    property int activeArticle: 0
    readonly property var current: articles.length > 0 ? articles[activeArticle] : null

    function extractTag(block, tag) {
        var cdataRe = new RegExp("<" + tag + "[^>]*>\\s*<!\\[CDATA\\[([\\s\\S]*?)\\]\\]>\\s*<\\/" + tag + ">")
        var plainRe  = new RegExp("<" + tag + "[^>]*>([\\s\\S]*?)<\\/" + tag + ">")
        var m = block.match(cdataRe) || block.match(plainRe)
        return m ? m[1].trim() : ""
    }

    function extractAttr(tag, attr, block) {
        var re = new RegExp("<" + tag + "[^>]+" + attr + "=[\"']([^\"']*)[\"']")
        var m = block.match(re)
        return m ? m[1].trim() : ""
    }

    function findImage(block) {
        var best = ""
        var bestWidth = 0
        var mcRe = /<media:content[^>]*>/g
        var mc
        while ((mc = mcRe.exec(block)) !== null) {
            var tag = mc[0]
            var urlM = tag.match(/url=["']([^"']+)["']/)
            var wM   = tag.match(/width=["'](\d+)["']/)
            if (urlM) {
                var w = wM ? parseInt(wM[1]) : 1
                if (w > bestWidth) {
                    bestWidth = w
                    best = urlM[1]
                }
            }
        }
        if (best) return best.replace(/&amp;/g, "&")

        var t = extractAttr("media:thumbnail", "url", block)
        if (t) return t.replace(/&amp;/g, "&")

        var encM = block.match(/<enclosure[^>]+>/)
        if (encM) {
            var enc = encM[0]
            if (enc.indexOf("image") !== -1) {
                var eu = enc.match(/url=["']([^"']+)["']/)
                if (eu) return eu[1].replace(/&amp;/g, "&")
            }
        }

        var imgM = block.match(/<img[^>]+src=["']([^"']+)["']/)
        if (imgM) return imgM[1].replace(/&amp;/g, "&")

        return ""
    }

    function fetchFeed() {
        loading = true
        articles = []
        var req = new XMLHttpRequest()
        req.open("GET", rssFeeds[activeFeed].url)
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE) return
            loading = false
            if (req.status !== 200) {
                console.warn("RSS error: " + req.status + " for " + rssFeeds[activeFeed].url)
                return
            }
            var xml = req.responseText
            var parsed = []
            var itemRe = /<item[\s>][^]*?<\/item>/g
            var match
            while ((match = itemRe.exec(xml)) !== null && parsed.length < 10) {
                var block = match[0]
                var title = extractTag(block, "title")
                var desc  = extractTag(block, "description")
                    desc  = desc.replace(/<[^>]*>/g, "")
                               .replace(/&amp;/g, "&").replace(/&lt;/g, "<")
                               .replace(/&gt;/g, ">").replace(/&nbsp;/g, " ")
                               .replace(/&#\d+;/g, "").replace(/\s+/g, " ").trim()
                var url = extractTag(block, "link")
                if (!url) url = extractAttr("link", "href", block)
                var image = findImage(block)
                if (image && !image.startsWith("https")) image = ""
                if (title) parsed.push({
                    title:       title,
                    description: desc,
                    url:         url,
                    image:       image,
                    source:      { name: rssFeeds[activeFeed].name }
                })
            }
            articles = parsed
            activeArticle = 0
        }
        req.send()
    }

    Component.onCompleted: fetchFeed()

    Timer {
        interval: 600000
        running: true
        repeat: true
        onTriggered: root.fetchFeed()
    }

    Timer {
        interval: 8000
        running: root.articles.length > 0
        repeat: true
        onTriggered: root.activeArticle = (root.activeArticle + 1) % root.articles.length
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Services.Theme.spacingMd
        spacing: Services.Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.spacingSm

            PhosphorIcon { icon: "\uE344"; size: 14; clr: Services.Theme.accent }

            Text {
                text: "HEADLINES"
                font.family: Services.Theme.fontFamily
                font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.8
                color: Services.Theme.textMuted
            }

            Item { Layout.fillWidth: true }

            Row {
                spacing: Services.Theme.spacingXs

                Repeater {
                    model: root.rssFeeds
                    delegate: Rectangle {
                        width: feedLabel.implicitWidth + 16; height: 24
                        radius: Services.Theme.radiusSm
                        color: root.activeFeed === index ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.05)
                        border.width: 1
                        border.color: root.activeFeed === index ? Services.Theme.accent : Services.Theme.glassBorder

                        Text {
                            id: feedLabel
                            anchors.centerIn: parent
                            text: modelData.name.toUpperCase()
                            font.family: Services.Theme.fontFamily
                            font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.2
                            color: root.activeFeed === index ? Services.Theme.accent : Services.Theme.textMuted
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.activeFeed = index; root.fetchFeed() }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

        Item {
            Layout.fillWidth: true; Layout.fillHeight: true

            Item {
                anchors.fill: parent
                visible: root.current !== null && !root.loading

                ClippingRectangle {
                    id: imgBox
                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                    width: parent.width * 0.42
                    radius: Services.Theme.radiusMd
                    color: Services.Theme.accentGlow

                    Image {
                        id: articleImg
                        anchors.fill: parent
                        source: root.current && root.current.image !== "" ? root.current.image : ""
                        fillMode: Image.PreserveAspectCrop
                        smooth: true; mipmap: true; asynchronous: true
                        visible: status === Image.Ready
                    }

                    PhosphorIcon {
                        anchors.centerIn: parent
                        icon: "\uE344"; size: 32; clr: Services.Theme.accent; opacity: 0.35
                        visible: articleImg.status !== Image.Ready
                    }
                }

                ColumnLayout {
                    anchors.left: imgBox.right; anchors.right: parent.right
                    anchors.top: parent.top; anchors.bottom: parent.bottom
                    anchors.leftMargin: Services.Theme.spacingMd
                    spacing: Services.Theme.spacingSm

                    Text {
                        text: root.current ? root.current.source.name.toUpperCase() : ""
                        color: Services.Theme.accent
                        font.family: Services.Theme.fontFamily
                        font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.4
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.current ? root.current.title : ""
                        color: Services.Theme.text
                        font.family: Services.Theme.fontFamily
                        font.pixelSize: 15; font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap; maximumLineCount: 3; lineHeight: 1.1
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.current ? root.current.description : ""
                        color: Services.Theme.textMuted
                        font.family: Services.Theme.fontFamily
                        font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 4; lineHeight: 1.4
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Services.Theme.spacingSm

                        Rectangle {
                            height: 30; width: readLabel.implicitWidth + 24
                            radius: Services.Theme.radiusSm
                            color: Services.Theme.accentGlow
                            border.color: Services.Theme.accent; border.width: 1

                            Text {
                                id: readLabel
                                anchors.centerIn: parent
                                text: "READ FULL"
                                color: Services.Theme.accent
                                font.family: Services.Theme.fontFamily
                                font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.2
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.openUrlExternally(root.current.url)
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: (root.activeArticle + 1) + " / " + root.articles.length
                            font.family: Services.Theme.fontFamily
                            font.pixelSize: 9; color: Services.Theme.textMuted
                        }

                        Row {
                            spacing: Services.Theme.spacingXs

                            Rectangle {
                                width: 30; height: 30
                                radius: Services.Theme.radiusSm
                                color: prevHover.containsMouse ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.06)
                                border.color: prevHover.containsMouse ? Services.Theme.accent : Services.Theme.glassBorder
                                border.width: 1

                                PhosphorIcon {
                                    anchors.centerIn: parent; icon: "\uE014"; size: 14
                                    clr: prevHover.containsMouse ? Services.Theme.accent : Services.Theme.textMuted
                                }

                                MouseArea {
                                    id: prevHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeArticle = root.activeArticle > 0 ? root.activeArticle - 1 : root.articles.length - 1
                                }
                            }

                            Rectangle {
                                width: 30; height: 30
                                radius: Services.Theme.radiusSm
                                color: nextHover.containsMouse ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.06)
                                border.color: nextHover.containsMouse ? Services.Theme.accent : Services.Theme.glassBorder
                                border.width: 1

                                PhosphorIcon {
                                    anchors.centerIn: parent; icon: "\uE016"; size: 14
                                    clr: nextHover.containsMouse ? Services.Theme.accent : Services.Theme.textMuted
                                }

                                MouseArea {
                                    id: nextHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeArticle = (root.activeArticle + 1) % root.articles.length
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: root.current === null || root.loading
                spacing: Services.Theme.spacingSm

                PhosphorIcon {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "\uE344"; size: 28; clr: Services.Theme.textMuted; opacity: 0.4
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.loading ? "SYNCING HEADLINES…" : "NO ARTICLES"
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 10; font.letterSpacing: 1.8
                    color: Services.Theme.textMuted
                }
            }
        }
    }
}