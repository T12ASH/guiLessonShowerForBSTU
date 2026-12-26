/*
 * BSTUcurriculum — Cross-platform schedule app for BSTU
 * Copyright (C) 2026 overlord_zpyxkhtnvorplimbex <https://codeberg.org/overlord_zpyxkhtnvorplimbex>
 * Copyright (C) 2026 T12ASH                      <https://github.com/T12ASH>
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */


#include "schedulemanager.h"

#include <QCoreApplication>
#include <QGuiApplication>
#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTextStream>
#include <QDebug>
#include <QStandardPaths>
#include <QDateTime>
#include <QIcon>
#include <QUrl>
#include <QRegularExpression>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QTimer>
#include <algorithm>
#include <QSettings>
#include <QLocale>
#include <QThread>
#include <QPointer>
#include <QMetaObject>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QCryptographicHash>
#include "teacher_api.h"

static QString stripHtml(QString text)
{
    static QRegularExpression tagRegex("<[^>]*>");
    text.replace(tagRegex, "");
    text.replace("&nbsp;", " ");
    text.replace("&amp;", "&");
    text.replace("&quot;", "\"");
    text.replace("&lt;", "<");
    text.replace("&gt;", ">");
    return text.trimmed();
}

static QString normalizeTeacherDisplayName(QString name)
{
    name.replace(QLatin1Char('_'), QLatin1Char(' '));
    static const QRegularExpression multiSpace(QStringLiteral("\\s+"));
    name.replace(multiSpace, QStringLiteral(" "));
    return name.trimmed();
}

static QString stripTeacherTitles(QString raw)
{
    raw = normalizeTeacherDisplayName(raw);
    raw.replace(QChar(0x0451), QChar(0x0435)); // ё -> е
    raw.replace(QChar(0x0401), QChar(0x0415)); // Ё -> Е

    static const QStringList titlePrefixes = {
        QStringLiteral("проф."), QStringLiteral("профессор"),
        QStringLiteral("доц."), QStringLiteral("доцент"),
        QStringLiteral("ст.преп."), QStringLiteral("ст. преп."), QStringLiteral("старший преподаватель"),
        QStringLiteral("преп."), QStringLiteral("преподаватель"),
        QStringLiteral("асс."), QStringLiteral("ассистент"),
        QStringLiteral("зав.каф."), QStringLiteral("зав. каф."), QStringLiteral("зав. кафедрой"),
        QStringLiteral("к.т.н."), QStringLiteral("д.т.н."), QStringLiteral("к.ф.-м.н."),
        QStringLiteral("д.ф.-м.н."), QStringLiteral("к.э.н."), QStringLiteral("д.э.н.")
    };

    bool changed = true;
    while (changed) {
        changed = false;
        const QString lower = raw.toLower();
        for (const QString &prefix : titlePrefixes) {
            if (lower.startsWith(prefix)) {
                raw = raw.mid(prefix.size());
                while (!raw.isEmpty() && (raw.at(0).isSpace() || raw.at(0) == QLatin1Char('.') || raw.at(0) == QLatin1Char(',') || raw.at(0) == QLatin1Char('-'))) {
                    raw.remove(0, 1);
                }
                changed = true;
                break;
            }
        }
    }
    return raw.trimmed();
}

static QStringList teacherNameTokens(const QString &raw)
{
    const QString cleaned = stripTeacherTitles(raw).toLower();
    static const QRegularExpression sep(QStringLiteral("[^\\p{L}\\p{Nd}-]+"));
    const QStringList rawParts = cleaned.split(sep, Qt::SkipEmptyParts);
    return rawParts;
}

static bool isAbbreviatedTeacherName(const QString &raw)
{
    const QString stripped = stripTeacherTitles(raw);
    if (stripped.contains(QLatin1Char('.'))) {
        return true;
    }
    const QStringList tokens = teacherNameTokens(stripped);
    if (tokens.size() >= 2 && tokens.at(1).size() <= 1) {
        return true;
    }
    if (tokens.size() >= 3 && tokens.at(2).size() <= 1) {
        return true;
    }
    return false;
}

static bool teacherTokenMatches(const QString &a, const QString &b)
{
    if (a == b) return true;
    if (a.size() == 1 && b.startsWith(a)) return true;
    if (b.size() == 1 && a.startsWith(b)) return true;
    return false;
}

static bool teacherTokensMatch(const QStringList &qTokens, const QStringList &cTokens)
{
    if (qTokens.isEmpty() || cTokens.isEmpty()) {
        return false;
    }
    if (qTokens.at(0) != cTokens.at(0)) {
        return false;
    }
    if (qTokens.size() >= 2 && cTokens.size() >= 2 && !teacherTokenMatches(qTokens.at(1), cTokens.at(1))) {
        return false;
    }
    if (qTokens.size() >= 3 && cTokens.size() >= 3 && !teacherTokenMatches(qTokens.at(2), cTokens.at(2))) {
        return false;
    }
    return true;
}

QString ScheduleManager::calculateCurrentWeekParity() const
{
    QDate today = QDate::currentDate();
    int year = today.year();
    QDate semStart;
    if (today.month() >= 9) {
        semStart = QDate(year, 9, 1);
    } else if (today.month() == 1) {
        semStart = QDate(year - 1, 9, 1);
    } else {
        semStart = QDate(year, 2, 8);
    }
    int dayOfWeek = semStart.dayOfWeek();
    QDate firstMonday = semStart.addDays(-(dayOfWeek - 1));
    int diffDays = firstMonday.daysTo(today);
    int weekNum = (diffDays / 7) + 1;
    bool isOdd = (weekNum % 2 != 0);
    return isOdd ? "не чет" : "чет";
}

QString ScheduleManager::detectFormForGroup(const QString &groupName) const
{
    QString clean = groupName.trimmed();
    if (m_groupToForm.contains(clean) && !m_groupToForm.value(clean).isEmpty()) {
        return m_groupToForm.value(clean);
    }

    QString upper = clean.toUpper();
    if (upper.startsWith("ОЗ-") || upper.startsWith("О3-") ||
        upper.startsWith("OЗ-") || upper.startsWith("O3-")) {
        return "очно-заочная";
    }
    if (upper.startsWith("З-") || upper.startsWith("3-")) {
        return "заочная";
    }
    return "очная";
}

QString ScheduleManager::defaultAcademicPeriod()
{
    QDate today = QDate::currentDate();
    int curYear = (today.month() >= 8) ? today.year() : today.year() - 1;
    int nextYear = curYear + 1;
    int sem = (today.month() >= 8 || today.month() == 1) ? 1 : 2;
    return QString("%1-%2_%3_1").arg(curYear).arg(nextYear).arg(sem);
}

bool ScheduleManager::isSessionMode() const
{
    return m_period.trimmed().endsWith(QStringLiteral("_2"));
}

bool ScheduleManager::isTeacherSessionMode() const
{
    const QString per = m_teacherPeriod.isEmpty() ? m_period : m_teacherPeriod;
    return per.trimmed().endsWith(QStringLiteral("_2"));
}

bool ScheduleManager::parseDayDate(const QString &dayText, QDate *outDate)
{
    if (!outDate) {
        return false;
    }
    static const QRegularExpression dateRe(
        QStringLiteral("\\b(\\d{1,2})\\.(\\d{1,2})\\.(\\d{2,4})\\b"));
    const QRegularExpressionMatch m = dateRe.match(dayText.trimmed());
    if (!m.hasMatch()) {
        return false;
    }
    const int dd = m.captured(1).toInt();
    const int mm = m.captured(2).toInt();
    int yyyy = m.captured(3).toInt();
    if (m.captured(3).size() == 2) {
        yyyy += 2000;
    }
    const QDate d(yyyy, mm, dd);
    if (!d.isValid()) {
        return false;
    }
    *outDate = d;
    return true;
}

ScheduleManager::ScheduleManager(QObject *parent)
    : QObject(parent)
    , m_group("")
    , m_period(defaultAcademicPeriod())
    , m_weekParity(calculateCurrentWeekParity())
    , m_language("ru")
    , m_isRefreshing(false)
    , m_isSilentRefresh(false)
    , m_isLoadingMeta(false)
    , m_hasMetaError(false)
    , m_statusMessage("")
    , m_consoleOutput("")
    , m_customIconPath("")
    , m_customIconUrl("")
    , m_teacherWeekParity(calculateCurrentWeekParity())
    , m_currentReply(nullptr)
    , m_metaReply(nullptr)
{
    m_savedUiScalePercent = m_uiScalePercent =
        qBound(25, QSettings().value(QStringLiteral("ui/scalePercent"), 100).toInt(), 250);

    m_previewTimer = new QTimer(this);
    m_previewTimer->setInterval(1000);
    connect(m_previewTimer, &QTimer::timeout, this, [this]() {
        if (m_previewSecondsLeft > 1) {
            --m_previewSecondsLeft;
            emit previewSecondsLeftChanged();
        } else {
            revertUiScale();
        }
    });

    m_netManager = new QNetworkAccessManager(this);
    findBaseDirectory();
    checkCustomIcon();
    loadCachedMeta();
    loadCachedTeachers();
    loadCachedUsefulLinks();
    loadTeachersInfoJson();
    loadInfo();
    if (!m_group.isEmpty()) addCustomGroup(m_group);
    loadScheduleFromFile(true);

    if (!m_group.isEmpty() && !m_period.isEmpty()) {
        QTimer::singleShot(500, this, [this]() {
            refreshSchedule(true);
        });
    }
}

