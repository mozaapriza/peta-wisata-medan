#include "WisataManager.h"

#include <QHash>
#include <QVariant>
#include <algorithm>
#include <limits>
#include <queue>
#include <utility>

WisataManager::WisataManager(QObject *parent)
    : QAbstractListModel(parent)
{
    muatDataAwal();
}

int WisataManager::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return static_cast<int>(m_wisata.size());
}

int WisataManager::count() const
{
    return rowCount();
}

QVariant WisataManager::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 ||
        index.row() >= static_cast<int>(m_wisata.size())) {
        return {};
    }

    const Wisata &w = m_wisata.at(index.row());

    switch (role) {
    case WIdRole:       return w.wId;
    case NamaRole:      return w.nama;
    case KategoriRole:  return w.kategori;
    case RatingRole:    return w.rating;
    case DeskripsiRole: return w.deskripsi;
    case PosXRole:      return w.posX;
    case PosYRole:      return w.posY;
    default:            return {};
    }
}

QHash<int, QByteArray> WisataManager::roleNames() const
{
    return {
        { WIdRole, "wId" },
        { NamaRole, "nama" },
        { KategoriRole, "kategori" },
        { RatingRole, "rating" },
        { DeskripsiRole, "deskripsi" },
        { PosXRole, "posX" },
        { PosYRole, "posY" }
    };
}

QVariantMap WisataManager::get(int row) const
{
    if (row < 0 || row >= static_cast<int>(m_wisata.size()))
        return {};

    const Wisata &w = m_wisata.at(row);

    return {
        { "wId", w.wId },
        { "nama", w.nama },
        { "kategori", w.kategori },
        { "rating", w.rating },
        { "deskripsi", w.deskripsi },
        { "posX", w.posX },
        { "posY", w.posY }
    };
}

bool WisataManager::idValid(int id) const
{
    return id >= 0 && id < static_cast<int>(m_wisata.size());
}

