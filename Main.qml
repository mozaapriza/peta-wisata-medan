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

    // PALET WARNA
    readonly property color clrBgApp: "#F6F7F6"
    readonly property color clrSurface: "#FFFFFF"
    readonly property color clrSidebarBg: "#F2F4F2"
    readonly property color clrPrimary: "#14533C"
    readonly property color clrPrimaryHover: "#0F3F2D"
    readonly property color clrPrimarySoft: "#E8F1ED"
    readonly property color clrAccentAmber: "#D97706"
    readonly property color clrBorder: "#E2E6E3"
    readonly property color clrTextMain: "#181F1C"
    readonly property color clrTextMuted: "#6B7570"

    // Navigasi halaman aktif: 0 = Peta & Rute, 1 = Daftar & Rekomendasi, 2 = Kelola Destinasi
    property int currentPage: 0

    // State Peta & Rute
    property int asalId: 5
    property int tujuanId: 0
    property int selectedNodeId: 5
    property int hoveredNodeId: -1
    property real mapZoom: 1.0
    property var shortestPathNodes: [5, 25, 7, 6, 1, 0]
    property int shortestTotalKm: 6
    property string filterKategori: "Semua"
    property string sortMode: "rating" // "rating" | "abjad" | "id"

    // DATA MASTER WISATA & GRAPH
    property var wisataModel: wisataManager
    property var edgeList: wisataManager.edgeList
    // Koordinat tampilan hasil perenggangan node agar 35 titik tidak bertumpuk.
    property var nodeLayout: []

    ListModel { id: filteredSidebarModel }
    ListModel { id: tableWisataModel }

    Component.onCompleted: {
        // Awal aplikasi langsung urutkan rating pakai C++ Bubble Sort (Anggota 3)
        wisataManager.sortWisataByRating()
        refreshSidebarList("")
        refreshTableList("")
        calculateNodeLayout()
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

    // Mengatur ulang koordinat visual dengan gaya force-directed sederhana.
    // Data jarak dan struktur graph C++ tidak diubah.
    function calculateNodeLayout() {
        var count = wisataModel.count
        var points = []
        for (var i = 0; i < count; i++) {
            var w = wisataModel.get(i)
            points.push({ id: w.wId, x: w.posX, y: w.posY, ox: w.posX, oy: w.posY })
        }
        // Repulsi antartitik + tarikan ringan ke koordinat awal.
        for (var step = 0; step < 180; step++) {
            for (var a = 0; a < count; a++) {
                for (var b = a + 1; b < count; b++) {
                    var dx = points[b].x - points[a].x
                    var dy = points[b].y - points[a].y
                    var dist = Math.sqrt(dx * dx + dy * dy) || 0.001
                    var minDist = 0.075
                    if (dist < minDist) {
                        var push = (minDist - dist) * 0.018
                        var ux = dx / dist
                        var uy = dy / dist
                        points[a].x -= ux * push
                        points[a].y -= uy * push
                        points[b].x += ux * push
                        points[b].y += uy * push
                    }
                }
            }
            for (var k = 0; k < count; k++) {
                points[k].x += (points[k].ox - points[k].x) * 0.012
                points[k].y += (points[k].oy - points[k].y) * 0.012
                points[k].x = Math.max(0.055, Math.min(0.945, points[k].x))
                points[k].y = Math.max(0.075, Math.min(0.925, points[k].y))
            }
        }
        nodeLayout = points
        graphCanvas.requestPaint()
    }

    function displayPosX(id) {
        for (var i = 0; i < nodeLayout.length; i++)
            if (nodeLayout[i].id === id) return nodeLayout[i].x
        var w = getWisataById(id)
        return w ? w.posX : 0.5
    }

    function displayPosY(id) {
        for (var i = 0; i < nodeLayout.length; i++)
            if (nodeLayout[i].id === id) return nodeLayout[i].y
        var w = getWisataById(id)
        return w ? w.posY : 0.5
    }

    // =========================================================================
    // LOGIKA BUBBLE SORT & LINEAR SEARCH
    // =========================================================================
    function refreshSidebarList(keyword) {
        filteredSidebarModel.clear()
        // Selalu pastikan model C++ terurut berdasarkan rating (Bubble Sort C++)
        wisataManager.sortWisataByRating()

        // Panggil Linear Search C++
        var hasilCari = wisataManager.searchWisataByName(keyword)

        for (var i = 0; i < hasilCari.length; i++) {
            var w = hasilCari[i]
            var matchKat = (filterKategori === "Semua" ||
                            w.kategori.toLowerCase().indexOf(filterKategori.toLowerCase()) !== -1)
            if (matchKat) {
                filteredSidebarModel.append({
                    wId: w.wId,
                    nama: w.nama,
                    kategori: w.kategori,
                    rating: w.rating
                })
            }
        }
    }

    function refreshTableList(keyword) {
        tableWisataModel.clear()

        // Pilih 3 mode urutan lewat fungsi Bubble Sort di C++ WisataManager
        if (sortMode === "rating") {
            wisataManager.sortWisataByRating()
        } else if (sortMode === "abjad") {
            wisataManager.sortWisataByName()
        } else {
            wisataManager.resetUrutanDefault()
        }

        // Ambil hasil pencarian dari Linear Search C++
        var hasilCari = wisataManager.searchWisataByName(keyword)

        for (var i = 0; i < hasilCari.length; i++) {
            var w = hasilCari[i]
            tableWisataModel.append({
                wId: w.wId,
                nama: w.nama,
                kategori: w.kategori,
                rating: w.rating
            })
        }
    }

    // =========================================================================
    // LOGIKA DIJKSTRA (DARI C++ WISATAMANAGER)
    // =========================================================================
    function runDijkstra(startId, endId) {
        var hasil = wisataManager.dijkstraRuteTerpendek(startId, endId)
        if (!hasil || !hasil.ditemukan) {
            shortestPathNodes = []
            shortestTotalKm = -1
        } else {
            shortestPathNodes = hasil.path
            shortestTotalKm = hasil.totalKm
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
    // KONTEN UTAMA (3 HALAMAN)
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
                                    onClicked: {
                                        currentPage = index
                                        if (index === 0) refreshSidebarList(sidebarSearch.text)
                                        if (index === 1) refreshTableList(tableSearchInput.text)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: clrBorder }

                    // Cari Lokasi (Linear Search C++)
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
                            model: ["Semua", "Sejarah", "Religi", "Museum", "Alam", "Edukasi"]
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

                    // Daftar Destinasi Terurut Rating (Bubble Sort C++)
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
                                textRole: "nama"
                                displayText: {
                                    var obj = getWisataById(asalId)
                                    return obj ? (obj.wId + " · " + obj.nama) : ""
                                }
                                font.pixelSize: 12
                                font.bold: true
                                background: Rectangle { color: "transparent" }
                                onActivated: {
                                    var item = wisataModel.get(currentIndex)
                                    if (item) asalId = item.wId
                                }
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
                                textRole: "nama"
                                displayText: {
                                    var obj = getWisataById(tujuanId)
                                    return obj ? (obj.wId + " · " + obj.nama) : ""
                                }
                                font.pixelSize: 12
                                font.bold: true
                                background: Rectangle { color: "transparent" }
                                onActivated: {
                                    var item = wisataModel.get(currentIndex)
                                    if (item) tujuanId = item.wId
                                }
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
                                var tmp = asalId
                                asalId = tujuanId
                                tujuanId = tmp
                                runDijkstra(asalId, tujuanId)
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
                            onClicked: runDijkstra(asalId, tujuanId)
                        }
                    }
                }

                // BARIS BAWAH: KANVAS PETA JALUR WISATA + PANEL DETAIL KANAN
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    // KARTU KANVAS GRAF INTERAKTIF (RAPI & ANTI-TUMPUK)
                    Rectangle {
                        id: graphCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 12
                        color: clrSurface
                        border.color: clrBorder
                        clip: true

                        // Header Kiri Atas Kanvas
                        ColumnLayout {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 18
                            spacing: 2
                            z: 10
                            Text {
                                text: "Peta Jalur Wisata"
                                font.pixelSize: 14
                                font.bold: true
                                color: clrTextMain
                            }
                            Text {
                                text: "Arahkan kursor atau klik titik untuk melihat nama lokasi & jarak"
                                font.pixelSize: 11
                                color: clrTextMuted
                            }
                        }

                        // Kontrol Zoom di Pojok Kanan Atas Kanvas
                        Row {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 16
                            spacing: 6
                            z: 10

                            Button {
                                text: "−"
                                width: 30; height: 30
                                onClicked: mapZoom = Math.max(0.8, mapZoom - 0.2)
                                background: Rectangle { radius: 6; color: clrSurface; border.color: clrBorder }
                            }
                            Button {
                                text: Math.round(mapZoom * 100) + "%"
                                width: 52; height: 30
                                font.pixelSize: 11
                                onClicked: mapZoom = 1.0
                                background: Rectangle { radius: 6; color: clrSurface; border.color: clrBorder }
                            }
                            Button {
                                text: "+"
                                width: 30; height: 30
                                onClicked: mapZoom = Math.min(2.2, mapZoom + 0.2)
                                background: Rectangle { radius: 6; color: clrSurface; border.color: clrBorder }
                            }
                        }

                        // Legenda warna node dan garis graf
                        Row {
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 18
                            anchors.bottomMargin: 14
                            spacing: 14
                            z: 15
                            Rectangle {
                                width: 10; height: 10; radius: 5; color: clrPrimary
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text { text: "Titik awal"; font.pixelSize: 10; color: clrTextMuted; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                width: 10; height: 10; radius: 5; color: clrAccentAmber
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text { text: "Tujuan"; font.pixelSize: 10; color: clrTextMuted; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle { width: 18; height: 3; radius: 2; color: clrPrimary; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Rute terpendek"; font.pixelSize: 10; color: clrTextMuted; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle { width: 18; height: 2; radius: 2; color: "#71877B"; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Jalur lain"; font.pixelSize: 10; color: clrTextMuted; anchors.verticalCenter: parent.verticalCenter }
                        }

                        // Area Peta yang Bisa Digeser (Flickable) & Di-Zoom
                        Flickable {
                            anchors.fill: parent
                            contentWidth: graphCard.width * mapZoom
                            contentHeight: graphCard.height * mapZoom
                            boundsBehavior: Flickable.StopAtBounds

                            Item {
                                id: mapContainer
                                width: graphCard.width * mapZoom
                                height: graphCard.height * mapZoom

                                // Canvas Garis Edge & Label Bobot KM
                                Canvas {
                                    id: graphCanvas
                                    anchors.fill: parent
                                    onWidthChanged: requestPaint()
                                    onHeightChanged: requestPaint()

                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)

                                        var padX = 75
                                        var padY = 85
                                        var usableW = width - padX * 2
                                        var usableH = height - padY * 1.5

                                        // 1. Gambar semua garis biasa terlebih dahulu (di belakang)
                                        for (var i = 0; i < edgeList.length; i++) {
                                            var e = edgeList[i]
                                            if (isEdgeInShortestPath(e.a, e.b)) continue
                                            var nA = getWisataById(e.a)
                                            var nB = getWisataById(e.b)
                                            if (!nA || !nB) continue

                                            ctx.beginPath()
                                            ctx.moveTo(padX + displayPosX(nA.wId) * usableW, padY + displayPosY(nA.wId) * usableH)
                                            ctx.lineTo(padX + displayPosX(nB.wId) * usableW, padY + displayPosY(nB.wId) * usableH)
                                            ctx.strokeStyle = "#C7D1CB"
                                            ctx.lineWidth = 1.5
                                            ctx.stroke()
                                        }

                                        // 2. Gambar garis jalur terpendek Dijkstra & label KM-nya di lapisan atas
                                        var placedDistanceLabels = []
                                        for (var j = 0; j < edgeList.length; j++) {
                                            var ep = edgeList[j]
                                            var isSelectedEdge = (ep.a === selectedNodeId || ep.b === selectedNodeId ||
                                                                  ep.a === hoveredNodeId || ep.b === hoveredNodeId)
                                            var activePath = isEdgeInShortestPath(ep.a, ep.b)
                                            if (!activePath) continue

                                            var pA = getWisataById(ep.a)
                                            var pB = getWisataById(ep.b)
                                            if (!pA || !pB) continue

                                            var x1 = padX + displayPosX(pA.wId) * usableW
                                            var y1 = padY + displayPosY(pA.wId) * usableH
                                            var x2 = padX + displayPosX(pB.wId) * usableW
                                            var y2 = padY + displayPosY(pB.wId) * usableH

                                            ctx.beginPath()
                                            ctx.moveTo(x1, y1)
                                            ctx.lineTo(x2, y2)
                                            ctx.strokeStyle = activePath ? "#14533C" : "#71877B"
                                            ctx.lineWidth = activePath ? 4 : 2.2
                                            ctx.stroke()

                                            // Penempatan label jarak dengan pemeriksaan area (bounding box).
                                            // Label akan mencari ruang kosong di sekitar ruas jalur.
                                            var dx = x2 - x1
                                            var dy = y2 - y1
                                            var len = Math.sqrt(dx * dx + dy * dy) || 1

                                            var pathIndex = 0
                                            for (var k = 0; k < shortestPathNodes.length - 1; k++) {
                                                var u = shortestPathNodes[k]
                                                var v = shortestPathNodes[k + 1]
                                                if ((u === ep.a && v === ep.b) ||
                                                    (u === ep.b && v === ep.a)) {
                                                    pathIndex = k
                                                    break
                                                }
                                            }

                                            var label = ep.km + " km"
                                            ctx.font = "bold 10px sans-serif"
                                            var tw = ctx.measureText(label).width + 14
                                            var th = 20
                                            var nxv = dy / len
                                            var nyv = -dx / len
                                            var txv = dx / len
                                            var tyv = dy / len
                                            var safePosition = false
                                            var midX = 0
                                            var midY = 0

                                            // Mencoba beberapa sisi dan jarak dari ruas.
                                            var candidates = [
                                                { side: 1, offset: 28, along: 0 },
                                                { side: -1, offset: 28, along: 0 },
                                                { side: 1, offset: 42, along: 12 },
                                                { side: -1, offset: 42, along: -12 },
                                                { side: 1, offset: 56, along: -12 },
                                                { side: -1, offset: 56, along: 12 },
                                                { side: 1, offset: 70, along: 0 },
                                                { side: -1, offset: 70, along: 0 },
                                                { side: 1, offset: 84, along: 16 },
                                                { side: -1, offset: 84, along: -16 }
                                            ]

                                            for (var c = 0; c < candidates.length; c++) {
                                                var candidate = candidates[c]
                                                var cx = (x1 + x2) / 2 +
                                                         nxv * candidate.offset * candidate.side +
                                                         txv * candidate.along
                                                var cy = (y1 + y2) / 2 +
                                                         nyv * candidate.offset * candidate.side +
                                                         tyv * candidate.along
                                                var left = cx - tw / 2
                                                var right = cx + tw / 2
                                                var top = cy - th / 2
                                                var bottom = cy + th / 2
                                                var collision = false

                                                // Jangan menutupi node mana pun.
                                                for (var n = 0; n < wisataModel.count; n++) {
                                                    var node = wisataModel.get(n)
                                                    var nodeX = padX + displayPosX(node.wId) * usableW
                                                    var nodeY = padY + displayPosY(node.wId) * usableH
                                                    var radius = 17
                                                    if (right > nodeX - radius &&
                                                        left < nodeX + radius &&
                                                        bottom > nodeY - radius &&
                                                        top < nodeY + radius) {
                                                        collision = true
                                                        break
                                                    }
                                                }

                                                // Jangan menimpa label jarak yang sudah ditempatkan.
                                                if (!collision) {
                                                    for (var q = 0; q < placedDistanceLabels.length; q++) {
                                                        var prior = placedDistanceLabels[q]
                                                        if (right > prior.left - 5 &&
                                                            left < prior.right + 5 &&
                                                            bottom > prior.top - 5 &&
                                                            top < prior.bottom + 5) {
                                                            collision = true
                                                            break
                                                        }
                                                    }
                                                }

                                                // Pastikan label tetap berada di dalam area kanvas.
                                                if (!collision && left >= 6 && right <= width - 6 &&
                                                    top >= 6 && bottom <= height - 6) {
                                                    midX = cx
                                                    midY = cy
                                                    safePosition = true
                                                    break
                                                }
                                            }

                                            // Jika tidak ada ruang yang aman, label ruas ini disembunyikan.
                                            if (safePosition) {
                                                placedDistanceLabels.push({
                                                    left: midX - tw / 2,
                                                    right: midX + tw / 2,
                                                    top: midY - th / 2,
                                                    bottom: midY + th / 2
                                                })
                                                ctx.fillStyle = "#14533C"
                                                ctx.beginPath()
                                                ctx.roundedRect(midX - tw / 2, midY - th / 2, tw, th, 5, 5)
                                                ctx.fill()
                                                ctx.fillStyle = "#FFFFFF"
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
                                        property real padX: 75
                                        property real padY: 85
                                        property real usableW: mapContainer.width - padX * 2
                                        property real usableH: mapContainer.height - padY * 1.5

                                        property bool isStart: model.wId === asalId
                                        property bool isEnd: model.wId === tujuanId
                                        property bool isSelected: model.wId === selectedNodeId
                                        property bool isHovered: model.wId === hoveredNodeId
                                        property bool isInPath: shortestPathNodes.indexOf(model.wId) !== -1
                                        property bool showFullLabel: isStart || isEnd || isSelected || isHovered || (mapZoom >= 2.0 && isInPath)

                                        x: padX + displayPosX(model.wId) * usableW - 14
                                        y: padY + displayPosY(model.wId) * usableH - 14
                                        width: 28
                                        height: 28
                                        z: (isHovered || isSelected) ? 20 : (isStart || isEnd || isInPath) ? 10 : 1

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: (isStart || isEnd || isHovered || isSelected) ? 26 : 20
                                            height: width
                                            radius: width / 2
                                            color: isStart ? clrPrimary :
                                                   isEnd ? clrAccentAmber :
                                                   isSelected ? clrPrimarySoft : clrSurface
                                            border.color: isStart ? clrPrimary :
                                                          isEnd ? clrAccentAmber :
                                                          (isInPath || isSelected || isHovered) ? clrPrimary : "#9FB0A7"
                                            border.width: (isInPath || isStart || isEnd || isSelected || isHovered) ? 2.2 : 1.5

                                            Text {
                                                anchors.centerIn: parent
                                                text: model.wId
                                                font.pixelSize: 9
                                                font.bold: true
                                                color: (isStart || isEnd) ? "#FFFFFF" : clrTextMain
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onEntered: {
                                                    hoveredNodeId = model.wId
                                                    graphCanvas.requestPaint()
                                                }
                                                onExited: {
                                                    if (hoveredNodeId === model.wId) {
                                                        hoveredNodeId = -1
                                                        graphCanvas.requestPaint()
                                                    }
                                                }
                                                onClicked: {
                                                    selectedNodeId = model.wId
                                                    graphCanvas.requestPaint()
                                                }
                                            }
                                        }

                                        // Pill Label Nama (Hanya tampil jika node penting / di-hover / di-zoom)
                                        Rectangle {
                                            visible: showFullLabel
                                            anchors.bottom: parent.top
                                            anchors.bottomMargin: 4
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: nodeLabelText.implicitWidth + 12
                                            height: 20
                                            radius: 5
                                            color: isStart ? clrPrimary :
                                                   isEnd ? clrAccentAmber : clrSurface
                                            border.color: (isStart || isEnd) ? "transparent" : clrBorder

                                            Text {
                                                id: nodeLabelText
                                                anchors.centerIn: parent
                                                text: model.nama
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: (isStart || isEnd) ? "#FFFFFF" : clrTextMain
                                            }
                                        }
                                    }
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
                                                  index === shortestPathNodes.length - 1 ? ("=" + shortestTotalKm + " km") : "Singgah"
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
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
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
                                        elide: Text.ElideRight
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
        // HALAMAN 02: DAFTAR & REKOMENDASI (BUBBLE SORT & LINEAR SEARCH C++)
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
                                text: "Pengurutan menggunakan Bubble Sort C++ (Rating, Abjad A–Z, ID) dan pencarian nama langsung dengan Linear Search C++."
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

                    // Bar Pencarian & Kontrol Urutan (3 Mode Bubble Sort C++)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        TextField {
                            id: tableSearchInput
                            Layout.preferredWidth: 320
                            Layout.preferredHeight: 38
                            placeholderText: "Cari lokasi atau kategori wisata..."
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
                            font.bold: sortMode === "rating"
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: sortMode === "rating" ? "#FFFFFF" : clrTextMain
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: sortMode === "rating" ? clrPrimary : clrSurface
                                border.color: sortMode === "rating" ? clrPrimary : clrBorder
                            }
                            onClicked: {
                                sortMode = "rating"
                                refreshTableList(tableSearchInput.text)
                            }
                        }

                        Button {
                            text: "Abjad (A–Z)"
                            Layout.preferredWidth: 110
                            Layout.preferredHeight: 38
                            font.pixelSize: 12
                            font.bold: sortMode === "abjad"
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: sortMode === "abjad" ? "#FFFFFF" : clrTextMain
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: sortMode === "abjad" ? clrPrimary : clrSurface
                                border.color: sortMode === "abjad" ? clrPrimary : clrBorder
                            }
                            onClicked: {
                                sortMode = "abjad"
                                refreshTableList(tableSearchInput.text)
                            }
                        }

                        Button {
                            text: "Urutan ID"
                            Layout.preferredWidth: 100
                            Layout.preferredHeight: 38
                            font.pixelSize: 12
                            font.bold: sortMode === "id"
                            contentItem: Text {
                                text: parent.text
                                font: parent.font
                                color: sortMode === "id" ? "#FFFFFF" : clrTextMain
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: 8
                                color: sortMode === "id" ? clrPrimary : clrSurface
                                border.color: sortMode === "id" ? clrPrimary : clrBorder
                            }
                            onClicked: {
                                sortMode = "id"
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
                                        displayText: {
                                            var item = wisataModel.get(currentIndex)
                                            return item ? (item.wId + " · " + item.nama) : ""
                                        }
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

                                    var rx = 0.25 + ((newId * 0.19) % 0.6)
                                    var ry = 0.22 + ((newId * 0.23) % 0.65)

                                    var koneksiItem = wisataModel.get(cbKoneksiAwal.currentIndex)
                                    var koneksiId = koneksiItem ? koneksiItem.wId : 0

                                    var berhasil = wisataManager.tambahDestinasi(
                                        inputNamaBaru.text,
                                        rVal,
                                        inputKategoriBaru.text,
                                        inputDeskripsiBaru.text,
                                        rx,
                                        ry,
                                        koneksiId,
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
                                    displayText: {
                                        var item = wisataModel.get(currentIndex)
                                        return item ? (item.wId + " · " + item.nama) : ""
                                    }
                                    font.pixelSize: 12
                                }
                                ComboBox {
                                    id: cbEdgeB
                                    Layout.fillWidth: true; Layout.preferredHeight: 38
                                    model: wisataModel; textRole: "nama"; currentIndex: 1
                                    displayText: {
                                        var item = wisataModel.get(currentIndex)
                                        return item ? (item.wId + " · " + item.nama) : ""
                                    }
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

                                    var itemA = wisataModel.get(cbEdgeA.currentIndex)
                                    var itemB = wisataModel.get(cbEdgeB.currentIndex)
                                    var idA = itemA ? itemA.wId : 0
                                    var idB = itemB ? itemB.wId : 1

                                    var berhasil = wisataManager.tambahJalur(
                                        idA,
                                        idB,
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