ScheduleManager::~ScheduleManager()
{
    if (m_currentReply) {
        QNetworkReply *reply = m_currentReply;
        m_currentReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    if (m_metaReply) {
        QNetworkReply *reply = m_metaReply;
        m_metaReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    if (m_usefulLinksReply) {
        QNetworkReply *reply = m_usefulLinksReply;
        m_usefulLinksReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    if (m_teachersReply) {
        QNetworkReply *reply = m_teachersReply;
        m_teachersReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    if (m_teacherScheduleReply) {
        QNetworkReply *reply = m_teacherScheduleReply;
        m_teacherScheduleReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    if (m_remoteNoticeReply) {
        QNetworkReply *reply = m_remoteNoticeReply;
        m_remoteNoticeReply = nullptr;
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
    }
    abortGroupReplies();
}

void ScheduleManager::abortGroupReplies()
{
    const QList<QNetworkReply*> replies = m_groupReplies;
    m_groupReplies.clear();
    for (QNetworkReply *reply : replies) {
        if (reply) {
            reply->disconnect(this);
            reply->abort();
            reply->deleteLater();
        }
    }
}

void ScheduleManager::findBaseDirectory()
{
#if defined(Q_OS_ANDROID)
    m_baseDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(m_baseDir);
#else
    const QStringList candidateDirs = {
        QCoreApplication::applicationDirPath(),
        QDir::currentPath(),
        QDir(QCoreApplication::applicationDirPath()).filePath(".."),
        QDir(QCoreApplication::applicationDirPath()).filePath("../.."),
#ifdef PROJECT_SOURCE_DIR
        QString(PROJECT_SOURCE_DIR)
#endif
    };

    for (const QString &dirPath : candidateDirs) {
        if (dirPath.isEmpty()) continue;
        QDir dir(dirPath);
        if (dir.exists("icons") || dir.exists("Schedule.txt")) {
            m_baseDir = dir.canonicalPath();
            return;
        }
    }
    m_baseDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(m_baseDir);
#endif
}

void ScheduleManager::checkCustomIcon()
{
    QString iconsDirPath = QDir(m_baseDir).filePath("icons");
    QDir iconsDir(iconsDirPath);
    if (!iconsDir.exists()) {
        iconsDir.mkpath(".");
    }

    static const QStringList preferredNames = {
        QStringLiteral("icon.svg"),
        QStringLiteral("icon.png"),
        QStringLiteral("app.svg"),
        QStringLiteral("app.png")
    };

    QString foundPath;
    for (const QString &name : preferredNames) {
        if (iconsDir.exists(name)) {
            foundPath = iconsDir.absoluteFilePath(name);
            break;
        }
    }
    if (foundPath.isEmpty()) {
        const QFileInfoList files = iconsDir.entryInfoList(
            {QStringLiteral("*.svg"), QStringLiteral("*.png")}, QDir::Files, QDir::Name);
        if (!files.isEmpty()) {
            foundPath = files.first().absoluteFilePath();
        }
    }

    if (!foundPath.isEmpty()) {
        m_customIconPath = foundPath;
        m_customIconUrl = QUrl::fromLocalFile(m_customIconPath).toString();
        QGuiApplication::setWindowIcon(QIcon(m_customIconPath));
    } else {
        m_customIconPath.clear();
        m_customIconUrl.clear();
    }
    emit customIconUrlChanged();
}

void ScheduleManager::loadCachedMeta()
{
    m_periodOptions.clear();
    QString periodsPath = QDir(m_baseDir).filePath("periods.txt");
    QFile pFile(periodsPath);
    if (pFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&pFile);
        while (!in.atEnd()) {
            QString line = in.readLine().trimmed();
            if (line.isEmpty()) continue;
            QStringList parts = line.split('|');
            PeriodOption opt;
            opt.value = parts[0].trimmed();
            opt.label = (parts.size() > 1 && !parts[1].trimmed().isEmpty()) ? parts[1].trimmed() : opt.value;
            if (!opt.value.isEmpty()) {
                m_periodOptions.append(opt);
            }
        }
        pFile.close();
    }

    if (m_periodOptions.isEmpty()) {
        QDate today = QDate::currentDate();
        int curYear = (today.month() >= 8) ? today.year() : today.year() - 1;
        for (int y = curYear; y >= curYear - 3; --y) {
            int nextY = y + 1;
            QString yStr = QString("%1-%2").arg(y).arg(nextY);
            m_periodOptions.append({QString("%1_2_2").arg(yStr), QString("%1: 2 семестр - сессия").arg(yStr)});
            m_periodOptions.append({QString("%1_2_1").arg(yStr), QString("%1: 2 семестр").arg(yStr)});
            m_periodOptions.append({QString("%1_1_2").arg(yStr), QString("%1: 1 семестр - сессия").arg(yStr)});
            m_periodOptions.append({QString("%1_1_1").arg(yStr), QString("%1: 1 семестр").arg(yStr)});
        }
    }
    rebuildPeriodsVariantList();

    m_availableGroups.clear();
    m_groupToForm.clear();
    QString groupsPath = QDir(m_baseDir).filePath("groups.txt");
    QFile gFile(groupsPath);
    if (gFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&gFile);
        while (!in.atEnd()) {
            QString line = in.readLine().trimmed();
            if (line.isEmpty()) continue;
            QStringList parts = line.split('|');
            QString g = parts[0].trimmed();
            QString form = (parts.size() > 1) ? parts[1].trimmed() : "";
            if (!g.isEmpty()) {
                if (!m_availableGroups.contains(g)) {
                    m_availableGroups.append(g);
                }
                if (!form.isEmpty()) {
                    m_groupToForm[g] = form;
                }
            }
        }
        gFile.close();
    }

    loadCustomGroups();
    for (int i = m_customGroups.size() - 1; i >= 0; --i) {
        const QString &cg = m_customGroups[i];
        m_availableGroups.removeAll(cg);
        if (!cg.isEmpty()) {
            m_availableGroups.prepend(cg);
        }
    }
    emit availableGroupsChanged();
}

void ScheduleManager::saveCachedPeriods()
{
    QString periodsPath = QDir(m_baseDir).filePath("periods.txt");
    QFile pFile(periodsPath);
    if (pFile.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&pFile);
        for (const PeriodOption &opt : m_periodOptions) {
            out << opt.value << "|" << opt.label << "\n";
        }
        pFile.close();
    }
}

void ScheduleManager::saveCachedGroups()
{
    QString groupsPath = QDir(m_baseDir).filePath("groups.txt");
    QFile gFile(groupsPath);
    if (gFile.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&gFile);
        for (const QString &g : m_availableGroups) {
            out << g << "|" << detectFormForGroup(g) << "\n";
        }
        gFile.close();
    }
}

void ScheduleManager::loadCustomGroups()
{
    m_customGroups.clear();
    QString path = QDir(m_baseDir).filePath("custom_groups.txt");
    QFile f(path);
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&f);
        while (!in.atEnd()) {
            QString g = in.readLine().trimmed();
            if (!g.isEmpty() && !m_customGroups.contains(g)) {
                m_customGroups.append(g);
            }
        }
        f.close();
    }
    emit customGroupsChanged();
}

void ScheduleManager::saveCustomGroups()
{
    QString path = QDir(m_baseDir).filePath("custom_groups.txt");
    QFile f(path);
    if (f.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&f);
        for (const QString &g : m_customGroups) {
            out << g << "\n";
        }
        f.close();
    }
}

void ScheduleManager::addCustomGroup(const QString &groupName)
{
    QString clean = groupName.trimmed();
    if (clean.isEmpty()) return;

    bool changedCustom = false;
    bool changedAvailable = false;

    if (!m_customGroups.contains(clean)) {
        m_customGroups.prepend(clean);
        changedCustom = true;
    }

    int existingIdx = m_availableGroups.indexOf(clean);
    if (existingIdx == -1) {
        m_availableGroups.prepend(clean);
        changedAvailable = true;
    } else if (existingIdx > 0) {
        m_availableGroups.move(existingIdx, 0);
        changedAvailable = true;
    }

    if (changedCustom) {
        saveCustomGroups();
        emit customGroupsChanged();
    }
    if (changedAvailable) {
        saveCachedGroups();
        emit availableGroupsChanged();
    }
}

void ScheduleManager::deleteGroupCache(const QString &groupName) const
{
    const QString clean = groupName.trimmed();
    if (clean.isEmpty()) return;

    const QString cacheDirPath = QDir(m_baseDir).filePath(QStringLiteral("cache/groups"));
    QDir cacheDir(cacheDirPath);
    if (!cacheDir.exists()) return;

    const QString groupHash = QString::fromLatin1(
        QCryptographicHash::hash(clean.toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);

    const QStringList matches = cacheDir.entryList(
        { QStringLiteral("%1_*.txt").arg(groupHash) }, QDir::Files);
    for (const QString &fileName : matches) {
        cacheDir.remove(fileName);
    }

    // Also remove any legacy single-hash cache files for known periods
    QStringList periodsToCheck;
    if (!m_period.trimmed().isEmpty()) periodsToCheck.append(m_period.trimmed());
    for (const PeriodOption &opt : m_periodOptions) {
        const QString v = opt.value.trimmed();
        if (!v.isEmpty() && !periodsToCheck.contains(v)) {
            periodsToCheck.append(v);
        }
    }
    for (const QString &per : periodsToCheck) {
        const QString legacyKey = clean + QStringLiteral("|") + per;
        const QString legacyHash = QString::fromLatin1(
            QCryptographicHash::hash(legacyKey.toUtf8(), QCryptographicHash::Sha256).toHex());
        cacheDir.remove(QStringLiteral("%1.txt").arg(legacyHash));
    }
}

void ScheduleManager::removeCustomGroup(const QString &groupName)
{
    QString clean = groupName.trimmed();
    if (clean.isEmpty()) return;

    bool changedCustom = m_customGroups.removeAll(clean) > 0;
    deleteGroupCache(clean);

    const bool removeFromList = !m_serverGroups.isEmpty() && !m_serverGroups.contains(clean);
    QStringList rest;
    for (const QString &g : m_availableGroups) {
        if (m_customGroups.contains(g)) continue;
        if (removeFromList && g == clean) continue;
        if (!rest.contains(g)) rest.append(g);
    }
    std::sort(rest.begin(), rest.end(), [](const QString &a, const QString &b) {
        return QString::localeAwareCompare(a, b) < 0;
    });
    QStringList rebuilt = m_customGroups;
    for (const QString &g : rest) {
        if (!rebuilt.contains(g)) rebuilt.append(g);
    }
    const bool changedAvailable = (rebuilt != m_availableGroups);
    m_availableGroups = rebuilt;

    if (m_group == clean) {
        m_allLessons.clear();
        m_statusMessage = "Не обновлялось";
        emit statusMessageChanged();
        filterLessons();
    }

    if (changedCustom) {
        saveCustomGroups();
        emit customGroupsChanged();
    }
    if (changedAvailable) {
        saveCachedGroups();
        emit availableGroupsChanged();
    }
}

void ScheduleManager::loadCustomTeachers()
{
    m_customTeachers.clear();
    QString customPath = QDir(m_baseDir).filePath("custom_teachers.txt");
    QFile cFile(customPath);
    if (cFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&cFile);
        while (!in.atEnd()) {
            QString line = normalizeTeacherDisplayName(in.readLine());
            if (!line.isEmpty() && !m_customTeachers.contains(line)) {
                m_customTeachers.append(line);
            }
        }
        cFile.close();
    }
    emit customTeachersChanged();
}

void ScheduleManager::saveCustomTeachers()
{
    QString customPath = QDir(m_baseDir).filePath("custom_teachers.txt");
    QFile cFile(customPath);
    if (cFile.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&cFile);
        for (const QString &t : m_customTeachers) {
            out << t << "\n";
        }
        cFile.close();
    }
}

void ScheduleManager::loadCachedTeachers()
{
    loadCustomTeachers();
    m_availableTeachers.clear();
    for (const QString &ct : m_customTeachers) {
        if (!ct.isEmpty() && !m_availableTeachers.contains(ct)) {
            m_availableTeachers.append(ct);
        }
    }
    QString teachersPath = QDir(m_baseDir).filePath("teachers.txt");
    QFile tFile(teachersPath);
    if (tFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&tFile);
        while (!in.atEnd()) {
            QString line = normalizeTeacherDisplayName(in.readLine());
            if (!line.isEmpty() && !m_availableTeachers.contains(line)) {
                m_availableTeachers.append(line);
            }
        }
        tFile.close();
    }
    emit availableTeachersChanged();
}

void ScheduleManager::saveCachedTeachers()
{
    QString teachersPath = QDir(m_baseDir).filePath("teachers.txt");
    QFile tFile(teachersPath);
    if (tFile.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&tFile);
        for (const QString &t : m_availableTeachers) {
            out << t << "\n";
        }
        tFile.close();
    }
}