void WisataManager::muatDataAwal()
{
    m_wisata = {
        { 0,  "Istana Maimun", "Sejarah", 4.7,
         "Istana bersejarah Kesultanan Deli dengan arsitektur Melayu, Islam, dan Eropa.",
         0.52, 0.56 },
        { 1,  "Tjong A Fie Mansion", "Sejarah", 4.6,
         "Rumah bersejarah tokoh Tionghoa Medan di kawasan Kesawan.",
         0.49, 0.44 },
        { 2,  "Museum Negeri Sumatera Utara", "Museum", 4.5,
         "Museum terbesar di Sumatera Utara dengan koleksi sejarah dan budaya daerah.",
         0.60, 0.64 },
        { 3,  "Rahmat International Wildlife Museum", "Museum", 4.7,
         "Museum konservasi satwa liar internasional di Jalan S. Parman Medan.",
         0.37, 0.52 },
        { 4,  "Museum Perkebunan Indonesia", "Museum", 4.6,
         "Museum sejarah perkebunan Nusantara di kawasan Brigjen Katamso.",
         0.54, 0.68 },
        { 5,  "Pos Bloc Medan", "Sejarah & Kuliner", 4.7,
         "Ruang kreatif anak muda dan kuliner lokal di gedung Kantor Pos lama.",
         0.50, 0.34 },
        { 6,  "Kawasan Kota Tua Kesawan", "Sejarah", 4.6,
         "Koridor bangunan kolonial tua dan pusat wisata kuliner malam Medan.",
         0.47, 0.41 },
        { 7,  "Gedung London Sumatera", "Sejarah", 4.6,
         "Bangunan cagar budaya bergaya Eropa klasik di kawasan Kota Lama.",
         0.46, 0.38 },
        { 8,  "Masjid Raya Al-Mashun", "Religi", 4.8,
         "Masjid ikonik Kota Medan bergaya arsitektur Timur Tengah, India, dan Spanyol.",
         0.57, 0.58 },
        { 9,  "Graha Maria Annai Velangkanni", "Religi", 4.8,
         "Gereja Katolik bergaya arsitektur kuil Indo-Mogul yang unik di Tanjung Selamat.",
         0.20, 0.68 },
        { 10, "Vihara Gunung Timur", "Religi", 4.7,
         "Vihara Taoisme terbesar di Kota Medan yang berada di tepi Sungai Babura.",
         0.39, 0.55 },
        { 11, "Kuil Shri Mariamman", "Religi", 4.6,
         "Kuil Hindu tertua di Kota Medan sejak 1884 di kawasan Kampung Madras.",
         0.40, 0.49 },
        { 12, "Masjid Agung Sumatera Utara", "Religi", 4.8,
         "Masjid megah dengan menara ikonik di pusat pemerintahan Kota Medan.",
         0.42, 0.42 },
        { 13, "Danau Siombak", "Alam & Taman", 4.0,
         "Danau buatan eksotis di Medan Marelan dengan jembatan kayu dan perahu wisata.",
         0.54, 0.14 },
        { 14, "Taman Cadika Pramuka", "Alam & Taman", 4.5,
         "Ruang terbuka hijau luas dengan danau buatan dan area berkuda di Medan Johor.",
         0.48, 0.78 },
        { 15, "Taman Beringin", "Alam & Taman", 4.5,
         "Taman kota rindang di kawasan Sudirman untuk bersantai dan olahraga.",
         0.41, 0.46 },
        { 16, "Taman Ahmad Yani", "Alam & Taman", 4.5,
         "Taman kota bersejarah dengan pepohonan rindang di Jalan Imam Bonjol.",
         0.45, 0.54 },
        { 17, "Taman Sri Deli", "Alam & Taman", 4.3,
         "Taman bersejarah peninggalan Sultan Deli tepat di depan Masjid Raya Al-Mashun.",
         0.55, 0.60 },
        { 18, "Taman Burung Cemara Asri", "Alam & Taman", 4.5,
         "Kawasan danau dan habitat burung bangau di kompleks Cemara Asri.",
         0.66, 0.28 },
        { 19, "Ekowisata Mangrove Sicanang", "Alam & Taman", 4.3,
         "Kawasan konservasi hutan bakau dan jembatan tracking di Belawan.",
         0.56, 0.06 },
        { 20, "Penangkaran Buaya Asam Kumbang", "Edukasi & Keluarga", 4.2,
         "Penangkaran buaya terbesar di Indonesia yang berdiri sejak tahun 1959.",
         0.22, 0.58 },
        { 21, "Hairos Waterpark", "Edukasi & Keluarga", 4.3,
         "Taman rekreasi air keluarga di jalur Medan–Berastagi.",
         0.22, 0.80 },
        { 22, "Wonders Water World", "Edukasi & Keluarga", 4.4,
         "Wahana permainan air modern di kawasan CBD Polonia Medan.",
         0.50, 0.71 },
        { 23, "The Le Hu Garden", "Alam & Taman", 4.4,
         "Taman bunga, danau, dan spot foto asri di kawasan Deli Tua.",
         0.46, 0.92 },
        { 24, "Medan Zoo", "Edukasi & Keluarga", 3.6,
         "Kebun binatang dan kawasan wisata edukasi satwa di Simalingkar.",
         0.34, 0.86 },
        { 25, "Lapangan Merdeka Medan", "Sejarah", 4.5,
         "Alun-alun bersejarah titik nol Kilometer Kota Medan.",
         0.48, 0.36 },
        { 26, "Lapangan Benteng", "Alam & Taman", 4.5,
         "Lapangan hijau pusat kegiatan olahraga dan acara publik di pusat kota.",
         0.44, 0.39 },
        { 27, "Kampung Madras (Little India)", "Sejarah & Kuliner", 4.5,
         "Kawasan budaya India Medan dengan kuliner khas dan kuil bersejarah.",
         0.39, 0.47 },
        { 28, "Taman Edukasi Avros", "Edukasi & Keluarga", 4.4,
         "Wisata edukasi alam dan kegiatan luar ruang di tepi Sungai Deli.",
         0.49, 0.74 },
        { 29, "Merci Windmill & Sunflower Garden", "Edukasi & Keluarga", 4.5,
         "Wisata foto kincir angin bergaya Belanda dan taman bunga matahari.",
         0.56, 0.84 },
        { 30, "Budayaland", "Edukasi & Keluarga", 4.1,
         "Taman rekreasi keluarga dan kuliner bernuansa budaya di Tanjung Morawa.",
         0.78, 0.72 },
        { 31, "Maha Vihara Maitreya", "Religi", 4.7,
         "Salah satu vihara terbesar di Asia Tenggara yang berada di Cemara Asri.",
         0.72, 0.26 },
        { 32, "T-Garden Little Bali in Medan", "Alam & Taman", 4.2,
         "Wisata alam bernuansa Bali dengan pemandangan perbukitan dan danau.",
         0.32, 0.94 },
        { 33, "Kampung Outbound Pancur Batu", "Edukasi & Keluarga", 4.5,
         "Area wisata outbound, edukasi alam, dan rekreasi keluarga di Pancur Batu.",
         0.20, 0.90 },
        { 34, "Museum Uang Sumatera", "Museum", 4.0,
         "Museum koleksi mata uang kuno dan sejarah keuangan di Gedung Juang 45.",
         0.48, 0.41 }
    };

    adjList.clear();
    adjList.resize(m_wisata.size());

    // ZONA 1: PUSAT KOTA & KESAWAN
    tambahJalur(0, 8, 1);    // Istana Maimun <-> Masjid Raya Al-Mashun (1 km)
    tambahJalur(8, 17, 1);   // Masjid Raya Al-Mashun <-> Taman Sri Deli (1 km)
    tambahJalur(0, 17, 1);   // Istana Maimun <-> Taman Sri Deli (1 km)
    tambahJalur(0, 1, 2);    // Istana Maimun <-> Tjong A Fie Mansion (2 km)
    tambahJalur(1, 6, 1);    // Tjong A Fie Mansion <-> Kawasan Kota Tua Kesawan (1 km)
    tambahJalur(6, 7, 1);    // Kawasan Kota Tua Kesawan <-> Gedung London Sumatera (1 km)
    tambahJalur(7, 25, 1);   // Gedung London Sumatera <-> Lapangan Merdeka Medan (1 km)
    tambahJalur(25, 5, 1);   // Lapangan Merdeka Medan <-> Pos Bloc Medan (1 km)
    tambahJalur(7, 34, 1);   // Gedung London Sumatera <-> Museum Uang Sumatera (1 km)
    tambahJalur(1, 34, 1);   // Tjong A Fie Mansion <-> Museum Uang Sumatera (1 km)

    // ZONA 2: PETISAH, MADRAS & BENTENG
    tambahJalur(25, 26, 2);  // Lapangan Merdeka Medan <-> Lapangan Benteng (2 km)
    tambahJalur(26, 12, 1);  // Lapangan Benteng <-> Masjid Agung Sumatera Utara (1 km)
    tambahJalur(12, 15, 1);  // Masjid Agung SU <-> Taman Beringin (1 km)
    tambahJalur(15, 27, 1);  // Taman Beringin <-> Kampung Madras (1 km)
    tambahJalur(27, 11, 1);  // Kampung Madras <-> Kuil Shri Mariamman (1 km)
    tambahJalur(11, 10, 1);  // Kuil Shri Mariamman <-> Vihara Gunung Timur (1 km)
    tambahJalur(10, 3, 1);   // Vihara Gunung Timur <-> Rahmat Wildlife Museum (1 km)
    tambahJalur(3, 15, 1);   // Rahmat Wildlife Museum <-> Taman Beringin (1 km)

    // ZONA 3: MEDAN BARU, POLONIA & JOHOR
    tambahJalur(3, 16, 2);   // Rahmat Wildlife Museum <-> Taman Ahmad Yani (2 km)
    tambahJalur(16, 0, 2);   // Taman Ahmad Yani <-> Istana Maimun (2 km)
    tambahJalur(16, 4, 2);   // Taman Ahmad Yani <-> Museum Perkebunan Indonesia (2 km)
    tambahJalur(4, 2, 2);    // Museum Perkebunan Indonesia <-> Museum Negeri SU (2 km)
    tambahJalur(2, 8, 2);    // Museum Negeri SU <-> Masjid Raya Al-Mashun (2 km)
    tambahJalur(4, 22, 3);   // Museum Perkebunan Indonesia <-> Wonders Water World (3 km)
    tambahJalur(22, 28, 3);  // Wonders Water World <-> Taman Edukasi Avros (3 km)
    tambahJalur(28, 14, 3);  // Taman Edukasi Avros <-> Taman Cadika Pramuka (3 km)
    tambahJalur(14, 29, 4);  // Taman Cadika Pramuka <-> Merci Windmill (4 km)
    tambahJalur(29, 23, 6);  // Merci Windmill <-> The Le Hu Garden (6 km)

    // ZONA 4: MEDAN SELATAN, SELAYANG & PANCUR BATU
    tambahJalur(14, 9, 6);   // Taman Cadika Pramuka <-> Graha Maria Annai Velangkanni (6 km)
    tambahJalur(9, 20, 4);   // Graha Maria Annai Velangkanni <-> Penangkaran Buaya Asam Kumbang (4 km)
    tambahJalur(20, 3, 7);   // Penangkaran Buaya Asam Kumbang <-> Rahmat Wildlife Museum (7 km)
    tambahJalur(9, 21, 6);   // Graha Maria Annai Velangkanni <-> Hairos Waterpark (6 km)
    tambahJalur(21, 24, 6);  // Hairos Waterpark <-> Medan Zoo (6 km)
    tambahJalur(14, 24, 9);  // Taman Cadika Pramuka <-> Medan Zoo (9 km)
    tambahJalur(24, 23, 7);  // Medan Zoo <-> The Le Hu Garden (7 km)
    tambahJalur(21, 33, 5);  // Hairos Waterpark <-> Kampung Outbound Pancur Batu (5 km)
    tambahJalur(33, 32, 4);  // Kampung Outbound Pancur Batu <-> T-Garden Little Bali (4 km)
    tambahJalur(24, 32, 6);  // Medan Zoo <-> T-Garden Little Bali (6 km)

    // ZONA 5: MEDAN TIMUR, CEMARA, TANJUNG MORAWA & MARELAN
    tambahJalur(5, 18, 8);   // Pos Bloc Medan <-> Taman Burung Cemara Asri (8 km)
    tambahJalur(18, 31, 1);  // Taman Burung Cemara Asri <-> Maha Vihara Maitreya (1 km)
    tambahJalur(18, 13, 12); // Taman Burung Cemara Asri <-> Danau Siombak (12 km)
    tambahJalur(5, 13, 15);  // Pos Bloc Medan <-> Danau Siombak (15 km)
    tambahJalur(13, 19, 8);  // Danau Siombak <-> Ekowisata Mangrove Sicanang (8 km)
    tambahJalur(8, 30, 14);  // Masjid Raya Al-Mashun <-> Budayaland (14 km)
    tambahJalur(29, 30, 12); // Merci Windmill <-> Budayaland (12 km)
}

