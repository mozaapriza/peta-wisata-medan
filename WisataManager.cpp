#include "WisataManager.h"

#include <QHash>
#include <QVariant>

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
          "Ikon Kesultanan Deli dengan arsitektur Melayu, Islam, dan Eropa di pusat kota.",
          0.22, 0.56 },
        { 1, "Mesjid Raya Al-Mashun", "Budaya & Religi", 4.8,
          "Masjid bersejarah peninggalan Kesultanan Deli dengan gaya arsitektur Maroko dan Timur Tengah.",
          0.38, 0.16 },
        { 2, "Tjong A Fie Mansion", "Sejarah", 4.6,
          "Rumah bersejarah berarsitektur Tionghoa, Eropa, dan Melayu di kawasan Kesawan.",
          0.41, 0.44 },
        { 3, "Rahmat Zoo & Gallery", "Rekreasi", 4.7,
          "Galeri satwa internasional dan museum konservasi di Jalan S. Parman Medan.",
          0.68, 0.62 },
        { 4, "Taman Kebun Bunga", "Rekreasi", 4.4,
          "Ruang terbuka hijau dan pusat aktivitas olahraga warga di jantung Kota Medan.",
          0.54, 0.30 },
        { 5, "Medan Zoo (Simalingkar)", "Rekreasi", 4.2,
          "Kebun binatang dan kawasan wisata edukasi keluarga di wilayah Medan Tuntungan.",
          0.84, 0.86 }
    };

    adjList.clear();
    adjList.resize(m_wisata.size());

    // Graph tidak berarah: setiap jalur disimpan pada kedua node.
    tambahJalur(0, 1, 1);
    tambahJalur(0, 2, 1);
    tambahJalur(0, 4, 3);
    tambahJalur(0, 3, 3);
    tambahJalur(0, 5, 15);
    tambahJalur(2, 4, 2);
    tambahJalur(4, 3, 2);
    tambahJalur(3, 5, 13);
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

    // Hubungkan node baru dengan destinasi pilihan pada form.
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

    // Adjacency List untuk Graph tidak berarah.
    updateOrInsert(adjList[asalId], tujuanId);
    updateOrInsert(adjList[tujuanId], asalId);

    emit graphChanged();
    return true;
}

QVariantList WisataManager::edgeList() const
{
    QVariantList hasil;

    // Kembalikan setiap edge satu kali agar sesuai dengan Canvas QML.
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