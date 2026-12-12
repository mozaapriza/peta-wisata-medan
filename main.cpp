
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QDebug>

#include "WisataManager.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    QQuickStyle::setStyle("Basic");

    QQmlApplicationEngine engine;

    // Membuat objek pengelola wisata sebelum QML dijalankan
    WisataManager wisataManager;

    // Menghubungkan objek C++ ke QML
    engine.rootContext()->setContextProperty(
        "wisataManager",
        &wisataManager
        );

    qDebug() << "Jumlah wisata:" << wisataManager.count();
    qDebug() << "Jumlah jalur:" << wisataManager.edgeList().size();

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() {
            QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection
        );

    engine.loadFromModule("PetaWisataMedan", "Main");

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    return app.exec();
}