void ScheduleManager::addCustomTeacher(const QString &teacherName)
{
    QString clean = normalizeTeacherDisplayName(teacherName);
    if (clean.isEmpty()) return;

    bool changedCustom = false;
    bool changedAvailable = false;

    if (!m_customTeachers.contains(clean)) {
        m_customTeachers.prepend(clean);
        changedCustom = true;
    }

    int existingIdx = m_availableTeachers.indexOf(clean);
    if (existingIdx == -1) {
        m_availableTeachers.prepend(clean);
        changedAvailable = true;
    } else if (existingIdx > 0) {
        m_availableTeachers.move(existingIdx, 0);
        changedAvailable = true;
    }

    if (changedCustom) {
        saveCustomTeachers();
        emit customTeachersChanged();
    }
    if (changedAvailable) {
        saveCachedTeachers();
        emit availableTeachersChanged();
    }
}

void ScheduleManager::deleteTeacherCache(const QString &teacherName) const
{
    const QString clean = teacherName.trimmed();
    if (clean.isEmpty()) return;

    const QString cacheDirPath = QDir(m_baseDir).filePath(QStringLiteral("cache/teachers"));
    QDir cacheDir(cacheDirPath);
    if (!cacheDir.exists()) return;

    const QString teacherHash = QString::fromLatin1(
        QCryptographicHash::hash(clean.toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);

    const QStringList matches = cacheDir.entryList(
        { QStringLiteral("%1_*.json").arg(teacherHash) }, QDir::Files);
    for (const QString &fileName : matches) {
        cacheDir.remove(fileName);
    }

    // Also remove any legacy single-hash cache files for known periods
    QStringList periodsToCheck;
    if (!m_period.trimmed().isEmpty()) periodsToCheck.append(m_period.trimmed());
    if (!m_teacherPeriod.trimmed().isEmpty() && !periodsToCheck.contains(m_teacherPeriod.trimmed())) {
        periodsToCheck.append(m_teacherPeriod.trimmed());
    }
    for (const PeriodOption &opt : m_periodOptions) {
        const QString v = opt.value.trimmed();
        if (!v.isEmpty() && !periodsToCheck.contains(v)) {
            periodsToCheck.append(v);
        }
    }
    for (const QString &per : periodsToCheck) {
        const QString legacyKey = clean + QStringLiteral("|") + per;
        const QString legacyHash = QString::fromLatin1(
            QCryptographicHash::hash(legacyKey.toUtf8(), QCryptographicHash::Sha256).toHex());
        cacheDir.remove(QStringLiteral("%1.json").arg(legacyHash));
    }
}

void ScheduleManager::removeCustomTeacher(const QString &teacherName)
{
    QString clean = normalizeTeacherDisplayName(teacherName);
    if (clean.isEmpty()) return;

    bool changedCustom = m_customTeachers.removeAll(clean) > 0;
    deleteTeacherCache(clean);

    const bool removeFromList = !m_serverTeachers.isEmpty() && !m_serverTeachers.contains(clean);
    QStringList rest;
    for (const QString &t : m_availableTeachers) {
        if (m_customTeachers.contains(t)) continue;
        if (removeFromList && t == clean) continue;
        if (!rest.contains(t)) rest.append(t);
    }
    std::sort(rest.begin(), rest.end(), [](const QString &a, const QString &b) {
        return QString::localeAwareCompare(a, b) < 0;
    });
    QStringList rebuilt = m_customTeachers;
    for (const QString &t : rest) {
        if (!rebuilt.contains(t)) rebuilt.append(t);
    }
    const bool changedAvailable = (rebuilt != m_availableTeachers);
    m_availableTeachers = rebuilt;

    if (m_selectedTeacher == clean) {
        clearTeacherSchedule();
    }

    if (changedCustom) {
        saveCustomTeachers();
        emit customTeachersChanged();
    }
    if (changedAvailable) {
        saveCachedTeachers();
        emit availableTeachersChanged();
    }
}

void ScheduleManager::rebuildPeriodsVariantList()
{
    m_availablePeriods.clear();
    for (const PeriodOption &opt : m_periodOptions) {
        QVariantMap map;
        map["value"] = opt.value;
        map["label"] = opt.label;
        m_availablePeriods.append(map);
    }
    emit availablePeriodsChanged();
}

QString ScheduleManager::periodLabel(const QString &periodValue) const
{
    QString clean = periodValue.trimmed();
    for (const PeriodOption &opt : m_periodOptions) {
        if (opt.value == clean) {
            return opt.label;
        }
    }
    return clean;
}

void ScheduleManager::loadInfo()
{
    m_weekParity = calculateCurrentWeekParity();

    QString infoPath = QDir(m_baseDir).filePath("myInfo.txt");
    QFile file(infoPath);
    if (!file.exists() || !file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        emit periodChanged();
        emit weekParityChanged();
        emit languageChanged();
        return;
    }

    QTextStream in(&file);
    if (!in.atEnd()) m_group = in.readLine().trimmed();
    if (!in.atEnd()) {
        QString per = in.readLine().trimmed();
        if (!per.isEmpty()) m_period = per;
    }
    if (!in.atEnd()) {
        (void)in.readLine();
    }
    if (!in.atEnd()) {
        QString lang = in.readLine().trimmed().toLower();
        if (!lang.isEmpty()) m_language = lang;
    }
    if (m_language.isEmpty()) {
        m_language = "ru";
    }
    file.close();

    if (!m_group.isEmpty() && !m_availableGroups.contains(m_group)) {
        addCustomGroup(m_group);
    }

    emit groupChanged();
    emit periodChanged();
    emit weekParityChanged();
    emit languageChanged();
    m_lastSessionMode = isSessionMode();
    emit isSessionModeChanged();
}

void ScheduleManager::saveInfo()
{
    QString infoPath = QDir(m_baseDir).filePath("myInfo.txt");
    QFile file(infoPath);
    if (file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&file);
        out << m_group << "\n";
        out << m_period << "\n";
        out << calculateCurrentWeekParity() << "\n";
        out << m_language << "\n";
        file.close();
    }
}

void ScheduleManager::setLanguage(const QString &lang)
{
    QString clean = lang.trimmed().toLower();
    if (m_language != clean && !clean.isEmpty()) {
        m_language = clean;
        emit languageChanged();
        saveInfo();
    }
}

void ScheduleManager::setGroup(const QString &group)
{
    QString clean = group.trimmed();
    if (!clean.isEmpty()) {
        addCustomGroup(clean);
    }
    if (m_group != clean) {
        m_group = clean;
        emit groupChanged();
        saveInfo();
        loadScheduleFromFile(false);
    }
}

void ScheduleManager::setPeriod(const QString &period)
{
    QString clean = period.trimmed();
    if (m_period != clean && !clean.isEmpty()) {
        m_period = clean;
        emit periodChanged();
        if (isSessionMode() != m_lastSessionMode) {
            m_lastSessionMode = isSessionMode();
            emit isSessionModeChanged();
        }
        saveInfo();
        loadScheduleFromFile(false);
    }
}

void ScheduleManager::setWeekParity(const QString &parity)
{
    QString clean = parity.trimmed().toLower();
    if (clean.contains("нечет") || clean.contains("нечёт") || clean == "не чет") {
        clean = "не чет";
    } else {
        clean = "чет";
    }

    if (m_weekParity != clean) {
        m_weekParity = clean;
        emit weekParityChanged();
        filterLessons();
    }
}

void ScheduleManager::setTeacherWeekParity(const QString &parity)
{
    QString clean = parity.trimmed().toLower();
    if (clean.contains("нечет") || clean.contains("нечёт") || clean == "не чет") {
        clean = "не чет";
    } else {
        clean = "чет";
    }

    if (m_teacherWeekParity != clean) {
        m_teacherWeekParity = clean;
        emit teacherWeekParityChanged();
        filterTeacherLessons();
    }
}

void ScheduleManager::clearTeacherSchedule()
{
    ++m_teacherScheduleRequestId;
    m_pendingTeacherLookup.clear();
    m_pendingTeacherPeriod.clear();
    if (m_isLoadingTeacherSchedule) {
        m_isLoadingTeacherSchedule = false;
        emit isLoadingTeacherScheduleChanged();
    }
    m_selectedTeacher.clear();
    m_teacherLessons.clear();
    m_teacherScheduleDays.clear();
    m_teacherStatusMessage.clear();
    emit selectedTeacherChanged();
    emit teacherStatusMessageChanged();
    emit teacherScheduleChanged();
}

bool ScheduleManager::matchesParity(const QString &lessonWeekType, const QString &currentParity) const
{
    QString lwt = lessonWeekType.trimmed().toLower();
    QString cur = currentParity.trimmed().toLower();

    if (lwt == "all" || lwt.isEmpty()) {
        return true;
    }

    bool isCurrentOdd = (cur.contains("нечет") || cur.contains("нечёт") || cur == "не чет");
    bool isLessonOdd = (lwt.contains("нечет") || lwt.contains("нечёт"));
    bool isLessonEven = ((lwt.contains("чет") || lwt.contains("чёт")) && !isLessonOdd);

    if (isCurrentOdd) {
        return isLessonOdd;
    } else {
        return isLessonEven;
    }
}

void ScheduleManager::onSettingsOpened()
{
    m_hasMetaError = false;
    emit hasMetaErrorChanged();

    if (!m_metaReply) {
        m_isLoadingMeta = true;
        emit isLoadingMetaChanged();

        QUrl pageUrl("https://www.tu-bryansk.ru/education/schedule/");
        QNetworkRequest req(pageUrl);
        req.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum Android)");
        m_metaReply = m_netManager->get(req);
        connect(m_metaReply, &QNetworkReply::finished, this, &ScheduleManager::onMetaPageFinished);
    }

    fetchGroupsForPeriod(m_period.isEmpty() ? defaultAcademicPeriod() : m_period);
}

