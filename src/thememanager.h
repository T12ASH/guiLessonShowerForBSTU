/*
 * BSTUcurriculum — Cross-platform schedule app for BSTU
 * Copyright (C) 2026 overlord_zpyxkhtnvorplimbex <https://codeberg.org/overlord_zpyxkhtnvorplimbex>
 * Copyright (C) 2026 T12ASH                      <https://github.com/T12ASH>
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#ifndef THEMEMANAGER_H
#define THEMEMANAGER_H

#include <QObject>
#include <QColor>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Application-wide appearance settings: accent (button) palette, derived
// surface/text tokens, and the optional background image or gradient.
// Exposed to QML as the `Theme` singleton, so every component can bind to
// Theme.accent / Theme.surface / ... instead of hard-coded hex values.
class ThemeManager : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Theme)
    QML_SINGLETON

    // ---- accent palette -------------------------------------------------
    Q_PROPERTY(QString accentId READ accentId WRITE setAccentId NOTIFY themeChanged)
    Q_PROPERTY(QColor accent READ accent NOTIFY themeChanged)
    Q_PROPERTY(QColor accentPressed READ accentPressed NOTIFY themeChanged)
    Q_PROPERTY(QColor accentHover READ accentHover NOTIFY themeChanged)
    Q_PROPERTY(QColor accentSoft READ accentSoft NOTIFY themeChanged)
    Q_PROPERTY(QColor accentBorder READ accentBorder NOTIFY themeChanged)
    Q_PROPERTY(QColor onAccent READ onAccent NOTIFY themeChanged)
    Q_PROPERTY(QColor onAccentMuted READ onAccentMuted NOTIFY themeChanged)
    Q_PROPERTY(QColor customAccent READ customAccent WRITE setCustomAccent NOTIFY themeChanged)
    Q_PROPERTY(QString accentHex READ accentHex NOTIFY themeChanged)
    Q_PROPERTY(QVariantList presets READ presets CONSTANT)

    // ---- surfaces & text ------------------------------------------------
    Q_PROPERTY(QString themeMode READ themeMode WRITE setThemeMode NOTIFY themeChanged)
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(QColor windowColor READ windowColor NOTIFY themeChanged)
    Q_PROPERTY(QColor surface READ surface NOTIFY themeChanged)
    Q_PROPERTY(QColor surfaceAlt READ surfaceAlt NOTIFY themeChanged)
    Q_PROPERTY(QColor surfaceRaised READ surfaceRaised NOTIFY themeChanged)
    Q_PROPERTY(QColor inputColor READ inputColor NOTIFY themeChanged)
    Q_PROPERTY(QColor border READ border NOTIFY themeChanged)
    Q_PROPERTY(QColor borderStrong READ borderStrong NOTIFY themeChanged)
    Q_PROPERTY(QColor hoverSurface READ hoverSurface NOTIFY themeChanged)
    Q_PROPERTY(QColor textPrimary READ textPrimary NOTIFY themeChanged)
    Q_PROPERTY(QColor textSecondary READ textSecondary NOTIFY themeChanged)
    Q_PROPERTY(QColor textTertiary READ textTertiary NOTIFY themeChanged)
    Q_PROPERTY(QColor textBody READ textBody NOTIFY themeChanged)
    Q_PROPERTY(QColor cardCurrent READ cardCurrent NOTIFY themeChanged)
    Q_PROPERTY(QColor cardSoon READ cardSoon NOTIFY themeChanged)
    Q_PROPERTY(QColor cardPast READ cardPast NOTIFY themeChanged)
    Q_PROPERTY(qreal panelOpacity READ panelOpacity NOTIFY themeChanged)

    // ---- background -----------------------------------------------------
    Q_PROPERTY(QString backgroundId READ backgroundId NOTIFY backgroundChanged)
    Q_PROPERTY(QUrl backgroundImage READ backgroundImage NOTIFY backgroundChanged)
    Q_PROPERTY(bool hasBackground READ hasBackground NOTIFY backgroundChanged)
    Q_PROPERTY(qreal backgroundOpacity READ backgroundOpacity WRITE setBackgroundOpacity NOTIFY backgroundChanged)
    Q_PROPERTY(qreal backgroundDim READ backgroundDim WRITE setBackgroundDim NOTIFY backgroundChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit ThemeManager(QObject *parent = nullptr);

    QString accentId() const { return m_accentId; }
    Q_INVOKABLE void setAccentId(const QString &id);

    QColor accent() const;
    QColor accentPressed() const;
    QColor accentHover() const;
    QColor accentSoft() const;
    QColor accentBorder() const;
    QColor onAccent() const;
    QColor onAccentMuted() const;
    QColor customAccent() const { return m_customAccent; }
    QString accentHex() const { return accentColor().name(QColor::HexRgb); }
    Q_INVOKABLE void setCustomAccent(const QColor &color);

    QVariantList presets() const;

    QString themeMode() const { return m_themeMode; }
    bool isLight() const { return m_themeMode == QLatin1String("light"); }
    Q_INVOKABLE void setThemeMode(const QString &mode);

    QColor windowColor() const;
    QColor surface() const;
    QColor surfaceAlt() const;
    QColor surfaceRaised() const;
    QColor inputColor() const;
    QColor border() const;
    QColor borderStrong() const;
    QColor hoverSurface() const;
    QColor textPrimary() const { return QColor(isLight() ? QStringLiteral("#18181b") : QStringLiteral("#ffffff")); }
    QColor textSecondary() const { return QColor(isLight() ? QStringLiteral("#52525b") : QStringLiteral("#a1a1aa")); }
    QColor textTertiary() const { return QColor(QStringLiteral("#71717a")); }
    QColor textBody() const { return QColor(isLight() ? QStringLiteral("#27272a") : QStringLiteral("#d4d4d8")); }
    QColor cardCurrent() const;
    QColor cardSoon() const;
    QColor cardPast() const;
    qreal panelOpacity() const;

    QString backgroundId() const { return m_backgroundId; }
    QUrl backgroundImage() const { return m_backgroundImage; }
    bool hasBackground() const { return m_backgroundId != QStringLiteral("none"); }
    qreal backgroundOpacity() const { return m_backgroundOpacity; }
    Q_INVOKABLE void setBackgroundOpacity(qreal value);
    qreal backgroundDim() const { return m_backgroundDim; }
    Q_INVOKABLE void setBackgroundDim(qreal value);
    QString lastError() const { return m_lastError; }
    Q_INVOKABLE void setBackgroundImageFromUrl(const QUrl &url);
    Q_INVOKABLE void clearBackground();
    Q_INVOKABLE void resetAppearance();
    Q_INVOKABLE void clearError();

signals:
    void themeChanged();
    void backgroundChanged();
    void lastErrorChanged();

private:
    QColor accentColor() const;
    QColor withPanelAlpha(const QColor &base) const;
    void load();
    void save() const;
    void setLastError(const QString &message);
    static QString backgroundsDir();

    QString m_themeMode;
    QString m_accentId;
    QColor m_customAccent;
    QString m_backgroundId;
    QUrl m_backgroundImage;
    qreal m_backgroundOpacity = 1.0;
    qreal m_backgroundDim = 0.45;
    QString m_lastError;
};

#endif // THEMEMANAGER_H