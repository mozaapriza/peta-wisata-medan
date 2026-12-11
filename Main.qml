import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    width: 1280
    height: 800
    minimumWidth: 1120
    minimumHeight: 720
    visible: true
    title: "MedanTour — Peta Wisata Kota Medan"
    color: "#F6F7F6"

    // =========================================================================
    // PALET WARNA SESUAI REFERENSI MEDANTOUR
    // =========================================================================
    readonly property color clrBgApp: "#F6F7F6"
    readonly property color clrSurface: "#FFFFFF"
    readonly property color clrSidebarBg: "#F2F4F2"
    readonly property color clrPrimary: "#14533C"        // Forest Green
    readonly property color clrPrimaryHover: "#0F3F2D"
    readonly property color clrPrimarySoft: "#E8F1ED"
    readonly property color clrAccentAmber: "#D97706"    // Emas / Oranye Tujuan
    readonly property color clrBorder: "#E2E6E3"
    readonly property color clrTextMain: "#181F1C"
    readonly property color clrTextMuted: "#6B7570"

    // Navigasi halaman aktif: 0 = Peta & Rute, 1 = Daftar & Rekomendasi, 2 = Kelola Destinasi
    property int currentPage: 0

    // State Peta & Rute
    property int asalId: 2
    property int tujuanId: 3
    property int selectedNodeId: 0
    property var shortestPathNodes: [2, 0, 3]
    property int shortestTotalKm: 4
    property string filterKategori: "Semua"
    property bool sortRatingDesc: true

    // =========================================================================
    // DATA MASTER WISATA & GRAPH DIKELOLA OLEH C++ WISATAMANAGER
    // =========================================================================
    property var wisataModel: wisataManager
    property var edgeList: wisataManager.edgeList

    ListModel { id: filteredSidebarModel }
    ListModel { id: tableWisataModel }

    Component.onCompleted: {
        refreshSidebarList("")
        refreshTableList("")
        runDijkstra(asalId, tujuanId)
    }

    // Helper: Ambil objek wisata berdasarkan wId
    function getWisataById(id) {
        for (var i = 0; i < wisataModel.count; i++) {
            var item = wisataModel.get(i)
            if (item.wId === id) return item
        }
        return null
    }

    // Helper: Ambil tetangga node untuk Adjacency List
    function getNeighbors(id) {
        var res = []
        for (var i = 0; i < edgeList.length; i++) {
            var e = edgeList[i]
            if (e.a === id) res.push({ tujuan: e.b, km: e.km })
            else if (e.b === id) res.push({ tujuan: e.a, km: e.km })
        }
        return res
    }

    // =========================================================================
    // LOGIKA BUBBLE SORT & LINEAR SEARCH (Siap disambung C++ Anggota 3)
    // =========================================================================
    function refreshSidebarList(keyword) {
        filteredSidebarModel.clear()
        var arr = []
        var key = keyword.toLowerCase().trim()

        for (var i = 0; i < wisataModel.count; i++) {
            var w = wisataModel.get(i)
            var matchName = (key === "" || w.nama.toLowerCase().indexOf(key) !== -1)
            var matchKat = (filterKategori === "Semua" || w.kategori.toLowerCase().indexOf(filterKategori.toLowerCase()) !== -1)
            if (matchName && matchKat) {
                arr.push({ wId: w.wId, nama: w.nama, kategori: w.kategori, rating: w.rating })
            }
        }

        // Bubble Sort Rating Descending
        for (var a = 0; a < arr.length - 1; a++) {
            for (var b = 0; b < arr.length - a - 1; b++) {
                if (arr[b].rating < arr[b + 1].rating) {
                    var tmp = arr[b]; arr[b] = arr[b + 1]; arr[b + 1] = tmp
                }
            }
        }

        for (var k = 0; k < arr.length; k++) filteredSidebarModel.append(arr[k])
    }

    function refreshTableList(keyword) {
        tableWisataModel.clear()
        var arr = []
        var key = keyword.toLowerCase().trim()

        for (var i = 0; i < wisataModel.count; i++) {
            var w = wisataModel.get(i)
            if (key === "" || w.nama.toLowerCase().indexOf(key) !== -1) {
                arr.push({ wId: w.wId, nama: w.nama, kategori: w.kategori, rating: w.rating })
            }
        }

        if (sortRatingDesc) {
            for (var a = 0; a < arr.length - 1; a++) {
                for (var b = 0; b < arr.length - a - 1; b++) {
                    if (arr[b].rating < arr[b + 1].rating) {
                        var tmp = arr[b]; arr[b] = arr[b + 1]; arr[b + 1] = tmp
                    }
                }
            }
        }

        for (var k = 0; k < arr.length; k++) tableWisataModel.append(arr[k])
    }

    // =========================================================================
    // LOGIKA DIJKSTRA (Siap disambung C++ Anggota 4)
    // =========================================================================
    function runDijkstra(startId, endId) {
        var n = wisataModel.count
        var dist = []
        var parent = []
        var visited = []
        for (var i = 0; i < n; i++) {
            dist.push(999999)
            parent.push(-1)
            visited.push(false)
        }
        dist[startId] = 0

        for (var count = 0; count < n - 1; count++) {
            var u = -1
            var minDist = 999999
            for (var j = 0; j < n; j++) {
                if (!visited[j] && dist[j] < minDist) {
                    minDist = dist[j]
                    u = j
                }
            }
            if (u === -1) break
            visited[u] = true

            var neighbors = getNeighbors(u)
            for (var k = 0; k < neighbors.length; k++) {
                var v = neighbors[k].tujuan
                var weight = neighbors[k].km
                if (!visited[v] && dist[u] + weight < dist[v]) {
                    dist[v] = dist[u] + weight
                    parent[v] = u
                }
            }
        }

        if (dist[endId] >= 999999) {
            shortestPathNodes = []
            shortestTotalKm = -1
        } else {
            var path = []
            for (var curr = endId; curr !== -1; curr = parent[curr]) {
                path.push(curr)
            }
            path.reverse()
            shortestPathNodes = path
            shortestTotalKm = dist[endId]
        }
        graphCanvas.requestPaint()
    }

    // Cek apakah pasangan node (u, v) termasuk jalur terpendek aktif
    function isEdgeInShortestPath(u, v) {
        for (var i = 0; i < shortestPathNodes.length - 1; i++) {
            var p1 = shortestPathNodes[i]
            var p2 = shortestPathNodes[i + 1]
            if ((p1 === u && p2 === v) || (p1 === v && p2 === u)) return true
        }
        return false
    }

    // =========================================================================
    // TOP BAR HEADER
    // =========================================================================
    header: Rectangle {
        height: 44
        color: clrSurface
        border.color: clrBorder
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18

            RowLayout {
                spacing: 8
                Rectangle { width: 8; height: 8; radius: 4; color: clrPrimary }
                Text {
                    text: "MedanTour"
                    font.bold: true
                    font.pixelSize: 13
                    color: clrTextMain
                }
                Text {
                    text: currentPage === 0 ? "/  Peta Wisata Kota Medan" :
                          currentPage === 1 ? "/  Daftar & Rekomendasi" : "/  Tambah Destinasi & Jalur"
                    font.pixelSize: 12
                    color: clrTextMuted
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: "C++ Adjacency List • " + wisataModel.count + " Node"
                font.pixelSize: 11
                color: clrTextMuted
            }
        }
    }

    // =========================================================================
    // KONTEN UTAMA (3 HALAMAN SESUAI REFERENSI)
    // =========================================================================
    StackLayout {
        anchors.fill: parent
        currentIndex: currentPage

        // =====================================================================
        // HALAMAN 01: PETA GRAF & RUTE TERPENDEK
        // =====================================================================
        RowLayout {
            spacing: 0

            // SIDEBAR KIRI
            Rectangle {
                Layout.preferredWidth: 265
                Layout.fillHeight: true
                color: clrSidebarBg
                border.color: clrBorder
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    // Menu Navigasi Atas
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: ["Peta & Rute", "Daftar & Rekomendasi", "Kelola Destinasi"]
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                height: 34
                                radius: 8
                                color: currentPage === index ? clrSurface : "transparent"
                                border.color: currentPage === index ? clrBorder : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    spacing: 8
                                    Rectangle {
                                        width: 3; height: 14; radius: 2
                                        color: currentPage === index ? clrPrimary : "transparent"
                                    }
                                    Text {
                                        text: modelData
                                        font.pixelSize: 12
                                        font.bold: currentPage === index
                                        color: currentPage === index ? clrTextMain : clrTextMuted
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: currentPage = index
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: clrBorder }

                    // Cari Lokasi
                    Text {
                        text: "CARI LOKASI"
                        font.pixelSize: 10
                        font.bold: true
                        color: clrTextMuted
                    }

                    TextField {
                        id: sidebarSearch
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        placeholderText: "Ketik nama tempat..."
                        font.pixelSize: 12
                        leftPadding: 10
                        color: clrTextMain
                        background: Rectangle {
                            radius: 8
                            color: clrSurface
                            border.color: sidebarSearch.activeFocus ? clrPrimary : clrBorder
                        }
                        onTextChanged: refreshSidebarList(text)
                    }

                    // Filter Kategori
                    Text {
                        text: "KATEGORI"
                        font.pixelSize: 10
                        font.bold: true
                        color: clrTextMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: ["Semua", "Sejarah", "Budaya", "Rekreasi"]
                            delegate: Column {
                                spacing: 3
                                Text {
                                    text: modelData
                                    font.pixelSize: 11
                                    font.bold: filterKategori === modelData
                                    color: filterKategori === modelData ? clrPrimary : clrTextMuted
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            filterKategori = modelData
                                            refreshSidebarList(sidebarSearch.text)
                                        }
                                    }
                                }
                                Rectangle {
                                    width: parent.width
                                    height: 2
                                    color: filterKategori === modelData ? clrPrimary : "transparent"
                                }
                            }
                        }
                    }

                    // Daftar Destinasi Terurut Rating
                    Text {
                        text: "DESTINASI (TERURUT RATING)"
                        font.pixelSize: 10
                        font.bold: true
                        color: clrTextMuted
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: filteredSidebarModel

                        delegate: Rectangle {
                            width: parent ? parent.width : 230
                            height: 50
                            radius: 8
                            color: selectedNodeId === model.wId ? clrPrimarySoft : clrSurface
                            border.color: selectedNodeId === model.wId ? clrPrimary : clrBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: model.nama
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: clrTextMain
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: model.kategori
                                        font.pixelSize: 10
                                        color: clrPrimary
                                    }
                                }

                                Text {
                                    text: model.rating.toFixed(1)
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: clrAccentAmber
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    selectedNodeId = model.wId
                                    graphCanvas.requestPaint()
                                }
                            }
                        }
                    }

                    // Tombol Bawah: + Tambah Destinasi
                    Button {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        text: "+ Tambah Destinasi"
                        font.pixelSize: 12
                        font.bold: true
                        contentItem: Text {
                            text: parent.text
                            font: parent.font
                            color: "#FFFFFF"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 8
                            color: parent.pressed ? clrPrimaryHover : clrPrimary
                        }
                        onClicked: currentPage = 2
                    }
                }
            }

            // AREA UTAMA TENGAH & KANAN
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 14
                spacing: 14

                // BAR ATAS: ASAL, TUJUAN, TUKAR, CARI RUTE
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 68
                    radius: 12
                    color: clrSurface
                    border.color: clrBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 16

                        // Kolom Asal
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "ASAL"; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            ComboBox {
                                id: cbAsal
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                model: wisataModel
                                currentIndex: asalId
                                textRole: "nama"
                                displayText: currentIndex + " · " + currentText
                                font.pixelSize: 12
                                font.bold: true
                                background: Rectangle { color: "transparent" }
                                onCurrentIndexChanged: if (currentIndex >= 0) asalId = currentIndex
                            }
                        }

                        Rectangle { width: 1; height: 36; color: clrBorder }

                        // Kolom Tujuan
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "TUJUAN"; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            ComboBox {
                                id: cbTujuan
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                model: wisataModel
                                currentIndex: tujuanId
                                textRole: "nama"
                                displayText: currentIndex + " · " + currentText
                                font.pixelSize: 12
                                font.bold: true
                                background: Rectangle { color: "transparent" }
                                onCurrentIndexChanged: if (currentIndex >= 0) tujuanId = currentIndex
                            }
                        }

                        Button {
                            text: "Tukar"
                            Layout.preferredWidth: 74
                            Layout.preferredHeight: 36
                            font.pixelSize: 12
                            background: Rectangle {
                                radius: 8
                                color: clrSurface
                                border.color: clrBorder
                            }
                            onClicked: {
                                var tmp = cbAsal.currentIndex
                                cbAsal.currentIndex = cbTujuan.currentIndex
                                cbTujuan.currentIndex = tmp
                                runDijkstra(cbAsal.currentIndex, cbTujuan.currentIndex)
                            }
                        }

                        Button {
                            text: "Cari Rute"
                            Layout.preferredWidth: 104
                            Layout.preferredHeight: 36
                            font.pixelSize: 12
                            font.bold: true
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: "#FFFFFF"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: parent.pressed ? clrPrimaryHover : clrPrimary
                            }
                            onClicked: runDijkstra(cbAsal.currentIndex, cbTujuan.currentIndex)
                        }
                    }
                }

                // BARIS BAWAH: KANVAS PETA JALUR WISATA + PANEL DETAIL KANAN
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    // KARTU KANVAS GRAF INTERAKTIF
                    Rectangle {
                        id: graphCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 12
                        color: clrSurface
                        border.color: clrBorder
                        clip: true

                        ColumnLayout {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 18
                            spacing: 2
                            z: 2
                            Text {
                                text: "Peta Jalur Wisata"
                                font.pixelSize: 14
                                font.bold: true
                                color: clrTextMain
                            }
                            Text {
                                text: "Klik titik untuk memilih lokasi atau memeriksa jarak antar titik"
                                font.pixelSize: 11
                                color: clrTextMuted
                            }
                        }

                        // Canvas Garis Edge & Label Bobot KM
                        Canvas {
                            id: graphCanvas
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()

                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)

                                var padX = 80
                                var padY = 85
                                var usableW = width - padX * 2
                                var usableH = height - padY * 1.6

                                for (var i = 0; i < edgeList.length; i++) {
                                    var e = edgeList[i]
                                    var nA = getWisataById(e.a)
                                    var nB = getWisataById(e.b)
                                    if (!nA || !nB) continue

                                    var x1 = padX + nA.posX * usableW
                                    var y1 = padY + nA.posY * usableH
                                    var x2 = padX + nB.posX * usableW
                                    var y2 = padY + nB.posY * usableH

                                    var activePath = isEdgeInShortestPath(e.a, e.b)

                                    // Garis Edge
                                    ctx.beginPath()
                                    ctx.moveTo(x1, y1)
                                    ctx.lineTo(x2, y2)
                                    ctx.strokeStyle = activePath ? "#14533C" : "#D6DDD9"
                                    ctx.lineWidth = activePath ? 3 : 1.5
                                    ctx.stroke()

                                    // Pill Label Jarak (km)
                                    var midX = (x1 + x2) / 2
                                    var midY = (y1 + y2) / 2
                                    var label = e.km + " km"
                                    ctx.font = activePath ? "bold 10px sans-serif" : "10px sans-serif"
                                    var tw = ctx.measureText(label).width + 12

                                    if (activePath) {
                                        ctx.fillStyle = "#14533C"
                                        ctx.beginPath()
                                        ctx.roundedRect(midX - tw / 2, midY - 9, tw, 18, 4, 4)
                                        ctx.fill()
                                        ctx.fillStyle = "#FFFFFF"
                                        ctx.textAlign = "center"
                                        ctx.textBaseline = "middle"
                                        ctx.fillText(label, midX, midY)
                                    } else {
                                        ctx.fillStyle = "#FFFFFF"
                                        ctx.fillRect(midX - tw / 2, midY - 8, tw, 16)
                                        ctx.fillStyle = "#7D8782"
                                        ctx.textAlign = "center"
                                        ctx.textBaseline = "middle"
                                        ctx.fillText(label, midX, midY)
                                    }
                                }
                            }
                        }

                        // Node Lingkaran Interaktif
                        Repeater {
                            model: wisataModel
                            delegate: Item {
                                property real padX: 80
                                property real padY: 85
                                property real usableW: graphCard.width - padX * 2
                                property real usableH: graphCard.height - padY * 1.6

                                x: padX + model.posX * usableW - 18
                                y: padY + model.posY * usableH - 18
                                width: 36
                                height: 36

                                property bool isStart: model.wId === asalId
                                property bool isEnd: model.wId === tujuanId
                                property bool isInPath: shortestPathNodes.indexOf(model.wId) !== -1

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: (isStart || isEnd || isInPath) ? 32 : 28
                                    height: width
                                    radius: width / 2
                                    color: isStart ? clrPrimary :
                                           isEnd ? clrAccentAmber :
                                           isInPath ? clrSurface : clrSurface
                                    border.color: isStart ? clrPrimary :
                                                  isEnd ? clrAccentAmber :
                                                  isInPath ? clrPrimary : "#B8C2BD"
                                    border.width: (isInPath || isStart || isEnd) ? 2.5 : 1.5

                                    Text {
                                        anchors.centerIn: parent
                                        text: model.wId
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: (isStart || isEnd) ? "#FFFFFF" : clrTextMain
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            selectedNodeId = model.wId
                                        }
                                    }
                                }

                                Text {
                                    anchors.top: parent.bottom
                                    anchors.topMargin: 4
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: model.nama
                                    font.pixelSize: 11
                                    font.bold: (isStart || isEnd || isInPath)
                                    color: (isStart || isEnd || isInPath) ? clrTextMain : clrTextMuted
                                }
                            }
                        }
                    }

                    // PANEL KANAN: RUTE TERPENDEK (DIJKSTRA) & DETAIL LOKASI TERPILIH
                    Rectangle {
                        Layout.preferredWidth: 280
                        Layout.fillHeight: true
                        radius: 12
                        color: clrSurface
                        border.color: clrBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 14

                            // Bagian Atas: Hasil Rute Dijkstra
                            Text {
                                text: "RUTE TERPENDEK (DIJKSTRA)"
                                font.pixelSize: 10
                                font.bold: true
                                color: clrTextMuted
                            }

                            RowLayout {
                                spacing: 8
                                Text {
                                    text: shortestTotalKm >= 0 ? (shortestTotalKm + " km") : "Tidak ada jalur"
                                    font.pixelSize: 26
                                    font.bold: true
                                    color: clrTextMain
                                }
                                Text {
                                    text: shortestTotalKm >= 0 ? ("· " + shortestPathNodes.length + " titik singgah") : ""
                                    font.pixelSize: 11
                                    color: clrTextMuted
                                }
                            }

                            // Stepper Vertikal Jalur Rute
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Repeater {
                                    model: shortestPathNodes
                                    delegate: RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        property var nodeObj: getWisataById(modelData)

                                        Rectangle {
                                            width: 10; height: 10; radius: 5
                                            color: index === 0 ? clrPrimary :
                                                   index === shortestPathNodes.length - 1 ? clrAccentAmber : clrSurface
                                            border.color: index === shortestPathNodes.length - 1 ? clrAccentAmber : clrPrimary
                                            border.width: 2
                                        }

                                        Text {
                                            text: nodeObj ? nodeObj.nama : ""
                                            font.pixelSize: 12
                                            font.bold: true
                                            color: clrTextMain
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: index === 0 ? "Awal" :
                                                  index === shortestPathNodes.length - 1 ? ("=" + shortestTotalKm + " km") : "+1 km"
                                            font.pixelSize: 11
                                            font.bold: index === shortestPathNodes.length - 1
                                            color: index === shortestPathNodes.length - 1 ? clrPrimary : clrTextMuted
                                        }
                                    }
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: clrBorder }

                            // Bagian Bawah: Detail Lokasi Terpilih

                            Text {
                                text: "DETAIL LOKASI TERPILIH"
                                font.pixelSize: 10
                                font.bold: true
                                color: clrTextMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    text: {
                                        var obj = getWisataById(selectedNodeId)
                                        return obj ? obj.nama : "-"
                                    }
                                    font.pixelSize: 14
                                    font.bold: true
                                    color: clrTextMain
                                }

                                RowLayout {
                                    spacing: 8

                                    Text {
                                        text: {
                                            var obj = getWisataById(selectedNodeId)
                                            return obj ? ("★ " + Number(obj.rating).toFixed(1)) : ""
                                        }
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: clrAccentAmber
                                    }

                                    Text {
                                        text: {
                                            var obj = getWisataById(selectedNodeId)
                                            return obj ? ("ID " + obj.wId + " · " + obj.kategori) : ""
                                        }
                                        font.pixelSize: 11
                                        color: clrTextMuted
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 4
                                    text: {
                                        var obj = getWisataById(selectedNodeId)
                                        return obj ? obj.deskripsi : ""
                                    }
                                    font.pixelSize: 11
                                    color: clrTextMuted
                                    wrapMode: Text.WordWrap
                                }
                            }


                            // Jalur Terhubung dari Node Terpilih
                            Text {
                                Layout.topMargin: 6
                                text: "JALUR TERHUBUNG"
                                font.pixelSize: 10
                                font.bold: true
                                color: clrTextMuted
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 6
                                model: getNeighbors(selectedNodeId)
                                delegate: RowLayout {
                                    width: parent ? parent.width : 240
                                    property var nbObj: getWisataById(modelData.tujuan)
                                    Text {
                                        text: nbObj ? nbObj.nama : ""
                                        font.pixelSize: 11
                                        color: clrTextMain
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.km + " km"
                                        font.pixelSize: 11
                                        color: clrTextMuted
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // HALAMAN 02: DAFTAR & REKOMENDASI (BUBBLE SORT & LINEAR SEARCH)
        // =====================================================================
        Item {
            Rectangle {
                anchors.fill: parent
                anchors.margins: 24
                radius: 14
                color: clrSurface
                border.color: clrBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 28
                    spacing: 18

                    // Header & Tombol Kembali
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 4
                            Text {
                                text: "Rekomendasi Destinasi Medan"
                                font.pixelSize: 20
                                font.bold: true
                                color: clrTextMain
                            }
                            Text {
                                text: "Diurutkan berdasarkan rating tertinggi (Bubble Sort) dengan pencarian nama langsung (Linear Search)."
                                font.pixelSize: 12
                                color: clrTextMuted
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            text: "← Kembali ke Peta"
                            Layout.preferredHeight: 36
                            font.pixelSize: 12
                            background: Rectangle { radius: 8; color: clrSidebarBg; border.color: clrBorder }
                            onClicked: currentPage = 0
                        }
                    }

                    // Bar Pencarian & Kontrol Urutan
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        TextField {
                            id: tableSearchInput
                            Layout.preferredWidth: 340
                            Layout.preferredHeight: 38
                            placeholderText: "Cari lokasi wisata..."
                            font.pixelSize: 12
                            leftPadding: 12
                            background: Rectangle {
                                radius: 8
                                color: clrSurface
                                border.color: tableSearchInput.activeFocus ? clrPrimary : clrBorder
                            }
                            onTextChanged: refreshTableList(text)
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            text: "Rating Tertinggi"
                            Layout.preferredWidth: 130
                            Layout.preferredHeight: 38
                            font.pixelSize: 12
                            font.bold: sortRatingDesc
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: sortRatingDesc ? "#FFFFFF" : clrTextMain
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: sortRatingDesc ? clrPrimary : clrSurface
                                border.color: sortRatingDesc ? clrPrimary : clrBorder
                            }
                            onClicked: {
                                sortRatingDesc = true
                                refreshTableList(tableSearchInput.text)
                            }
                        }

                        Button {
                            text: "Urutan ID"
                            Layout.preferredWidth: 105
                            Layout.preferredHeight: 38
                            font.pixelSize: 12
                            font.bold: !sortRatingDesc
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: !sortRatingDesc ? "#FFFFFF" : clrTextMain
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: !sortRatingDesc ? clrPrimary : clrSurface
                                border.color: !sortRatingDesc ? clrPrimary : clrBorder
                            }
                            onClicked: {
                                sortRatingDesc = false
                                refreshTableList(tableSearchInput.text)
                            }
                        }
                    }

                    // Header Tabel
                    Rectangle {
                        Layout.fillWidth: true
                        height: 36
                        color: "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            Text { text: "NO"; Layout.preferredWidth: 50; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            Text { text: "NAMA TEMPAT WISATA"; Layout.fillWidth: true; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            Text { text: "KATEGORI"; Layout.preferredWidth: 180; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            Text { text: "ID"; Layout.preferredWidth: 70; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            Text { text: "RATING"; Layout.preferredWidth: 100; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                            Text { text: "AKSI RUTE"; Layout.preferredWidth: 110; horizontalAlignment: Text.AlignRight; font.pixelSize: 10; font.bold: true; color: clrTextMuted }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: clrBorder }

                    // Baris Data Tabel
                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: tableWisataModel

                        delegate: Column {
                            width: parent ? parent.width : 900
                            Rectangle {
                                width: parent.width
                                height: 56
                                color: "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12

                                    Text { text: index + 1; Layout.preferredWidth: 50; font.pixelSize: 12; color: clrTextMuted }
                                    Text { text: model.nama; Layout.fillWidth: true; font.pixelSize: 13; font.bold: true; color: clrTextMain }
                                    Text { text: model.kategori; Layout.preferredWidth: 180; font.pixelSize: 12; color: clrTextMuted }
                                    Text { text: model.wId; Layout.preferredWidth: 70; font.pixelSize: 12; color: clrTextMuted }
                                    Text { text: "★ " + model.rating.toFixed(1); Layout.preferredWidth: 100; font.pixelSize: 12; font.bold: true; color: clrAccentAmber }
                                    Text {
                                        text: "Pilih di Peta →"
                                        Layout.preferredWidth: 110
                                        horizontalAlignment: Text.AlignRight
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: clrPrimary
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                selectedNodeId = model.wId
                                                currentPage = 0
                                                graphCanvas.requestPaint()
                                            }
                                        }
                                    }
                                }
                            }
                            Rectangle { width: parent.width; height: 1; color: "#F0F2F0" }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // HALAMAN 03: KELOLA DESTINASI & JALUR BARU
        // =====================================================================
        Item {
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "← Kembali ke Peta"
                        Layout.preferredHeight: 36
                        font.pixelSize: 12
                        background: Rectangle { radius: 8; color: clrSurface; border.color: clrBorder }
                        onClicked: currentPage = 0
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 20

                    // KARTU KIRI: TAMBAH DESTINASI BARU
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 14
                        color: clrSurface
                        border.color: clrBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 12

                            Text { text: "Tambah Destinasi Baru"; font.pixelSize: 17; font.bold: true; color: clrTextMain }
                            Text { text: "Simpan node wisata baru dan hubungkan langsung ke graf."; font.pixelSize: 12; color: clrTextMuted }

                            Text { text: "Nama Tempat Wisata"; font.pixelSize: 12; font.bold: true; color: clrTextMain; Layout.topMargin: 6 }
                            TextField {
                                id: inputNamaBaru
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                placeholderText: "Contoh: Merdeka Walk"
                                font.pixelSize: 12
                                color: clrTextMain
                                selectionColor: clrPrimary
                                selectedTextColor: "#FFFFFF"
                                placeholderTextColor: clrTextMuted

                                background: Rectangle {
                                    radius: 8
                                    color: clrSurface
                                    border.color: clrBorder
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Rating"; font.pixelSize: 12; font.bold: true; color: clrTextMain }
                                    TextField {
                                        id: inputRatingBaru
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 38
                                        text: "4.6"
                                        font.pixelSize: 12
                                        color: clrTextMain
                                selectionColor: clrPrimary
                                selectedTextColor: "#FFFFFF"
                                        placeholderTextColor: clrTextMuted
                                        background: Rectangle {
                                            radius: 8
                                            color: clrSurface
                                            border.color: clrBorder
                                        }
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Kategori"; font.pixelSize: 12; font.bold: true; color: clrTextMain }
                                    TextField {
                                        id: inputKategoriBaru
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 38
                                        text: "Kuliner"
                                        font.pixelSize: 12
                                        color: clrTextMain
                                selectionColor: clrPrimary
                                selectedTextColor: "#FFFFFF"
                                        placeholderTextColor: clrTextMuted
                                        background: Rectangle {
                                            radius: 8
                                            color: clrSurface
                                            border.color: clrBorder
                                        }
                                    }
                                }
                            }

                            Text { text: "Deskripsi Singkat"; font.pixelSize: 12; font.bold: true; color: clrTextMain }
                            TextArea {
                                id: inputDeskripsiBaru
                                Layout.fillWidth: true
                                Layout.preferredHeight: 68
                                placeholderText: "Catatan lokasi, jam buka, atau daya tarik utama..."
                                font.pixelSize: 12
                                color: clrTextMain
                                selectionColor: clrPrimary
                                selectedTextColor: "#FFFFFF"
                                placeholderTextColor: clrTextMuted
                                background: Rectangle {
                                    radius: 8
                                    color: clrSurface
                                    border.color: clrBorder
                                }
                            }

                            Text { text: "Koneksi Jalur Awal"; font.pixelSize: 12; font.bold: true; color: clrTextMain; Layout.topMargin: 4 }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Terhubung ke"; font.pixelSize: 11; color: clrTextMuted }
                                    ComboBox {
                                        id: cbKoneksiAwal
                                        Layout.fillWidth: true; Layout.preferredHeight: 38
                                        model: wisataModel
                                        textRole: "nama"
                                        displayText: currentIndex + " · " + currentText
                                        font.pixelSize: 12
                                    }
                                }
                                ColumnLayout {
                                    Layout.preferredWidth: 110
                                    Text { text: "Jarak (km)"; font.pixelSize: 11; color: clrTextMuted }
                                    TextField {
                                        id: inputJarakAwal
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 38
                                        text: "2"
                                        font.pixelSize: 12
                                        color: clrTextMain
                                selectionColor: clrPrimary
                                selectedTextColor: "#FFFFFF"
                                        placeholderTextColor: clrTextMuted
                                        background: Rectangle {
                                            radius: 8
                                            color: clrSurface
                                            border.color: clrBorder
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            Button {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                text: "Simpan Destinasi"
                                font.pixelSize: 13
                                font.bold: true
                                contentItem: Text {
                                    text: parent.text; font: parent.font; color: "#FFFFFF"
                                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle { radius: 8; color: parent.pressed ? clrPrimaryHover : clrPrimary }
                                onClicked: {
                                    if (inputNamaBaru.text.trim() === "") return

                                    var newId = wisataModel.count
                                    var rVal = parseFloat(inputRatingBaru.text)
                                    var kmVal = parseInt(inputJarakAwal.text)
                                    if (isNaN(rVal)) rVal = 4.5
                                    if (isNaN(kmVal)) kmVal = 2

                                    // Koordinat awal otomatis untuk node baru.
                                    var rx = 0.25 + ((newId * 0.19) % 0.6)
                                    var ry = 0.22 + ((newId * 0.23) % 0.65)

                                    var berhasil = wisataManager.tambahDestinasi(
                                        inputNamaBaru.text,
                                        rVal,
                                        inputKategoriBaru.text,
                                        inputDeskripsiBaru.text,
                                        rx,
                                        ry,
                                        cbKoneksiAwal.currentIndex,
                                        kmVal
                                    )

                                    if (!berhasil) return

                                    inputNamaBaru.text = ""
                                    inputDeskripsiBaru.text = ""
                                    refreshSidebarList(sidebarSearch.text)
                                    refreshTableList(tableSearchInput.text)
                                    selectedNodeId = newId
                                    currentPage = 0
                                    graphCanvas.requestPaint()
                                }
                            }
                        }
                    }

                    // KARTU KANAN: HUBUNGKAN JALUR ANTAR LOKASI & ADJACENCY LIST
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 14
                        color: clrSurface
                        border.color: clrBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 12

                            Text { text: "Hubungkan Jalur Antar Lokasi"; font.pixelSize: 17; font.bold: true; color: clrTextMain }
                            Text { text: "Tambahkan bobot jarak (km) dua arah antar destinasi yang sudah ada."; font.pixelSize: 12; color: clrTextMuted }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Layout.topMargin: 6

                                ComboBox {
                                    id: cbEdgeA
                                    Layout.fillWidth: true; Layout.preferredHeight: 38
                                    model: wisataModel; textRole: "nama"
                                    displayText: currentIndex + " · " + currentText
                                    font.pixelSize: 12
                                }
                                ComboBox {
                                    id: cbEdgeB
                                    Layout.fillWidth: true; Layout.preferredHeight: 38
                                    model: wisataModel; textRole: "nama"; currentIndex: 1
                                    displayText: currentIndex + " · " + currentText
                                    font.pixelSize: 12
                                }
                                TextField {
                                    id: inputEdgeKm
                                    Layout.preferredWidth: 80; Layout.preferredHeight: 38
                                    text: "1"
                                    font.pixelSize: 12
                                    background: Rectangle { radius: 8; color: clrSurface; border.color: clrBorder }
                                }
                            }

                            Button {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: "+ Tambah Jalur"
                                font.pixelSize: 12
                                font.bold: true
                                background: Rectangle { radius: 8; color: clrSidebarBg; border.color: clrBorder }
                                onClicked: {
                                    var kmBaru = parseInt(inputEdgeKm.text)
                                    if (isNaN(kmBaru)) kmBaru = 1

                                    var berhasil = wisataManager.tambahJalur(
                                        cbEdgeA.currentIndex,
                                        cbEdgeB.currentIndex,
                                        kmBaru
                                    )

                                    if (berhasil)
                                        runDijkstra(asalId, tujuanId)

                                    graphCanvas.requestPaint()
                                }
                            }

                            Text {
                                Layout.topMargin: 10
                                text: "STRUKTUR ADJACENCY LIST"
                                font.pixelSize: 10
                                font.bold: true
                                color: clrTextMuted
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 12
                                model: wisataModel

                                delegate: Text {
                                    property var nbs: getNeighbors(model.wId)
                                    property string nbText: {
                                        var parts = []
                                        for (var i = 0; i < nbs.length; i++) {
                                            parts.push(nbs[i].tujuan + "(" + nbs[i].km + ")")
                                        }
                                        return parts.join(", ")
                                    }
                                    text: model.wId + "  " + model.nama + "  →  " + nbText
                                    font.pixelSize: 12
                                    font.family: "monospace"
                                    color: clrTextMain
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}