void ScheduleManager::onMetaPageFinished()
{
    if (!m_metaReply) return;

    if (m_metaReply->error() != QNetworkReply::NoError) {
        m_metaReply->deleteLater();
        m_metaReply = nullptr;
        if (m_groupReplies.isEmpty()) {
            m_isLoadingMeta = false;
            emit isLoadingMetaChanged();
            if (m_availableGroups.isEmpty()) {
                m_hasMetaError = true;
                emit hasMetaErrorChanged();
            }
        }
        return;
    }

    QString html = QString::fromUtf8(m_metaReply->readAll());
    m_metaReply->deleteLater();
    m_metaReply = nullptr;

    if (!html.isEmpty()) {
        static QRegularExpression periodSelectRegex(
            "<select[^>]*\\bid=[\"']period[\"'][^>]*>(.*?)</select>",
            QRegularExpression::DotMatchesEverythingOption | QRegularExpression::CaseInsensitiveOption);
        static QRegularExpression optionRegex(
            "<option[^>]*\\bvalue=[\"']([^\"']*)[\"'][^>]*>(.*?)</option>",
            QRegularExpression::DotMatchesEverythingOption | QRegularExpression::CaseInsensitiveOption);

        auto selMatch = periodSelectRegex.match(html);
        if (selMatch.hasMatch()) {
            QString optionsHtml = selMatch.captured(1);
            QList<PeriodOption> parsedPeriods;
            auto optIt = optionRegex.globalMatch(optionsHtml);

            QDate today = QDate::currentDate();
            int curYear = (today.month() >= 8) ? today.year() : today.year() - 1;
            int minAllowedYear = curYear - 3;
            static QRegularExpression pYearRegex("^(\\d{4})-");

            while (optIt.hasNext()) {
                auto om = optIt.next();
                QString val = om.captured(1).trimmed();
                QString lbl = stripHtml(om.captured(2));
                if (!val.isEmpty()) {
                    auto ym = pYearRegex.match(val);
                    if (ym.hasMatch()) {
                        int py = ym.captured(1).toInt();
                        if (py < minAllowedYear) {
                            continue; // древние архивные периоды (2016-2022)
                        }
                    }
                    parsedPeriods.append({val, lbl.isEmpty() ? val : lbl});
                }
            }
            if (!parsedPeriods.isEmpty()) {
                m_periodOptions = parsedPeriods;
                saveCachedPeriods();
                rebuildPeriodsVariantList();
            }
        }

        static QRegularExpression groupSelectRegex(
            "<select[^>]*\\bid=[\"']group[\"'][^>]*>(.*?)</select>",
            QRegularExpression::DotMatchesEverythingOption | QRegularExpression::CaseInsensitiveOption);
        static QRegularExpression modernGroupRegex("^[ОOЗ3]{1,2}[-–](\\d{2})[-–]");

        auto grpSelMatch = groupSelectRegex.match(html);
        if (grpSelMatch.hasMatch()) {
            QString grpOptionsHtml = grpSelMatch.captured(1);
            bool addedAny = false;
            auto optIt = optionRegex.globalMatch(grpOptionsHtml);
            while (optIt.hasNext()) {
                auto om = optIt.next();
                QString val = om.captured(1).trimmed();
                if (!val.isEmpty() && modernGroupRegex.match(val).hasMatch() && !m_availableGroups.contains(val)) {
                    m_availableGroups.append(val);
                    m_groupToForm[val] = detectFormForGroup(val);
                    addedAny = true;
                }
            }
            if (addedAny) {
                saveCachedGroups();
                emit availableGroupsChanged();
            }
        }
    }

    if (m_groupReplies.isEmpty()) {
        m_isLoadingMeta = false;
        emit isLoadingMetaChanged();
    }
}

void ScheduleManager::fetchGroupsForPeriod(const QString &periodCode)
{
    QString per = periodCode.trimmed();
    if (per.isEmpty()) per = m_period;
    if (per.isEmpty()) per = defaultAcademicPeriod();

    abortGroupReplies();
    m_pendingFetchedGroups.clear();

    m_isLoadingMeta = true;
    emit isLoadingMetaChanged();

    const QStringList studyForms = {"очная", "очно-заочная", "заочная"};

    for (const QString &formStr : studyForms) {
        QUrl url("https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php");
        QNetworkRequest request(url);
        request.setHeader(QNetworkRequest::ContentTypeHeader, "application/x-www-form-urlencoded; charset=UTF-8");
        request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum Android)");

        QByteArray postData;
        postData.append("namedata=group");
        postData.append("&period=");
        postData.append(per.toUtf8());
        postData.append("&form=");
        postData.append(QUrl::toPercentEncoding(formStr));

        QNetworkReply *reply = m_netManager->post(request, postData);
        reply->setProperty("studyForm", formStr);
        m_groupReplies.append(reply);

        connect(reply, &QNetworkReply::finished, this, [this, reply]() {
            m_groupReplies.removeAll(reply);

            if (reply->error() == QNetworkReply::NoError) {
                QString formName = reply->property("studyForm").toString();
                QString html = QString::fromUtf8(reply->readAll());

                static QRegularExpression optionRegex(
                    "<option[^>]*\\bvalue=[\"']([^\"']*)[\"'][^>]*>(.*?)</option>",
                    QRegularExpression::DotMatchesEverythingOption | QRegularExpression::CaseInsensitiveOption);
                static QRegularExpression modernGroupRegex("^[ОOЗ3]{1,2}[-–](\\d{2})[-–]");

                QDate today = QDate::currentDate();
                int curYear = (today.month() >= 8) ? today.year() : today.year() - 1;
                int curYy = curYear % 100;
                int minYy = (curYear - 5) % 100;

                auto optIt = optionRegex.globalMatch(html);
                while (optIt.hasNext()) {
                    auto om = optIt.next();
                    QString val = om.captured(1).trimmed();
                    if (val.isEmpty()) {
                        val = stripHtml(om.captured(2));
                    }
                    if (!val.isEmpty() && !val.contains("Выберите", Qt::CaseInsensitive)) {
                        auto gm = modernGroupRegex.match(val);
                        if (!gm.hasMatch()) {
                            continue;
                        }
                        int yy = gm.captured(1).toInt();
                        if (yy < minYy && yy > curYy + 1) {
                            continue;
                        }

                        if (!m_pendingFetchedGroups.contains(val)) {
                            m_pendingFetchedGroups.append(val);
                        }
                        m_groupToForm[val] = formName;
                    }
                }
            }

            reply->deleteLater();

            if (m_groupReplies.isEmpty()) {
                if (!m_pendingFetchedGroups.isEmpty()) {
                    if (!m_group.isEmpty() && !m_customGroups.contains(m_group)) {
                        m_customGroups.prepend(m_group);
                        saveCustomGroups();
                        emit customGroupsChanged();
                    }
                    QStringList merged;
                    for (const QString &cg : m_customGroups) {
                        if (!cg.isEmpty() && !merged.contains(cg)) {
                            merged.append(cg);
                        }
                    }
                    for (const QString &g : m_pendingFetchedGroups) {
                        if (!merged.contains(g)) {
                            merged.append(g);
                        }
                    }
                    m_serverGroups = QSet<QString>(m_pendingFetchedGroups.begin(), m_pendingFetchedGroups.end());
                m_availableGroups = merged;
                    m_hasMetaError = false;
                    emit hasMetaErrorChanged();
                    saveCachedGroups();
                    emit availableGroupsChanged();
                } else if (m_availableGroups.isEmpty()) {
                    m_hasMetaError = true;
                    emit hasMetaErrorChanged();
                }
                if (!m_metaReply) {
                    m_isLoadingMeta = false;
                    emit isLoadingMetaChanged();
                }
            }
        });
    }
}

void ScheduleManager::fetchTeachersForPeriod(const QString &periodCode, bool force)
{
    QString per = periodCode.trimmed();
    if (per.isEmpty()) {
        per = m_period.trimmed();
    }
    if (per.isEmpty()) {
        per = defaultAcademicPeriod();
    }

    if (!force && m_teachersLoadedPeriod == per && !m_availableTeachers.isEmpty() && !m_isLoadingTeachers) {
        return;
    }

    if (m_teachersReply) {
        QNetworkReply *old = m_teachersReply;
        m_teachersReply = nullptr;
        old->disconnect(this);
        old->abort();
        old->deleteLater();
    }

    const quint64 reqId = ++m_teachersRequestId;
    m_hasTeachersError = false;
    emit hasTeachersErrorChanged();

    m_isLoadingTeachers = true;
    emit isLoadingTeachersChanged();

    QPointer<ScheduleManager> self(this);
    auto applyTeachersJson = [self, reqId, per](const QByteArray &jsonBytes) {
        if (!self || reqId != self->m_teachersRequestId) {
            return;
        }

        QStringList parsedTeachers;
        const QJsonDocument doc = QJsonDocument::fromJson(jsonBytes);
        if (doc.isArray()) {
            const QJsonArray arr = doc.array();
            parsedTeachers.reserve(arr.size());
            for (const QJsonValue &v : arr) {
                const QString name = normalizeTeacherDisplayName(v.toString());
                if (!name.isEmpty() && !parsedTeachers.contains(name)) {
                    parsedTeachers.append(name);
                }
            }
        }

        if (!parsedTeachers.isEmpty()) {
            std::sort(parsedTeachers.begin(), parsedTeachers.end(),
                      [](const QString &a, const QString &b) {
                          return QString::localeAwareCompare(a, b) < 0;
                      });
            QStringList merged;
            for (const QString &ct : self->m_customTeachers) {
                if (!ct.isEmpty() && !merged.contains(ct)) {
                    merged.append(ct);
                }
            }
            for (const QString &t : parsedTeachers) {
                if (!merged.contains(t)) {
                    merged.append(t);
                }
            }
            self->m_serverTeachers = QSet<QString>(parsedTeachers.begin(), parsedTeachers.end());
            self->m_availableTeachers = merged;
            self->m_teachersLoadedPeriod = per;
            self->m_hasTeachersError = false;
            self->saveCachedTeachers();
            emit self->availableTeachersChanged();
            emit self->hasTeachersErrorChanged();
        } else if (self->m_availableTeachers.isEmpty()) {
            self->m_hasTeachersError = true;
            emit self->hasTeachersErrorChanged();
        }

        self->m_isLoadingTeachers = false;
        emit self->isLoadingTeachersChanged();

        if (!self->m_pendingTeacherLookup.isEmpty()) {
            const QString pendingName = self->m_pendingTeacherLookup;
            const QString pendingPer = self->m_pendingTeacherPeriod;
            self->m_pendingTeacherLookup.clear();
            self->m_pendingTeacherPeriod.clear();
            const QString resolved = self->resolveTeacherName(pendingName);
            self->fetchTeacherScheduleInternal(!resolved.isEmpty() ? resolved : pendingName, pendingPer, false);
        }
    };

    const QUrl url(QStringLiteral("https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php"));
    QNetworkRequest request(url);
    request.setTransferTimeout(8000);
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/x-www-form-urlencoded; charset=UTF-8"));
    request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum)");

    QByteArray postData;
    postData.append("namedata=group&faculty=&period=");
    postData.append(QUrl::toPercentEncoding(per));
    postData.append("&form=teacher");

    QNetworkReply *reply = m_netManager->post(request, postData);
    m_teachersReply = reply;
    connect(reply, &QNetworkReply::finished, this, [self, reqId, reply, applyTeachersJson]() {
        const bool ok = (reply->error() == QNetworkReply::NoError);
        const QByteArray htmlBytes = ok ? reply->readAll() : QByteArray();
        if (self && self->m_teachersReply == reply) {
            self->m_teachersReply = nullptr;
        }
        reply->deleteLater();
        if (!self || reqId != self->m_teachersRequestId) {
            return;
        }
        QByteArray jsonBytes;
        if (!htmlBytes.isEmpty()) {
            char *rawJson = teacher_api_parse_teachers_json(htmlBytes.constData());
            if (rawJson) {
                jsonBytes = QByteArray(rawJson);
                teacher_api_free_string(rawJson);
            }
        }
        applyTeachersJson(jsonBytes);
    });
}