bool WisataManager::tambahDestinasi(const QString &nama,
                                    double rating,
                                    const QString &kategori,
                                    const QString &deskripsi,
                                    double posX,
                                    double posY,
                                    int terhubungKe,
                                    int jarakKm)
{
    const QString namaBersih = nama.trimmed();
    const QString kategoriBersih = kategori.trimmed();

    if (namaBersih.isEmpty() ||
        rating < 0.0 || rating > 5.0 ||
        posX < 0.0 || posX > 1.0 ||
        posY < 0.0 || posY > 1.0 ||
        !idValid(terhubungKe) ||
        jarakKm <= 0) {
        return false;
    }

    const int newId = static_cast<int>(m_wisata.size());
    const Wisata wisataBaru {
        newId,
        namaBersih,
        kategoriBersih.isEmpty() ? QStringLiteral("Wisata") : kategoriBersih,
        rating,
        deskripsi.trimmed().isEmpty()
            ? QStringLiteral("Destinasi wisata baru di Kota Medan.")
            : deskripsi.trimmed(),
        posX,
        posY
    };

    beginInsertRows(QModelIndex(), newId, newId);
    m_wisata.push_back(wisataBaru);
    adjList.emplace_back();
    endInsertRows();

    const bool jalurBerhasil = tambahJalur(newId, terhubungKe, jarakKm);

    emit countChanged();
    emit graphChanged();

    return jalurBerhasil;
}

