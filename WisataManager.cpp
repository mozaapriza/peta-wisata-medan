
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
        { 0, "Istana Maimun", "Sejarah", 4.7,
         "Istana bersejarah Kesultanan Deli dengan arsitektur Melayu, Islam, dan Eropa.",
         0.48, 0.59 },

        { 1, "Tjong A Fie Mansion", "Sejarah", 4.6,
         "Rumah bersejarah tokoh Tionghoa Medan di kawasan Kesawan.",
         0.30, 0.43 },

        { 2, "Museum Negeri Sumatera Utara", "Museum", 4.5,
         "Museum terbesar di Sumatera Utara dengan koleksi sejarah dan budaya daerah.",
         0.68, 0.68 },

        { 3, "Rahmat International Wildlife Museum", "Museum", 4.7,
         "Museum konservasi satwa liar internasional di Jalan S. Parman Medan.",
         0.27, 0.56 },

        { 4, "Museum Perkebunan Indonesia", "Museum", 4.6,
         "Museum sejarah perkebunan Nusantara di kawasan Brigjen Katamso.",
         0.58, 0.73 },

        { 5, "Pos Bloc Medan", "Sejarah & Kuliner", 4.7,
         "Ruang kreatif anak muda dan kuliner lokal di gedung Kantor Pos lama.",
         0.48, 0.20 },

        { 6, "Kawasan Kota Tua Kesawan", "Sejarah", 4.6,
         "Koridor bangunan kolonial tua dan pusat wisata kuliner malam Medan.",
         0.19, 0.35 },

        { 7, "Gedung London Sumatera", "Sejarah", 4.6,
         "Bangunan cagar budaya bergaya Eropa klasik di kawasan Kota Lama.",
         0.39, 0.25 },

        { 8, "Masjid Raya Al-Mashun", "Religi", 4.8,
         "Masjid ikonik Kota Medan bergaya arsitektur Timur Tengah, India, dan Spanyol.",
         0.65, 0.53 },

        { 9, "Graha Maria Annai Velangkanni", "Religi", 4.8,
         "Gereja Katolik bergaya arsitektur kuil Indo-Mogul yang unik di Tanjung Selamat.",
         0.13, 0.68 },

        { 10, "Vihara Gunung Timur", "Religi", 4.7,
         "Vihara Taoisme terbesar di Kota Medan yang berada di tepi Sungai Babura.",
         0.32, 0.63 },

        { 11, "Kuil Shri Mariamman", "Religi", 4.6,
         "Kuil Hindu tertua di Kota Medan sejak 1884 di kawasan Kampung Madras.",
         0.35, 0.55 },

        { 12, "Masjid Agung Sumatera Utara", "Religi", 4.8,
         "Masjid megah dengan menara ikonik di pusat pemerintahan Kota Medan.",
         0.23, 0.27 },

        { 13, "Danau Siombak", "Alam & Taman", 4.0,
         "Danau buatan eksotis di Medan Marelan dengan jembatan kayu dan perahu wisata.",
         0.55, 0.12 },

        { 14, "Taman Cadika Pramuka", "Alam & Taman", 4.5,
         "Ruang terbuka hijau luas dengan danau buatan dan area berkuda di Medan Johor.",
         0.50, 0.82 },

        { 15, "Taman Beringin", "Alam & Taman", 4.5,
         "Taman kota rindang di kawasan Sudirman untuk bersantai dan olahraga.",
         0.13, 0.48 },

        { 16, "Taman Ahmad Yani", "Alam & Taman", 4.5,
         "Taman kota bersejarah dengan pepohonan rindang di Jalan Imam Bonjol.",
         0.43, 0.70 },

        { 17, "Taman Sri Deli", "Alam & Taman", 4.3,
         "Taman bersejarah peninggalan Sultan Deli tepat di depan Masjid Raya Al-Mashun.",
         0.76, 0.57 },

        { 18, "Taman Burung Cemara Asri", "Alam & Taman", 4.5,
         "Kawasan danau dan habitat burung bangau di kompleks Cemara Asri.",
         0.76, 0.25 },

        { 19, "Ekowisata Mangrove Sicanang", "Alam & Taman", 4.3,
         "Kawasan konservasi hutan bakau dan jembatan tracking di Belawan.",
         0.55, 0.04 },

        { 20, "Penangkaran Buaya Asam Kumbang", "Edukasi & Keluarga", 4.2,
         "Penangkaran buaya terbesar di Indonesia yang berdiri sejak tahun 1959.",
         0.10, 0.57 },

        { 21, "Hairos Waterpark", "Edukasi & Keluarga", 4.3,
         "Taman rekreasi air keluarga di jalur Medan–Berastagi.",
         0.12, 0.80 },

        { 22, "Wonders Water World", "Edukasi & Keluarga", 4.4,
         "Wahana permainan air modern di kawasan CBD Polonia Medan.",
         0.67, 0.78 },

        { 23, "The Le Hu Garden", "Alam & Taman", 4.4,
         "Taman bunga, danau, dan spot foto asri di kawasan Deli Tua.",
         0.66, 0.95 },

        { 24, "Medan Zoo", "Edukasi & Keluarga", 3.6,
         "Kebun binatang dan kawasan wisata edukasi satwa di Simalingkar.",
         0.34, 0.86 },

        { 25, "Lapangan Merdeka Medan", "Sejarah", 4.5,
         "Alun-alun bersejarah titik nol Kilometer Kota Medan.",
         0.66, 0.32 },

        { 26, "Lapangan Benteng", "Alam & Taman", 4.5,
         "Lapangan hijau pusat kegiatan olahraga dan acara publik di pusat kota.",
         0.31, 0.17 },

        { 27, "Kampung Madras (Little India)", "Sejarah & Kuliner", 4.5,
         "Kawasan budaya India Medan dengan kuliner khas dan kuil bersejarah.",
         0.17, 0.59 },

        { 28, "Taman Edukasi Avros", "Edukasi & Keluarga", 4.4,
         "Wisata edukasi alam dan kegiatan luar ruang di tepi Sungai Deli.",
         0.55, 0.76 },

        { 29, "Merci Windmill & Sunflower Garden", "Edukasi & Keluarga", 4.5,
         "Wisata foto kincir angin bergaya Belanda dan taman bunga matahari.",
         0.73, 0.87 },

        { 30, "Budayaland", "Edukasi & Keluarga", 4.1,
         "Taman rekreasi keluarga dan kuliner bernuansa budaya di Tanjung Morawa.",
         0.88, 0.66 },

        { 31, "Maha Vihara Maitreya", "Religi", 4.7,
         "Salah satu vihara terbesar di Asia Tenggara yang berada di Cemara Asri.",
         0.87, 0.25 },

        { 32, "T-Garden Little Bali in Medan", "Alam & Taman", 4.2,
         "Wisata alam bernuansa Bali dengan pemandangan perbukitan dan danau.",
         0.29, 0.96 },

        { 33, "Kampung Outbound Pancur Batu", "Edukasi & Keluarga", 4.5,
         "Area wisata outbound, edukasi alam, dan rekreasi keluarga di Pancur Batu.",
         0.09, 0.91 },

        { 34, "Museum Uang Sumatera", "Museum", 4.0,
         "Museum koleksi mata uang kuno dan sejarah keuangan di Gedung Juang 45.",
         0.68, 0.48 }
    };

    adjList.clear();
    adjList.resize(m_wisata.size());

    // ZONA 1: PUSAT KOTA & KESAWAN
    tambahJalur(0, 8, 1);
    tambahJalur(8, 17, 1);
    tambahJalur(0, 17, 1);
    tambahJalur(0, 1, 2);
    tambahJalur(1, 6, 1);
    tambahJalur(6, 7, 1);
    tambahJalur(7, 25, 1);
    tambahJalur(25, 5, 1);
    tambahJalur(7, 34, 1);
    tambahJalur(1, 34, 1);

    // ZONA 2: PETISAH, MADRAS & BENTENG
    tambahJalur(25, 26, 2);
    tambahJalur(26, 12, 1);
    tambahJalur(12, 15, 1);
    tambahJalur(15, 27, 1);
    tambahJalur(27, 11, 1);
    tambahJalur(11, 10, 1);
    tambahJalur(10, 3, 1);
    tambahJalur(3, 15, 1);

    // ZONA 3: MEDAN BARU, POLONIA & JOHOR
    tambahJalur(3, 16, 2);
    tambahJalur(16, 0, 2);
    tambahJalur(16, 4, 2);
    tambahJalur(4, 2, 2);
    tambahJalur(2, 8, 2);
    tambahJalur(4, 22, 3);
    tambahJalur(22, 28, 3);
    tambahJalur(28, 14, 3);
    tambahJalur(14, 29, 4);
    tambahJalur(29, 23, 6);

    // ZONA 4: MEDAN SELATAN, SELAYANG & PANCUR BATU
    tambahJalur(14, 9, 6);
    tambahJalur(9, 20, 4);
    tambahJalur(20, 3, 7);
    tambahJalur(9, 21, 6);
    tambahJalur(21, 24, 6);
    tambahJalur(14, 24, 9);
    tambahJalur(24, 23, 7);
    tambahJalur(21, 33, 5);
    tambahJalur(33, 32, 4);
    tambahJalur(24, 32, 6);

    // ZONA 5: MEDAN TIMUR, CEMARA, TANJUNG MORAWA & MARELAN
    tambahJalur(5, 18, 8);
    tambahJalur(18, 31, 1);
    tambahJalur(18, 13, 12);
    tambahJalur(5, 13, 15);
    tambahJalur(13, 19, 8);
    tambahJalur(8, 30, 14);
    tambahJalur(29, 30, 12);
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
            if (m_wisata[j].nama.compare(
                    m_wisata[j + 1].nama,
                    Qt::CaseInsensitive) > 0) {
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

// =========================================================
// DIJKSTRA RUTE TERPENDEK
// =========================================================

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
