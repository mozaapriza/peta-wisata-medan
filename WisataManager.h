#ifndef WISATAMANAGER_H
#define WISATAMANAGER_H

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <vector>

struct Wisata {
    int wId;
    QString nama;
    QString kategori;
    double rating;
    QString deskripsi;
    double posX;
    double posY;
};

struct Edge {
    int tujuan;
    int km;
};

class WisataManager : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(QVariantList edgeList READ edgeList NOTIFY graphChanged)

public:
    enum WisataRoles {
        WIdRole = Qt::UserRole + 1,
        NamaRole,
        KategoriRole,
        RatingRole,
        DeskripsiRole,
        PosXRole,
        PosYRole
    };

    explicit WisataManager(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int count() const;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    QVariantList edgeList() const;

    Q_INVOKABLE QVariantMap get(int row) const;
    Q_INVOKABLE bool tambahDestinasi(const QString &nama,
                                     double rating,
                                     const QString &kategori,
                                     const QString &deskripsi,
                                     double posX,
                                     double posY,
                                     int terhubungKe,
                                     int jarakKm);
    Q_INVOKABLE bool tambahJalur(int asalId, int tujuanId, int jarakKm);

    // =====================================
    // SORTING (BUBBLE SORT) & LINEAR SEARCH
    // =====================================
    Q_INVOKABLE void sortWisataByRating();
    Q_INVOKABLE void sortWisataByName();
    Q_INVOKABLE void resetUrutanDefault();
    Q_INVOKABLE QVariantList searchWisataByName(const QString &keyword) const;

    // shortest path (dijkstra)
    Q_INVOKABLE QVariantMap dijkstraRuteTerpendek(int asalId, int tujuanId) const;

signals:
    void countChanged();
    void graphChanged();

private:
    bool idValid(int id) const;
    void muatDataAwal();

    std::vector<Wisata> m_wisata;
    std::vector<std::vector<Edge>> adjList;
};

#endif