QString ScheduleManager::groupScheduleCachePath(const QString &group, const QString &period) const
{
    const QString groupHash = QString::fromLatin1(
        QCryptographicHash::hash(group.trimmed().toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);
    const QString periodHash = QString::fromLatin1(
        QCryptographicHash::hash(period.trimmed().toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);
    return QDir(m_baseDir).filePath(QStringLiteral("cache/groups/%1_%2.txt").arg(groupHash, periodHash));
}

QString ScheduleManager::teacherScheduleCachePath(const QString &teacherName, const QString &period) const
{
    const QString teacherHash = QString::fromLatin1(
        QCryptographicHash::hash(teacherName.trimmed().toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);
    const QString periodHash = QString::fromLatin1(
        QCryptographicHash::hash(period.trimmed().toUtf8(), QCryptographicHash::Sha256).toHex()).left(16);
    return QDir(m_baseDir).filePath(QStringLiteral("cache/teachers/%1_%2.json").arg(teacherHash, periodHash));
}

QList<LessonInfo> ScheduleManager::parseTeacherScheduleJson(const QByteArray &jsonBytes, bool sessionMode) const
{
    QList<LessonInfo> parsed;
    const QJsonDocument doc = QJsonDocument::fromJson(jsonBytes);
    if (!doc.isArray()) {
        return parsed;
    }

    const QJsonArray arr = doc.array();
    parsed.reserve(arr.size());
    for (const QJsonValue &v : arr) {
        if (!v.isObject()) continue;
        const QJsonObject obj = v.toObject();
        LessonInfo info;
        info.time = obj.value(QStringLiteral("time")).toString().trimmed();
        info.name = obj.value(QStringLiteral("nameOfLesson")).toString().trimmed();
        info.type = obj.value(QStringLiteral("typeOfLesson")).toString().trimmed();
        info.day = obj.value(QStringLiteral("dayOfLesson")).toString().trimmed();
        info.teacher = obj.value(QStringLiteral("nameTeacher")).toString().trimmed();
        info.weekType = obj.value(QStringLiteral("typeOfWeek")).toString().trimmed();
        info.classRoom = obj.value(QStringLiteral("classRoom")).toString().trimmed();
        if (sessionMode) {
            parseDayDate(info.day, &info.date);
        }
        if (!info.name.isEmpty()) {
            parsed.append(info);
        }
    }
    return parsed;
}

bool ScheduleManager::loadTeacherScheduleFromCache(const QString &teacherName, const QString &period, QList<LessonInfo> *outLessons, QDateTime *outModified) const
{
    if (!outLessons || teacherName.trimmed().isEmpty() || period.trimmed().isEmpty()) {
        return false;
    }

    QString path = teacherScheduleCachePath(teacherName, period);
    if (!QFileInfo::exists(path)) {
        const QString legacyKey = teacherName.trimmed() + QStringLiteral("|") + period.trimmed();
        const QString legacyHash = QString::fromLatin1(
            QCryptographicHash::hash(legacyKey.toUtf8(), QCryptographicHash::Sha256).toHex());
        const QString legacyPath = QDir(m_baseDir).filePath(QStringLiteral("cache/teachers/%1.json").arg(legacyHash));
        if (QFileInfo::exists(legacyPath)) {
            path = legacyPath;
        }
    }
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return false;
    }

    const QByteArray jsonBytes = file.readAll();
    file.close();

    const bool sessionMode = period.trimmed().endsWith(QStringLiteral("_2"));
    QList<LessonInfo> parsed = parseTeacherScheduleJson(jsonBytes, sessionMode);
    if (parsed.isEmpty()) {
        return false;
    }

    *outLessons = parsed;
    if (outModified) {
        *outModified = QFileInfo(path).lastModified();
    }
    return true;
}

void ScheduleManager::saveTeacherScheduleToCache(const QString &teacherName, const QString &period, const QByteArray &jsonBytes) const
{
    if (teacherName.trimmed().isEmpty() || period.trimmed().isEmpty() || jsonBytes.isEmpty()) {
        return;
    }

    const QString path = teacherScheduleCachePath(teacherName, period);
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile file(path);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(jsonBytes);
        file.close();
    }
}

QString ScheduleManager::resolveTeacherName(const QString &teacherName) const
{
    const QString clean = normalizeTeacherDisplayName(teacherName);
    if (clean.isEmpty()) {
        return QString();
    }

    const QStringList qTokens = teacherNameTokens(clean);
    if (qTokens.isEmpty()) {
        return QString();
    }

    QString bestCandidate;
    int bestScore = -1;

    auto evaluateCandidate = [&](const QString &cand) {
        if (cand.isEmpty()) return;
        const bool candAbbrev = isAbbreviatedTeacherName(cand);
        const bool fromServer = m_serverTeachers.contains(cand);

        if (cand.compare(clean, Qt::CaseInsensitive) == 0 && (!candAbbrev || fromServer)) {
            int score = 200 + (candAbbrev ? 0 : 100) + (fromServer ? 50 : 0);
            if (score > bestScore) {
                bestScore = score;
                bestCandidate = cand;
            }
            return;
        }

        const QStringList cTokens = teacherNameTokens(cand);
        if (!teacherTokensMatch(qTokens, cTokens)) {
            return;
        }

        int score = 10;
        if (!candAbbrev) score += 100;
        if (fromServer) score += 50;
        if (qTokens.size() >= 3 && cTokens.size() >= 3) score += 20;
        else if (qTokens.size() >= 2 && cTokens.size() >= 2) score += 10;
        if (cand.compare(clean, Qt::CaseInsensitive) == 0) score += 5;

        if (score > bestScore) {
            bestScore = score;
            bestCandidate = cand;
        }
    };

    for (const QString &t : m_availableTeachers) {
        evaluateCandidate(t);
    }
    for (const QString &t : m_serverTeachers) {
        evaluateCandidate(t);
    }

    return bestCandidate;
}

void ScheduleManager::fetchTeacherSchedule(const QString &teacherName, const QString &periodCode)
{
    fetchTeacherScheduleInternal(teacherName, periodCode, true);
}

void ScheduleManager::fetchTeacherScheduleInternal(const QString &teacherName, const QString &periodCode, bool allowDefer)
{
    QString cleanTeacher = normalizeTeacherDisplayName(teacherName);
    if (cleanTeacher.isEmpty()) {
        return;
    }

    QString per = periodCode.trimmed();
    if (per.isEmpty()) per = m_period;
    if (per.isEmpty()) per = defaultAcademicPeriod();

    const QString resolved = resolveTeacherName(cleanTeacher);
    if (!resolved.isEmpty() && (!isAbbreviatedTeacherName(resolved) || m_serverTeachers.contains(resolved))) {
        cleanTeacher = resolved;
        m_pendingTeacherLookup.clear();
        m_pendingTeacherPeriod.clear();
    } else if (allowDefer && isAbbreviatedTeacherName(cleanTeacher) && m_teachersLoadedPeriod != per) {
        m_pendingTeacherLookup = cleanTeacher;
        m_pendingTeacherPeriod = per;
        m_selectedTeacher = cleanTeacher;
        m_teacherPeriod = per;
        m_teacherWeekParity = calculateCurrentWeekParity();
        m_teacherLessons.clear();
        m_teacherScheduleDays.clear();
        m_teacherStatusMessage.clear();
        m_isLoadingTeacherSchedule = true;
        emit selectedTeacherChanged();
        emit teacherWeekParityChanged();
        emit teacherStatusMessageChanged();
        emit isLoadingTeacherScheduleChanged();
        filterTeacherLessons();
        if (!m_isLoadingTeachers) {
            fetchTeachersForPeriod(per, false);
        }
        return;
    } else {
        m_pendingTeacherLookup.clear();
        m_pendingTeacherPeriod.clear();
    }

    if (!isAbbreviatedTeacherName(cleanTeacher) || m_serverTeachers.contains(cleanTeacher)) {
        addCustomTeacher(cleanTeacher);
    }

    const quint64 reqId = ++m_teacherScheduleRequestId;

    m_selectedTeacher = cleanTeacher;
    m_teacherPeriod = per;
    m_teacherWeekParity = calculateCurrentWeekParity();

    QList<LessonInfo> cachedLessons;
    QDateTime cachedModified;
    const bool hasCached = loadTeacherScheduleFromCache(cleanTeacher, per, &cachedLessons, &cachedModified);

    if (hasCached) {
        m_teacherLessons = cachedLessons;
        m_teacherStatusMessage = cachedModified.isValid()
            ? QString("Обновлено: %1").arg(cachedModified.toString("dd.MM.yyyy, HH:mm"))
            : QString();
        m_isLoadingTeacherSchedule = false;
    } else {
        m_teacherLessons.clear();
        m_teacherScheduleDays.clear();
        m_teacherStatusMessage.clear();
        m_isLoadingTeacherSchedule = true;
    }

    emit selectedTeacherChanged();
    emit teacherWeekParityChanged();
    emit teacherStatusMessageChanged();
    emit isLoadingTeacherScheduleChanged();
    filterTeacherLessons();

    QPointer<ScheduleManager> self(this);
    auto applyScheduleJson = [self, reqId, cleanTeacher, per, hasCached](bool networkOk, const QByteArray &jsonBytes) {
        if (!self || reqId != self->m_teacherScheduleRequestId) {
            return;
        }

        const bool session = self->isTeacherSessionMode();
        const QJsonDocument doc = QJsonDocument::fromJson(jsonBytes);
        const bool validArray = networkOk && !jsonBytes.isEmpty() && doc.isArray();
        QList<LessonInfo> parsed = validArray ? self->parseTeacherScheduleJson(jsonBytes, session) : QList<LessonInfo>();

        if (validArray && !parsed.isEmpty()) {
            self->saveTeacherScheduleToCache(cleanTeacher, per, jsonBytes);
            self->m_teacherLessons = parsed;
            self->m_teacherStatusMessage = QString("Обновлено: %1").arg(
                QDateTime::currentDateTime().toString("dd.MM.yyyy, HH:mm"));
        } else if (hasCached) {
            // Keep previously cached schedule visible if offline or empty response
        } else if (!networkOk) {
            self->m_teacherLessons.clear();
            self->m_teacherStatusMessage = "Нет сети (офлайн-режим)";
        } else {
            self->m_teacherLessons.clear();
            self->m_teacherStatusMessage = session
                ? "Расписание сессии пока не опубликовано"
                : "В расписании преподавателя нет пар";
        }

        self->m_isLoadingTeacherSchedule = false;
        emit self->isLoadingTeacherScheduleChanged();
        emit self->teacherStatusMessageChanged();
        self->filterTeacherLessons();
    };

    if (m_teacherScheduleReply) {
        QNetworkReply *old = m_teacherScheduleReply;
        m_teacherScheduleReply = nullptr;
        old->disconnect(this);
        old->abort();
        old->deleteLater();
    }

    auto sendSchedulePost = [self, reqId, per, applyScheduleJson](const QString &teacherParam, const QString &fallbackParam) {
        if (!self || reqId != self->m_teacherScheduleRequestId) {
            return;
        }

        const QUrl url(QStringLiteral("https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php"));
        QNetworkRequest request(url);
        request.setTransferTimeout(8000);
        request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/x-www-form-urlencoded; charset=UTF-8"));
        request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum)");

        QByteArray postData;
        postData.append("namedata=schedule&period=");
        postData.append(QUrl::toPercentEncoding(per));
        postData.append("&teacher=");
        postData.append(QUrl::toPercentEncoding(teacherParam));

        QNetworkReply *reply = self->m_netManager->post(request, postData);
        self->m_teacherScheduleReply = reply;
        connect(reply, &QNetworkReply::finished, self, [self, reqId, reply, per, fallbackParam, applyScheduleJson]() {
            const bool ok = (reply->error() == QNetworkReply::NoError);
            const QByteArray htmlBytes = ok ? reply->readAll() : QByteArray();
            if (self && self->m_teacherScheduleReply == reply) {
                self->m_teacherScheduleReply = nullptr;
            }
            reply->deleteLater();
            if (!self || reqId != self->m_teacherScheduleRequestId) {
                return;
            }

            if (ok && !htmlBytes.contains("schname") && !fallbackParam.isEmpty()) {
                const QUrl fbUrl(QStringLiteral("https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php"));
                QNetworkRequest fbReq(fbUrl);
                fbReq.setTransferTimeout(8000);
                fbReq.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/x-www-form-urlencoded; charset=UTF-8"));
                fbReq.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum)");

                QByteArray fbPost;
                fbPost.append("namedata=schedule&period=");
                fbPost.append(QUrl::toPercentEncoding(per));
                fbPost.append("&teacher=");
                fbPost.append(QUrl::toPercentEncoding(fallbackParam));

                QNetworkReply *fbReply = self->m_netManager->post(fbReq, fbPost);
                self->m_teacherScheduleReply = fbReply;
                connect(fbReply, &QNetworkReply::finished, self, [self, reqId, fbReply, applyScheduleJson]() {
                    const bool fbOk = (fbReply->error() == QNetworkReply::NoError);
                    const QByteArray fbHtml = fbOk ? fbReply->readAll() : QByteArray();
                    if (self && self->m_teacherScheduleReply == fbReply) {
                        self->m_teacherScheduleReply = nullptr;
                    }
                    fbReply->deleteLater();
                    if (!self || reqId != self->m_teacherScheduleRequestId) {
                        return;
                    }
                    QByteArray jsonBytes;
                    if (fbOk && !fbHtml.isEmpty()) {
                        char *rawJson = teacher_api_parse_teacher_schedule_json(fbHtml.constData());
                        if (rawJson) {
                            jsonBytes = QByteArray(rawJson);
                            teacher_api_free_string(rawJson);
                        }
                    }
                    applyScheduleJson(fbOk, jsonBytes);
                });
                return;
            }

            QByteArray jsonBytes;
            if (ok && !htmlBytes.isEmpty()) {
                char *rawJson = teacher_api_parse_teacher_schedule_json(htmlBytes.constData());
                if (rawJson) {
                    jsonBytes = QByteArray(rawJson);
                    teacher_api_free_string(rawJson);
                }
            }
            applyScheduleJson(ok, jsonBytes);
        });
    };

    QString apiTeacher = cleanTeacher;
    apiTeacher.replace(QLatin1Char(' '), QLatin1Char('_'));
    const QString fallbackTeacher = (apiTeacher != cleanTeacher) ? cleanTeacher : QString();
    sendSchedulePost(apiTeacher, fallbackTeacher);
}