bool WisataManager::tambahJalur(int asalId, int tujuanId, int jarakKm)
{
    if (!idValid(asalId) || !idValid(tujuanId) ||
        asalId == tujuanId || jarakKm <= 0) {
        return false;
    }

    auto updateOrInsert = [jarakKm](std::vector<Edge> &edges, int tujuan) {
        for (Edge &edge : edges) {
            if (edge.tujuan == tujuan) {
                edge.km = jarakKm;
                return;
            }
        }
        edges.push_back({ tujuan, jarakKm });
    };

    updateOrInsert(adjList[asalId], tujuanId);
    updateOrInsert(adjList[tujuanId], asalId);

    emit graphChanged();
    return true;
}

QVariantList WisataManager::edgeList() const
{
    QVariantList hasil;

    for (int asal = 0; asal < static_cast<int>(adjList.size()); ++asal) {
        for (const Edge &edge : adjList[asal]) {
            if (asal < edge.tujuan) {
                hasil.append(QVariantMap {
                    { "a", asal },
                    { "b", edge.tujuan },
                    { "km", edge.km }
                });
            }
        }
    }

    return hasil;
}

// =========================================================
// SORTING (BUBBLE SORT) & LINEAR SEARCH
// =========================================================

void WisataManager::sortWisataByRating()
{
    const int n = static_cast<int>(m_wisata.size());
    if (n <= 1) return;

    beginResetModel();
    for (int i = 0; i < n - 1; ++i) {
        bool adaPertukaran = false;
        for (int j = 0; j < n - i - 1; ++j) {
            if (m_wisata[j].rating < m_wisata[j + 1].rating) {
                std::swap(m_wisata[j], m_wisata[j + 1]);
                adaPertukaran = true;
            }
        }
        if (!adaPertukaran) break;
    }
    endResetModel();
}

