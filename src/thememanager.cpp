/*
 * BSTUcurriculum — Cross-platform schedule app for BSTU
 * Copyright (C) 2026 overlord_zpyxkhtnvorplimbex <https://codeberg.org/overlord_zpyxkhtnvorplimbex>
 * Copyright (C) 2026 T12ASH                      <https://github.com/T12ASH>
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#include "thememanager.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QImageReader>
#include <QSettings>
#include <QStandardPaths>
#include <QtMath>

namespace {

struct AccentPreset {
    const char *id;
    const char *name;
    const char *color;
};

// A spread of hues that all keep enough contrast for white text; light
// presets automatically switch their label colour through onAccent().
const AccentPreset kAccents[] = {
    { "crimson",  "Crimson",  "#e11d48" },
    { "orange",   "Orange",   "#f97316" },
    { "amber",    "Amber",    "#f59e0b" },
    { "lime",     "Lime",     "#84cc16" },
    { "emerald",  "Emerald",  "#10b981" },
    { "teal",     "Teal",     "#0d9488" },
    { "cyan",     "Cyan",     "#06b6d4" },
    { "blue",     "Blue",     "#3b82f6" },
    { "indigo",   "Indigo",   "#6366f1" },
    { "violet",   "Violet",   "#8b5cf6" },
    { "pink",     "Pink",     "#ec4899" },
    { "graphite", "Graphite", "#52525b" },
    };

struct BackgroundPreset {
    const char *id;
    const char *name;
    const char *stops[3];
};

// Gradient presets work everywhere (no files, no permissions) and double as
// a sensible default for people who don't want a photo behind the schedule.
const BackgroundPreset kBackgrounds[] = {
    { "aurora",   "Aurora",   { "#0b1220", "#241a4d", "#4c1d95" } },
    { "sunset",   "Sunset",   { "#1a0d12", "#7c2d12", "#be123c" } },
    { "forest",   "Forest",   { "#07130f", "#064e3b", "#166534" } },
    { "ocean",    "Ocean",    { "#061019", "#0c4a6e", "#0e7490" } },
    { "graphite", "Graphite", { "#08080a", "#18181b", "#2f2f36" } },
    };

QColor mixColor(const QColor &from, const QColor &to, qreal amount)
{
    const qreal a = qBound(0.0, amount, 1.0);
    return QColor::fromRgbF(from.redF() * (1.0 - a) + to.redF() * a,
                            from.greenF() * (1.0 - a) + to.greenF() * a,
                            from.blueF() * (1.0 - a) + to.blueF() * a,
                            from.alphaF() * (1.0 - a) + to.alphaF() * a);
}

const AccentPreset *findAccent(const QString &id)
{
    for (const AccentPreset &p : kAccents) {
        if (id == QLatin1String(p.id)) {
            return &p;
        }
    }
    return nullptr;
}

const BackgroundPreset *findBackground(const QString &id)
{
    for (const BackgroundPreset &p : kBackgrounds) {
        if (id == QLatin1String(p.id)) {
            return &p;
        }
    }
    return nullptr;
}

} // namespace

ThemeManager::ThemeManager(QObject *parent)
    : QObject(parent)
    , m_accentId(QStringLiteral("crimson"))
    , m_customAccent(QColor(QStringLiteral("#e11d48")))
    , m_backgroundId(QStringLiteral("none"))
{
    load();
}

// ---------------------------------------------------------------------------
// accent
// ---------------------------------------------------------------------------

QColor ThemeManager::accentColor() const
{
    if (m_accentId == QLatin1String("custom")) {
        return m_customAccent;
    }
    if (const AccentPreset *preset = findAccent(m_accentId)) {
        return QColor(QString::fromLatin1(preset->color));
    }
    return QColor(QStringLiteral("#e11d48"));
}

QColor ThemeManager::accent() const
{
    return accentColor();
}

QColor ThemeManager::accentPressed() const
{
    return mixColor(accentColor(), QColor(Qt::black), 0.24);
}

QColor ThemeManager::accentHover() const
{
    return mixColor(accentColor(), QColor(Qt::white), 0.16);
}

QColor ThemeManager::accentSoft() const
{
    QColor c = accentColor();
    c.setAlphaF(0.16);
    return c;
}

QColor ThemeManager::accentBorder() const
{
    QColor c = accentColor();
    c.setAlphaF(0.45);
    return c;
}

QColor ThemeManager::onAccent() const
{
    const QColor c = accentColor();
    const qreal luminance = 0.2126 * c.redF() + 0.7152 * c.greenF() + 0.0722 * c.blueF();
    return luminance > 0.62 ? QColor(QStringLiteral("#121214")) : QColor(Qt::white);
}

QColor ThemeManager::onAccentMuted() const
{
    QColor c = onAccent();
    c.setAlphaF(0.78);
    return c;
}

void ThemeManager::setAccentId(const QString &id)
{
    const QString clean = id.trimmed().toLower();
    if (clean.isEmpty() || clean == m_accentId) {
        return;
    }
    if (clean != QLatin1String("custom") && !findAccent(clean)) {
        return;
    }
    m_accentId = clean;
    save();
    emit themeChanged();
}

void ThemeManager::setCustomAccent(const QColor &color)
{
    if (!color.isValid()) {
        return;
    }
    QColor opaque = color;
    opaque.setAlphaF(1.0);
    const bool wasCustom = (m_accentId == QLatin1String("custom"));
    const bool changedColor = (opaque != m_customAccent);
    m_customAccent = opaque;
    if (!changedColor && wasCustom) {
        return;
    }
    m_accentId = QStringLiteral("custom");
    save();
    emit themeChanged();
}

QVariantList ThemeManager::presets() const
{
    QVariantList list;
    for (const AccentPreset &p : kAccents) {
        QVariantMap item;
        item[QStringLiteral("id")] = QString::fromLatin1(p.id);
        item[QStringLiteral("name")] = QString::fromLatin1(p.name);
        item[QStringLiteral("color")] = QColor(QString::fromLatin1(p.color));
        list.append(item);
    }
    return list;
}

// ---------------------------------------------------------------------------
// surfaces & text
// ---------------------------------------------------------------------------

qreal ThemeManager::panelOpacity() const
{
    // With a background behind the UI the panels have to stay slightly
    // transparent, otherwise the picture is only visible in the gaps.
    return hasBackground() ? 0.90 : 1.0;
}

QColor ThemeManager::withPanelAlpha(const QColor &base) const
{
    QColor c = base;
    c.setAlphaF(panelOpacity());
    return c;
}

QColor ThemeManager::windowColor() const
{
    return QColor(QStringLiteral("#121214"));
}

QColor ThemeManager::surface() const
{
    return withPanelAlpha(QColor(QStringLiteral("#18181b")));
}

QColor ThemeManager::surfaceAlt() const
{
    return withPanelAlpha(QColor(QStringLiteral("#1c1c22")));
}

QColor ThemeManager::surfaceRaised() const
{
    return withPanelAlpha(QColor(QStringLiteral("#27272a")));
}

QColor ThemeManager::inputColor() const
{
    return withPanelAlpha(QColor(QStringLiteral("#121214")));
}

QColor ThemeManager::border() const
{
    return withPanelAlpha(QColor(QStringLiteral("#2e2e38")));
}

QColor ThemeManager::borderStrong() const
{
    return withPanelAlpha(QColor(QStringLiteral("#3f3f46")));
}

QColor ThemeManager::hoverSurface() const
{
    return withPanelAlpha(QColor(QStringLiteral("#222226")));
}

QColor ThemeManager::cardCurrent() const
{
    return withPanelAlpha(QColor(QStringLiteral("#13281c")));
}

QColor ThemeManager::cardSoon() const
{
    return withPanelAlpha(QColor(QStringLiteral("#2a1e10")));
}

QColor ThemeManager::cardPast() const
{
    return withPanelAlpha(QColor(QStringLiteral("#16161a")));
}

// ---------------------------------------------------------------------------
// background
// ---------------------------------------------------------------------------

QVariantList ThemeManager::backgroundPresets() const
{
    QVariantList list;

    QVariantMap none;
    none[QStringLiteral("id")] = QStringLiteral("none");
    none[QStringLiteral("name")] = QStringLiteral("None");
    none[QStringLiteral("colors")] = QStringList{};
    list.append(none);

    for (const BackgroundPreset &p : kBackgrounds) {
        QVariantMap item;
        item[QStringLiteral("id")] = QString::fromLatin1(p.id);
        item[QStringLiteral("name")] = QString::fromLatin1(p.name);
        item[QStringLiteral("colors")] = QStringList{ QString::fromLatin1(p.stops[0]),
                                                     QString::fromLatin1(p.stops[1]),
                                                     QString::fromLatin1(p.stops[2]) };
        list.append(item);
    }
    return list;
}

QVariantList ThemeManager::gradientColors(const QString &id) const
{
    QVariantList colors;
    if (const BackgroundPreset *preset = findBackground(id)) {
        for (const char *stop : preset->stops) {
            colors.append(QString::fromLatin1(stop));
        }
    }
    return colors;
}

void ThemeManager::setBackgroundPreset(const QString &id)
{
    const QString clean = id.trimmed().toLower();
    if (clean == m_backgroundId) {
        return;
    }
    if (clean != QLatin1String("none") && clean != QLatin1String("image") && !findBackground(clean)) {
        return;
    }
    m_backgroundId = clean;
    if (clean != QLatin1String("image")) {
        m_backgroundImage.clear();
    }
    save();
    emit backgroundChanged();
    emit themeChanged(); // panel opacity follows the background
}

void ThemeManager::setBackgroundImageFromUrl(const QUrl &url)
{
    if (!url.isValid()) {
        return;
    }

    // QFile understands "content:" URLs on Android, "file:" everywhere else,
    // so both the native Android picker and desktop dialogs are supported.
    const QString source = url.isLocalFile() ? url.toLocalFile() : url.toString();

    QImage image;
    QFile file(source);
    if (file.open(QIODevice::ReadOnly)) {
        QImageReader reader(&file);
        reader.setAutoTransform(true);
        image = reader.read();
        file.close();
    }

    if (image.isNull()) {
        QImageReader reader(source);
        reader.setAutoTransform(true);
        image = reader.read();
    }

    if (image.isNull()) {
        setLastError(QStringLiteral("image_load_failed"));
        return;
    }

    // Keep the decoded picture (and the app's memory use) reasonable on
    // phones; the background never needs more than screen resolution.
    constexpr int kMaxDimension = 2000;
    if (qMax(image.width(), image.height()) > kMaxDimension) {
        image = image.scaled(kMaxDimension, kMaxDimension,
                             Qt::KeepAspectRatio, Qt::SmoothTransformation);
    }

    QDir dir(backgroundsDir());
    if (!dir.exists() && !dir.mkpath(QStringLiteral("."))) {
        setLastError(QStringLiteral("image_save_failed"));
        return;
    }

    const QStringList oldFiles = dir.entryList({ QStringLiteral("background*.jpg") }, QDir::Files);
    for (const QString &oldName : oldFiles) {
        dir.remove(oldName);
    }

    const QString fileName = QStringLiteral("background_%1.jpg")
                                 .arg(QDateTime::currentMSecsSinceEpoch());
    const QString destination = dir.filePath(fileName);
    if (!image.save(destination, "JPG", 88)) {
        setLastError(QStringLiteral("image_save_failed"));
        return;
    }

    m_backgroundId = QStringLiteral("image");
    m_backgroundImage = QUrl::fromLocalFile(destination);
    setLastError(QString());
    save();
    emit backgroundChanged();
    emit themeChanged();
}

void ThemeManager::clearBackground()
{
    const bool hadImage = !m_backgroundImage.isEmpty();
    const bool hadPreset = (m_backgroundId != QLatin1String("none"));

    if (hadImage) {
        const QString path = m_backgroundImage.toLocalFile();
        if (!path.isEmpty()) {
            QFile::remove(path);
        }
    }
    m_backgroundImage.clear();
    m_backgroundId = QStringLiteral("none");
    setLastError(QString());

    if (hadImage || hadPreset) {
        save();
        emit backgroundChanged();
        emit themeChanged();
    }
}

void ThemeManager::setBackgroundOpacity(qreal value)
{
    const qreal clamped = qBound(0.15, value, 1.0);
    if (qFuzzyCompare(clamped, m_backgroundOpacity)) {
        return;
    }
    m_backgroundOpacity = clamped;
    save();
    emit backgroundChanged();
}

void ThemeManager::setBackgroundDim(qreal value)
{
    const qreal clamped = qBound(0.0, value, 0.85);
    if (qFuzzyCompare(clamped, m_backgroundDim)) {
        return;
    }
    m_backgroundDim = clamped;
    save();
    emit backgroundChanged();
}

void ThemeManager::resetAppearance()
{
    const bool hadImage = !m_backgroundImage.isEmpty();
    if (hadImage) {
        const QString path = m_backgroundImage.toLocalFile();
        if (!path.isEmpty()) {
            QFile::remove(path);
        }
    }
    m_accentId = QStringLiteral("crimson");
    m_customAccent = QColor(QStringLiteral("#e11d48"));
    m_backgroundId = QStringLiteral("none");
    m_backgroundImage.clear();
    m_backgroundOpacity = 1.0;
    m_backgroundDim = 0.45;
    setLastError(QString());
    save();
    emit themeChanged();
    emit backgroundChanged();
}

// ---------------------------------------------------------------------------
// persistence
// ---------------------------------------------------------------------------

QString ThemeManager::backgroundsDir()
{
    const QString base = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    return QDir(base).filePath(QStringLiteral("backgrounds"));
}

void ThemeManager::load()
{
    QSettings settings;
    settings.beginGroup(QStringLiteral("theme"));

    const QString accentId = settings.value(QStringLiteral("accentId"), QStringLiteral("crimson")).toString();
    if (accentId == QLatin1String("custom")) {
        m_accentId = QStringLiteral("custom");
    } else if (findAccent(accentId)) {
        m_accentId = accentId;
    } else {
        m_accentId = QStringLiteral("crimson");
    }

    const QColor custom(settings.value(QStringLiteral("accentColor"), QStringLiteral("#e11d48")).toString());
    if (custom.isValid()) {
        m_customAccent = custom;
    }

    const QString backgroundId = settings.value(QStringLiteral("backgroundId"), QStringLiteral("none")).toString();
    m_backgroundId = QStringLiteral("none");
    m_backgroundImage.clear();

    if (backgroundId == QLatin1String("image")) {
        const QString path = settings.value(QStringLiteral("backgroundPath")).toString();
        if (!path.isEmpty() && QFileInfo::exists(path)) {
            m_backgroundId = QStringLiteral("image");
            m_backgroundImage = QUrl::fromLocalFile(path);
        }
    } else if (findBackground(backgroundId)) {
        m_backgroundId = backgroundId;
    }

    m_backgroundOpacity = qBound(0.15,
                                 settings.value(QStringLiteral("backgroundOpacity"), 1.0).toReal(),
                                 1.0);
    m_backgroundDim = qBound(0.0,
                             settings.value(QStringLiteral("backgroundDim"), 0.45).toReal(),
                             0.85);

    settings.endGroup();
}

void ThemeManager::save() const
{
    QSettings settings;
    settings.beginGroup(QStringLiteral("theme"));
    settings.setValue(QStringLiteral("accentId"), m_accentId);
    settings.setValue(QStringLiteral("accentColor"), m_customAccent.name(QColor::HexRgb));
    settings.setValue(QStringLiteral("backgroundId"), m_backgroundId);
    settings.setValue(QStringLiteral("backgroundPath"),
                      m_backgroundImage.isLocalFile() ? m_backgroundImage.toLocalFile() : QString());
    settings.setValue(QStringLiteral("backgroundOpacity"), m_backgroundOpacity);
    settings.setValue(QStringLiteral("backgroundDim"), m_backgroundDim);
    settings.endGroup();
}

void ThemeManager::setLastError(const QString &message)
{
    if (m_lastError == message) {
        return;
    }
    m_lastError = message;
    emit lastErrorChanged();
}

void ThemeManager::clearError()
{
    setLastError(QString());
}