void ScheduleManager::loadScheduleFromFile(bool allowLegacyFallback)
{
    QString schedulePath;
    bool migratedFromLegacy = false;
    if (!m_group.isEmpty() && !m_period.isEmpty()) {
        schedulePath = groupScheduleCachePath(m_group, m_period);
        if (!QFileInfo::exists(schedulePath)) {
            const QString legacyKey = m_group.trimmed() + QStringLiteral("|") + m_period.trimmed();
            const QString legacyHash = QString::fromLatin1(
                QCryptographicHash::hash(legacyKey.toUtf8(), QCryptographicHash::Sha256).toHex());
            const QString legacyHashPath = QDir(m_baseDir).filePath(QStringLiteral("cache/groups/%1.txt").arg(legacyHash));
            if (QFileInfo::exists(legacyHashPath)) {
                schedulePath = legacyHashPath;
            }
        }
        if (!QFileInfo::exists(schedulePath) && allowLegacyFallback) {
            const QString legacyPath = QDir(m_baseDir).filePath("Schedule.txt");
            if (QFileInfo::exists(legacyPath)) {
                schedulePath = legacyPath;
                migratedFromLegacy = true;
            }
        }
    } else if (allowLegacyFallback) {
        schedulePath = QDir(m_baseDir).filePath("Schedule.txt");
    }

    QFileInfo fi(schedulePath);
    QFile file(schedulePath);
    if (schedulePath.isEmpty() || !file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        m_allLessons.clear();
        filterLessons();
        m_statusMessage = "Не обновлялось";
        emit statusMessageChanged();
        return;
    }

    QString rawContent;
    m_allLessons.clear();
    QTextStream in(&file);
    while (!in.atEnd()) {
        QString line = in.readLine().trimmed();
        if (line.isEmpty()) continue;
        rawContent += line + QLatin1Char('\n');

        QStringList parts = line.split('|');
        if (parts.size() >= 7) {
            LessonInfo lesson;
            lesson.time = parts[0].trimmed();
            lesson.name = parts[1].trimmed();
            lesson.type = parts[2].trimmed();
            lesson.day = parts[3].trimmed();
            lesson.teacher = parts[4].trimmed();
            lesson.weekType = parts[5].trimmed();
            lesson.classRoom = parts[6].trimmed();
            if (parts.size() >= 8 && !parts[7].trimmed().isEmpty()) {
                lesson.date = QDate::fromString(parts[7].trimmed(), Qt::ISODate);
            }
            m_allLessons.append(lesson);
        }
    }
    file.close();

    if (migratedFromLegacy && !m_allLessons.isEmpty()) {
        saveScheduleToFile(rawContent, m_group, m_period);
    }

    if (m_allLessons.isEmpty()) {
        m_statusMessage = "Не обновлялось";
    } else {
        m_statusMessage = QString("Обновлено: %1").arg(fi.lastModified().toString("dd.MM.yyyy, HH:mm"));
    }
    emit statusMessageChanged();
    filterLessons();
}

void ScheduleManager::saveScheduleToFile(const QString &content, const QString &group, const QString &period)
{
    if (group.trimmed().isEmpty() || period.trimmed().isEmpty()) {
        return;
    }

    const QString schedulePath = groupScheduleCachePath(group, period);
    QDir().mkpath(QFileInfo(schedulePath).absolutePath());
    QFile file(schedulePath);
    if (file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&file);
        out << content;
        file.close();
    }
}

QVariantList ScheduleManager::buildScheduleDays(const QList<LessonInfo> &lessons, const QString &parity, bool sessionMode) const
{
    QVariantList result;

    if (sessionMode) {
        QMap<QDate, QVariantList> grouped;
        for (const LessonInfo &l : lessons) {
            if (!l.date.isValid()) {
                continue;
            }
            QVariantMap item;
            item["time"] = l.time;
            item["name"] = l.name;
            item["type"] = l.type;
            item["day"] = l.day;
            item["isoDate"] = l.date.toString(Qt::ISODate);
            item["teacher"] = l.teacher;
            item["weekType"] = "all";
            item["classRoom"] = l.classRoom;
            grouped[l.date].append(item);
        }

        const QDate today = QDate::currentDate();
        static const QLocale ruLocale(QLocale::Russian);
        for (auto it = grouped.constBegin(); it != grouped.constEnd(); ++it) {
            const QDate date = it.key();
            QVariantMap dayMap;
            dayMap["dayName"] = ruLocale.toString(date, QStringLiteral("dd.MM.yyyy (dddd)"));
            dayMap["isoDate"] = date.toString(Qt::ISODate);
            dayMap["isPast"] = (date < today);
            dayMap["isToday"] = (date == today);
            dayMap["lessons"] = it.value();
            result.append(dayMap);
        }

        return result;
    }

    const QStringList daysOrder = {
        "Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"
    };

    QMap<QString, QVariantList> groupedLessons;
    for (const LessonInfo &l : lessons) {
        if (!matchesParity(l.weekType, parity)) {
            continue;
        }

        QVariantMap item;
        item["time"] = l.time;
        item["name"] = l.name;
        item["type"] = l.type;
        item["day"] = l.day;
        item["teacher"] = l.teacher;
        item["weekType"] = l.weekType;
        item["classRoom"] = l.classRoom;

        groupedLessons[l.day].append(item);
    }

    for (const QString &dayName : daysOrder) {
        QVariantMap dayMap;
        dayMap["dayName"] = dayName;
        dayMap["lessons"] = groupedLessons.value(dayName, QVariantList());
        result.append(dayMap);
    }

    return result;
}

void ScheduleManager::filterLessons()
{
    m_scheduleDays = buildScheduleDays(m_allLessons, m_weekParity, isSessionMode());
    emit scheduleChanged();
}

void ScheduleManager::filterTeacherLessons()
{
    m_teacherScheduleDays = buildScheduleDays(m_teacherLessons, m_teacherWeekParity, isTeacherSessionMode());
    emit teacherScheduleChanged();
}

void ScheduleManager::refreshSchedule(bool silent)
{
    if (m_isRefreshing) {
        if (silent) return;
        if (m_currentReply) {
            QNetworkReply *oldReply = m_currentReply;
            m_currentReply = nullptr;
            oldReply->disconnect(this);
            oldReply->abort();
            oldReply->deleteLater();
        }
        m_isRefreshing = false;
    }

    if (m_group.isEmpty() || m_period.isEmpty()) {
        if (!silent) {
            m_statusMessage = "Сначала выберите группу и период!";
            emit statusMessageChanged();
        }
        return;
    }

    saveInfo();

    m_refreshGroup = m_group;
    m_refreshPeriod = m_period;
    m_isRefreshing = true;
    m_isSilentRefresh = silent;
    emit isRefreshingChanged();

    if (!silent && m_allLessons.isEmpty()) {
        m_statusMessage = "Загрузка расписания...";
        emit statusMessageChanged();
    }

    QString formStr = detectFormForGroup(m_group);
    m_consoleOutput = QString("Отправка запроса к сайту БГТУ (%1, %2)...\n").arg(m_group, formStr);
    emit consoleOutputChanged();

    QUrl url("https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php");
    QNetworkRequest request(url);
    request.setTransferTimeout(8000);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/x-www-form-urlencoded; charset=UTF-8");
    request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum Android)");

    QByteArray postData;
    postData.append("namedata=schedule");
    postData.append("&group=");
    postData.append(QUrl::toPercentEncoding(m_group));
    postData.append("&period=");
    postData.append(m_period.toUtf8());
    postData.append("&form=");
    postData.append(QUrl::toPercentEncoding(formStr));

    m_currentReply = m_netManager->post(request, postData);
    connect(m_currentReply, &QNetworkReply::finished, this, &ScheduleManager::onReplyFinished);
}