void WisataManager::sortWisataByName()
{
    const int n = static_cast<int>(m_wisata.size());
    if (n <= 1) return;

    beginResetModel();
    for (int i = 0; i < n - 1; ++i) {
        bool adaPertukaran = false;
        for (int j = 0; j < n - i - 1; ++j) {
            if (m_wisata[j].nama.compare(m_wisata[j + 1].nama, Qt::CaseInsensitive) > 0) {
                std::swap(m_wisata[j], m_wisata[j + 1]);
                adaPertukaran = true;
            }
        }
        if (!adaPertukaran) break;
    }
    endResetModel();
}

void WisataManager::resetUrutanDefault()
{
    const int n = static_cast<int>(m_wisata.size());
    if (n <= 1) return;

    beginResetModel();
    for (int i = 0; i < n - 1; ++i) {
        bool adaPertukaran = false;
        for (int j = 0; j < n - i - 1; ++j) {
            if (m_wisata[j].wId > m_wisata[j + 1].wId) {
                std::swap(m_wisata[j], m_wisata[j + 1]);
                adaPertukaran = true;
            }
        }
        if (!adaPertukaran) break;
    }
    endResetModel();
}

QVariantList WisataManager::searchWisataByName(const QString &keyword) const
{
    QVariantList hasilPencarian;
    const QString kataKunci = keyword.trimmed();

    for (int i = 0; i < static_cast<int>(m_wisata.size()); ++i) {
        const Wisata &w = m_wisata[i];
        if (kataKunci.isEmpty() ||
            w.nama.contains(kataKunci, Qt::CaseInsensitive) ||
            w.kategori.contains(kataKunci, Qt::CaseInsensitive)) {
            hasilPencarian.append(QVariantMap {
                { "row", i },
                { "wId", w.wId },
                { "nama", w.nama },
                { "kategori", w.kategori },
                { "rating", w.rating },
                { "deskripsi", w.deskripsi },
                { "posX", w.posX },
                { "posY", w.posY }
            });
        }
    }

    return hasilPencarian;
}

// dijkstra rute terpendek
QVariantMap WisataManager::dijkstraRuteTerpendek(int asalId, int tujuanId) const
{
    if (!idValid(asalId) || !idValid(tujuanId)) {
        return {
            { "ditemukan", false },
            { "path", QVariantList() },
            { "totalKm", -1 }
        };
    }

    const int n = static_cast<int>(adjList.size());
    const int INF = std::numeric_limits<int>::max();

    std::vector<int> dist(n, INF);
    std::vector<int> parent(n, -1);

    using Pair = std::pair<int, int>;
    std::priority_queue<Pair, std::vector<Pair>, std::greater<Pair>> pq;

    dist[asalId] = 0;
    pq.push({ 0, asalId });

    while (!pq.empty()) {
        const auto [jarakSekarang, u] = pq.top();
        pq.pop();

        if (jarakSekarang > dist[u])
            continue;

        if (u == tujuanId)
            break;

        for (const Edge &edge : adjList[u]) {
            const int v = edge.tujuan;
            if (dist[u] != INF && dist[u] + edge.km < dist[v]) {
                dist[v] = dist[u] + edge.km;
                parent[v] = u;
                pq.push({ dist[v], v });
            }
        }
    }

    if (dist[tujuanId] == INF) {
        return {
            { "ditemukan", false },
            { "path", QVariantList() },
            { "totalKm", -1 }
        };
    }

    std::vector<int> jalur;
    for (int curr = tujuanId; curr != -1; curr = parent[curr]) {
        jalur.push_back(curr);
    }
    std::reverse(jalur.begin(), jalur.end());

    QVariantList pathList;
    for (int nodeId : jalur) {
        pathList.append(nodeId);
    }

    return {
        { "ditemukan", true },
        { "path", pathList },
        { "totalKm", dist[tujuanId] }
    };
}