void ScheduleManager::onReplyFinished()
{
    if (!m_currentReply) return;

    if (m_currentReply->error() != QNetworkReply::NoError) {
        if (!m_isSilentRefresh && m_allLessons.isEmpty()) {
            m_statusMessage = "Нет сети (офлайн-режим)";
            emit statusMessageChanged();
        }
        m_consoleOutput.append(QString("Ошибка сети (работаем офлайн): %1\n").arg(m_currentReply->errorString()));
        m_isRefreshing = false;
        m_isSilentRefresh = false;
        emit isRefreshingChanged();
        emit consoleOutputChanged();
        m_currentReply->deleteLater();
        m_currentReply = nullptr;
        return;
    }

    QByteArray responseData = m_currentReply->readAll();
    QString html = QString::fromUtf8(responseData);
    m_currentReply->deleteLater();
    m_currentReply = nullptr;

    parseHtmlAndPopulate(html, m_refreshGroup, m_refreshPeriod);
}

QList<LessonInfo> ScheduleManager::parseScheduleHtml(const QString &html, bool sessionMode) const
{
    QList<LessonInfo> parsedLessons;
    if (html.isEmpty()) {
        return parsedLessons;
    }

    static QRegularExpression trRegex("<tr[^>]*>(.*?)</tr>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression dayRegex("<td\\b(?=[^>]*class=[\"'][^\"']*daeweek)[^>]*>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression timeRegex("<td\\b(?=[^>]*class=[\"'][^\"']*schtime)([^>]*)>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression nameRegex("<td\\b(?=[^>]*class=[\"'][^\"']*schname)[^>]*>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression typeRegex("<(?:span|div)[^>]*class=[\"'][^\"']*schtype[^\"']*[\"'][^>]*>(.*?)</(?:span|div)>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression teacherRegex("<td\\b(?=[^>]*class=[\"'][^\"']*schteacher)[^>]*>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression groupRegex("<td\\b(?=[^>]*class=[\"'][^\"']*schgroup)[^>]*>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);
    static QRegularExpression classRegex("<td\\b(?=[^>]*class=[\"'][^\"']*schclass)[^>]*>(.*?)</td>", QRegularExpression::DotMatchesEverythingOption);

    QString currentDay;
    QDate currentDate;
    QString currentTime;
    QString timeForTwoRowspan;
    bool isTwoRowspanActive = false;

    auto trMatch = trRegex.globalMatch(html);
    while (trMatch.hasNext()) {
        auto m = trMatch.next();
        QString rowHtml = m.captured(1);

        auto dayM = dayRegex.match(rowHtml);
        if (dayM.hasMatch()) {
            currentDay = stripHtml(dayM.captured(1));
            currentDate = QDate();
            if (sessionMode) {
                parseDayDate(currentDay, &currentDate);
            }
        }

        bool hasRowspan2 = false;
        auto timeM = timeRegex.match(rowHtml);
        if (timeM.hasMatch()) {
            QString attrs = timeM.captured(1);
            if (attrs.contains("rowspan", Qt::CaseInsensitive) && attrs.contains("2")) {
                hasRowspan2 = true;
            }
            currentTime = stripHtml(timeM.captured(2));
        }

        auto nameM = nameRegex.match(rowHtml);
        if (!nameM.hasMatch()) {
            continue;
        }

        QString rawNameCell = nameM.captured(1);
        QString typeOfLesson;
        auto typeM = typeRegex.match(rawNameCell);
        if (typeM.hasMatch()) {
            typeOfLesson = stripHtml(typeM.captured(1));
            rawNameCell.remove(typeM.captured(0));
        }
        QString nameOfLesson = stripHtml(rawNameCell);

        QString nameTeacher;
        auto teacherM = teacherRegex.match(rowHtml);
        if (teacherM.hasMatch()) {
            nameTeacher = stripHtml(teacherM.captured(1));
        }
        if (nameTeacher.isEmpty()) {
            auto groupM = groupRegex.match(rowHtml);
            if (groupM.hasMatch()) {
                nameTeacher = stripHtml(groupM.captured(1));
            }
        }

        QString classRoom;
        auto classM = classRegex.match(rowHtml);
        if (classM.hasMatch()) {
            classRoom = stripHtml(classM.captured(1));
        }

        QString typeOfWeek = "all";
        QString lessonTime = currentTime;

        if (sessionMode) {
            typeOfWeek = "all";
        } else if (hasRowspan2) {
            typeOfWeek = "нечёт";
            isTwoRowspanActive = true;
            timeForTwoRowspan = currentTime;
        } else if (isTwoRowspanActive) {
            typeOfWeek = "чет";
            lessonTime = timeForTwoRowspan;
            isTwoRowspanActive = false;
        } else {
            typeOfWeek = "all";
        }

        if (nameOfLesson.isEmpty()) {
            continue;
        }

        LessonInfo info;
        info.time = lessonTime;
        info.name = nameOfLesson;
        info.type = typeOfLesson;
        info.day = currentDay;
        info.date = currentDate;
        info.teacher = nameTeacher;
        info.weekType = typeOfWeek;
        info.classRoom = classRoom;
        parsedLessons.append(info);
    }

    return parsedLessons;
}

void ScheduleManager::parseHtmlAndPopulate(const QString &html, const QString &targetGroup, const QString &targetPeriod)
{
    if (html.isEmpty()) {
        if (!m_isSilentRefresh && m_allLessons.isEmpty()) {
            m_statusMessage = "Получен пустой ответ от сервера";
            emit statusMessageChanged();
        }
        m_isRefreshing = false;
        m_isSilentRefresh = false;
        emit isRefreshingChanged();
        return;
    }

    const QString grp = targetGroup.isEmpty() ? m_group : targetGroup;
    const QString per = targetPeriod.isEmpty() ? m_period : targetPeriod;
    const bool isStillCurrent = (grp == m_group && per == m_period);
    const bool session = per.trimmed().endsWith(QStringLiteral("_2"));
    QList<LessonInfo> parsedLessons = parseScheduleHtml(html, session);

    QString fileContent;
    for (const LessonInfo &info : parsedLessons) {
        fileContent += QString("%1|%2|%3|%4|%5|%6|%7|%8\n")
                           .arg(info.time, info.name, info.type, info.day,
                                info.teacher, info.weekType, info.classRoom,
                                info.date.isValid() ? info.date.toString(Qt::ISODate) : QString());
    }

    if (!parsedLessons.isEmpty()) {
        saveScheduleToFile(fileContent, grp, per);
        if (isStillCurrent) {
            m_allLessons = parsedLessons;
            m_statusMessage = QString("Обновлено: %1").arg(QDateTime::currentDateTime().toString("dd.MM.yyyy, HH:mm"));
            m_consoleOutput.append(QString("Успешно загружено %1 пар.\n").arg(parsedLessons.size()));
            filterLessons();
        }
    } else if (isStillCurrent) {
        if (m_allLessons.isEmpty()) {
            m_statusMessage = session ? "Расписание сессии пока не опубликовано"
                                      : "В расписании нет пар (семестр не заполнен)";
        }
        m_consoleOutput.append("Ответ получен, но занятий в таблице не обнаружено.\n");
    }

    m_isRefreshing = false;
    m_isSilentRefresh = false;
    emit isRefreshingChanged();
    emit statusMessageChanged();
    emit consoleOutputChanged();
}

QString ScheduleManager::oppositeWeekParity() const
{
    return (m_weekParity == "не чет") ? "чет" : "не чет";
}

QVariantList ScheduleManager::lessonsForDay(int dayIndex, const QString &parity) const
{
    if (isSessionMode()) {
        return {};
    }
    static const QStringList daysOrder = {
        "Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"
    };
    if (dayIndex < 0 || dayIndex >= daysOrder.size()) {
        return {};
    }

    const QString &targetDay = daysOrder[dayIndex];
    QVariantList result;
    for (const LessonInfo &l : m_allLessons) {
        if (l.day == targetDay && matchesParity(l.weekType, parity)) {
            QVariantMap item;
            item["time"] = l.time;
            item["name"] = l.name;
            item["type"] = l.type;
            item["day"] = l.day;
            item["teacher"] = l.teacher;
            item["weekType"] = l.weekType;
            item["classRoom"] = l.classRoom;
            result.append(item);
        }
    }
    return result;
}

void ScheduleManager::setUiScalePercent(int percent)
{
    percent = qBound(25, percent, 250);
    if (m_uiScalePercent == percent)
        return;
    m_uiScalePercent = percent;
    QSettings().setValue(QStringLiteral("ui/scalePercent"), percent);
    emit uiScalePercentChanged();
}

void ScheduleManager::previewUiScale(int percent)
{
    percent = qBound(25, percent, 250);
    if (percent == m_savedUiScalePercent) {
        revertUiScale();
        return;
    }
    if (percent != m_uiScalePercent) {
        m_uiScalePercent = percent;
        emit uiScalePercentChanged();
    }
    m_previewSecondsLeft = 10;
    emit previewSecondsLeftChanged();
    m_previewTimer->start();
}

void ScheduleManager::confirmUiScale()
{
    if (m_previewSecondsLeft <= 0)
        return;
    m_previewTimer->stop();
    m_savedUiScalePercent = m_uiScalePercent;
    QSettings().setValue(QStringLiteral("ui/scalePercent"), m_savedUiScalePercent);
    m_previewSecondsLeft = 0;
    emit previewSecondsLeftChanged();
}

void ScheduleManager::revertUiScale()
{
    m_previewTimer->stop();
    if (m_previewSecondsLeft != 0) {
        m_previewSecondsLeft = 0;
        emit previewSecondsLeftChanged();
    }
    if (m_uiScalePercent != m_savedUiScalePercent) {
        m_uiScalePercent = m_savedUiScalePercent;
        emit uiScalePercentChanged();
    }
}

void ScheduleManager::resetUiScale()
{
    m_savedUiScalePercent = 100;
    QSettings().setValue(QStringLiteral("ui/scalePercent"), 100);
    revertUiScale();
}

QVariantList ScheduleManager::parseUsefulLinks(const QString &rawText) const
{
    QVariantList result;
    const QStringList lines = rawText.split(QLatin1Char('\n'));
    for (const QString &rawLine : lines) {
        const QString line = rawLine.trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#'))) {
            continue;
        }
        const int sep = line.indexOf(QLatin1Char('|'));
        QString url;
        QString title;
        if (sep != -1) {
            url = line.left(sep).trimmed();
            title = line.mid(sep + 1).trimmed();
        } else {
            url = line;
            title = line;
        }
        if (url.isEmpty()) {
            continue;
        }
        if (!url.startsWith(QStringLiteral("http://"), Qt::CaseInsensitive)
            && !url.startsWith(QStringLiteral("https://"), Qt::CaseInsensitive)) {
            continue;
        }
        if (title.isEmpty()) {
            title = url;
        }
        QVariantMap item;
        item[QStringLiteral("url")] = url;
        item[QStringLiteral("title")] = title;
        result.append(item);
    }
    return result;
}

void ScheduleManager::loadCachedUsefulLinks()
{
    const QString path = QDir(m_baseDir).filePath(QStringLiteral("useful_links.txt"));
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }
    const QString raw = QString::fromUtf8(file.readAll());
    file.close();
    m_usefulLinks = parseUsefulLinks(raw);
    emit usefulLinksChanged();
}

void ScheduleManager::saveCachedUsefulLinks(const QString &rawText) const
{
    const QString path = QDir(m_baseDir).filePath(QStringLiteral("useful_links.txt"));
    QFile file(path);
    if (file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        file.write(rawText.toUtf8());
        file.close();
    }
}

void ScheduleManager::fetchUsefulLinks()
{
    if (m_usefulLinksReply) {
        QNetworkReply *old = m_usefulLinksReply;
        m_usefulLinksReply = nullptr;
        old->disconnect(this);
        old->abort();
        old->deleteLater();
    }

    const quint64 reqId = ++m_usefulLinksRequestId;
    m_hasUsefulLinksError = false;
    m_isLoadingUsefulLinks = true;
    emit hasUsefulLinksErrorChanged();
    emit isLoadingUsefulLinksChanged();

    fetchUsefulLinksFromMirror(0, reqId);
}

void ScheduleManager::fetchUsefulLinksFromMirror(int mirrorIndex, quint64 reqId)
{
    static const QStringList kUsefulLinksUrls = {
        QStringLiteral("https://github.com/T12ASH/guiLessonShowerForBSTU/releases/latest/download/useful_links.txt"),
        QStringLiteral("https://raw.githubusercontent.com/T12ASH/guiLessonShowerForBSTU/main/updater/useful_links.txt"),
        QStringLiteral("https://raw.githubusercontent.com/T12ASH/guiLessonShowerForBSTU/master/updater/useful_links.txt")
    };

    if (reqId != m_usefulLinksRequestId) {
        return;
    }

    if (mirrorIndex >= kUsefulLinksUrls.size()) {
        m_isLoadingUsefulLinks = false;
        if (m_usefulLinks.isEmpty()) {
            m_hasUsefulLinksError = true;
            emit hasUsefulLinksErrorChanged();
        }
        emit isLoadingUsefulLinksChanged();
        return;
    }

    const QUrl linkUrl(kUsefulLinksUrls[mirrorIndex]);
    QNetworkRequest request(linkUrl);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum)");

    QNetworkReply *reply = m_netManager->get(request);
    m_usefulLinksReply = reply;

    QPointer<ScheduleManager> self(this);
    connect(reply, &QNetworkReply::finished, this, [self, reply, mirrorIndex, reqId]() {
        const bool ok = (reply->error() == QNetworkReply::NoError);
        const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray data = ok ? reply->readAll() : QByteArray();
        if (self && self->m_usefulLinksReply == reply) {
            self->m_usefulLinksReply = nullptr;
        }
        reply->deleteLater();

        if (!self || reqId != self->m_usefulLinksRequestId) {
            return;
        }

        if (ok && (httpStatus == 0 || (httpStatus >= 200 && httpStatus < 300))) {
            const QString rawText = QString::fromUtf8(data);
            const QVariantList parsed = self->parseUsefulLinks(rawText);
            if (!parsed.isEmpty() || rawText.trimmed().isEmpty()) {
                self->saveCachedUsefulLinks(rawText);
                self->m_usefulLinks = parsed;
                self->m_hasUsefulLinksError = false;
                self->m_isLoadingUsefulLinks = false;
                emit self->usefulLinksChanged();
                emit self->hasUsefulLinksErrorChanged();
                emit self->isLoadingUsefulLinksChanged();
                return;
            }
        }

        self->fetchUsefulLinksFromMirror(mirrorIndex + 1, reqId);
    });
}

void ScheduleManager::loadTeachersInfoJson()
{
    const QStringList candidates = {
        m_baseDir + QStringLiteral("/teachers.json"),
        QStringLiteral(":/qt/qml/BSTUcurriculum/data/teachers.json"),
        QStringLiteral(":/BSTUcurriculum/data/teachers.json"),
        QStringLiteral(":/data/teachers.json")
    };

    for (const QString &path : candidates) {
        QFile f(path);
        if (f.exists() && f.open(QIODevice::ReadOnly)) {
            const QByteArray bytes = f.readAll();
            f.close();
            if (!bytes.isEmpty()) {
                teacher_api_init_teachers_info(bytes.constData());
                m_teachersInfoInitialized = true;
                return;
            }
        }
    }
}

QVariantMap ScheduleManager::getTeacherInfo(const QString &teacherName) const
{
    QVariantMap result;
    const QString cleanName = normalizeTeacherDisplayName(teacherName);
    result.insert(QStringLiteral("found"), false);
    result.insert(QStringLiteral("name"), cleanName);
    result.insert(QStringLiteral("email"), QString());
    result.insert(QStringLiteral("kafedra"), QString());

    if (cleanName.isEmpty() || !m_teachersInfoInitialized) {
        return result;
    }

    const QByteArray nameUtf8 = cleanName.toUtf8();
    char *rawJson = teacher_api_get_teacher_info_json(nameUtf8.constData());
    QByteArray jsonBytes;
    if (rawJson) {
        jsonBytes = QByteArray(rawJson);
        teacher_api_free_string(rawJson);
    }

    if (jsonBytes.trimmed().isEmpty()) {
        return result;
    }

    const QJsonDocument doc = QJsonDocument::fromJson(jsonBytes);
    if (!doc.isObject()) {
        return result;
    }

    const QJsonObject obj = doc.object();
    const QString name = obj.value(QStringLiteral("name")).toString().trimmed();
    const QString email = obj.value(QStringLiteral("email")).toString().trimmed();
    const QString kafedra = obj.value(QStringLiteral("kafedra")).toString().trimmed();

    if (!name.isEmpty() || !email.isEmpty() || !kafedra.isEmpty()) {
        result.insert(QStringLiteral("found"), true);
        result.insert(QStringLiteral("name"), name.isEmpty() ? cleanName : name);
        result.insert(QStringLiteral("email"), email);
        result.insert(QStringLiteral("kafedra"), kafedra);
    }
    return result;
}

void ScheduleManager::copyToClipboard(const QString &text) const
{
    if (QClipboard *cb = QGuiApplication::clipboard()) {
        cb->setText(text);
    }
}

bool ScheduleManager::parseRemoteNotice(const QString &rawText, QString *outMode, QString *outBody) const
{
    QString normalized = rawText;
    normalized.replace(QStringLiteral("\r\n"), QStringLiteral("\n"));
    normalized.replace(QLatin1Char('\r'), QLatin1Char('\n'));

    const QStringList lines = normalized.split(QLatin1Char('\n'));
    if (lines.size() < 2) {
        return false;
    }

    const QString line0 = lines[0].trimmed();
    const QString line1 = lines[1].trimmed();
    if (!line0.startsWith(QStringLiteral("Info="), Qt::CaseInsensitive)
        || !line1.startsWith(QStringLiteral("Alert="), Qt::CaseInsensitive)) {
        return false;
    }

    const QString infoVal = line0.mid(5).trimmed().toLower();
    const QString alertVal = line1.mid(6).trimmed().toLower();

    // Order is fixed (Info first, Alert second).
    // If both are 'y' or both are 'n', pick the first one (Info).
    const QString mode = (alertVal == QStringLiteral("y") && infoVal != QStringLiteral("y"))
        ? QStringLiteral("alert")
        : QStringLiteral("info");

    QStringList bodyLines;
    for (int i = 2; i < lines.size(); ++i) {
        bodyLines.append(lines[i]);
    }
    const QString body = bodyLines.join(QLatin1Char('\n')).trimmed();
    if (body.isEmpty()) {
        return false;
    }

    if (outMode) *outMode = mode;
    if (outBody) *outBody = body;
    return true;
}

void ScheduleManager::fetchRemoteNotice()
{
    if (m_remoteNoticeReply) {
        QNetworkReply *old = m_remoteNoticeReply;
        m_remoteNoticeReply = nullptr;
        old->disconnect(this);
        old->abort();
        old->deleteLater();
    }

    const quint64 reqId = ++m_remoteNoticeRequestId;

    QString ver = QStringLiteral(APP_VERSION).trimmed();
    if (!ver.startsWith(QLatin1Char('v'), Qt::CaseInsensitive)) {
        ver.prepend(QLatin1Char('v'));
    }

    const QUrl noticeUrl(
        QStringLiteral("https://github.com/T12ASH/guiLessonShowerForBSTU/releases/download/%1/info.txt").arg(ver)
    );
    QNetworkRequest request(noticeUrl);
    request.setTransferTimeout(8000);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
    request.setRawHeader("Cache-Control", "no-cache");
    request.setRawHeader("Pragma", "no-cache");
    request.setRawHeader("User-Agent", "Mozilla/5.0 (BSTUcurriculum)");

    QNetworkReply *reply = m_netManager->get(request);
    m_remoteNoticeReply = reply;

    QPointer<ScheduleManager> self(this);
    connect(reply, &QNetworkReply::finished, this, [self, reply, reqId]() {
        const bool ok = (reply->error() == QNetworkReply::NoError);
        const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray data = ok ? reply->readAll() : QByteArray();
        if (self && self->m_remoteNoticeReply == reply) {
            self->m_remoteNoticeReply = nullptr;
        }
        reply->deleteLater();

        if (!self || reqId != self->m_remoteNoticeRequestId) {
            return;
        }

        if (ok && (httpStatus == 0 || (httpStatus >= 200 && httpStatus < 300))) {
            const QString rawText = QString::fromUtf8(data);
            QString mode;
            QString body;
            if (self->parseRemoteNotice(rawText, &mode, &body)) {
                const QString hash = QString::fromLatin1(
                    QCryptographicHash::hash((mode + QLatin1Char('\n') + body).toUtf8(),
                                             QCryptographicHash::Sha256).toHex());
                QSettings settings;
                QStringList dismissed = settings.value(QStringLiteral("notice/dismissedHashes")).toStringList();
                const QString legacyHash = settings.value(QStringLiteral("notice/dismissedHash")).toString();
                if (!legacyHash.isEmpty() && !dismissed.contains(legacyHash)) {
                    dismissed.append(legacyHash);
                }
                if (!dismissed.contains(hash)) {
                    self->m_remoteNoticeMode = mode;
                    self->m_remoteNoticeText = body;
                    self->m_remoteNoticeHash = hash;
                    self->m_hasRemoteNotice = true;
                    emit self->remoteNoticeChanged();
                }
            }
        }
    });
}

void ScheduleManager::dismissRemoteNotice()
{
    if (!m_remoteNoticeHash.isEmpty()) {
        QSettings settings;
        QStringList dismissed = settings.value(QStringLiteral("notice/dismissedHashes")).toStringList();
        if (!dismissed.contains(m_remoteNoticeHash)) {
            dismissed.append(m_remoteNoticeHash);
            // Keep history bounded to last 50 dismissed notices
            while (dismissed.size() > 50) {
                dismissed.removeFirst();
            }
            settings.setValue(QStringLiteral("notice/dismissedHashes"), dismissed);
        }
    }
    if (m_hasRemoteNotice) {
        m_hasRemoteNotice = false;
        emit remoteNoticeChanged();
    }
}
