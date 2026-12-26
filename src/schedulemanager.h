#ifndef SCHEDULEMANAGER_H
#define SCHEDULEMANAGER_H

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <QMap>
#include <QList>
#include <QSet>
#include <QDate>
#include <QDateTime>
#include <QtQml/qqmlregistration.h>

class QNetworkAccessManager;
class QNetworkReply;
class QTimer;

struct LessonInfo {
    QString time;
    QString name;
    QString type;
    QString day;
    QDate date;
    QString teacher;
    QString weekType;
    QString classRoom;
};

struct PeriodOption {
    QString value;
    QString label;
};

class ScheduleManager : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString group READ group WRITE setGroup NOTIFY groupChanged)
    Q_PROPERTY(QString period READ period WRITE setPeriod NOTIFY periodChanged)
    Q_PROPERTY(QString weekParity READ weekParity WRITE setWeekParity NOTIFY weekParityChanged)
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(bool isRefreshing READ isRefreshing NOTIFY isRefreshingChanged)
    Q_PROPERTY(bool isLoadingMeta READ isLoadingMeta NOTIFY isLoadingMetaChanged)
    Q_PROPERTY(bool hasMetaError READ hasMetaError NOTIFY hasMetaErrorChanged)
    Q_PROPERTY(QString statusMessage READ statusMessage NOTIFY statusMessageChanged)
    Q_PROPERTY(QString consoleOutput READ consoleOutput NOTIFY consoleOutputChanged)
    Q_PROPERTY(QVariantList scheduleDays READ scheduleDays NOTIFY scheduleChanged)
    Q_PROPERTY(QStringList availableGroups READ availableGroups NOTIFY availableGroupsChanged)
    Q_PROPERTY(QStringList customGroups READ customGroups NOTIFY customGroupsChanged)
    Q_PROPERTY(QVariantList availablePeriods READ availablePeriods NOTIFY availablePeriodsChanged)
    Q_PROPERTY(bool hasSchedule READ hasSchedule NOTIFY scheduleChanged)
    Q_PROPERTY(bool isSessionMode READ isSessionMode NOTIFY isSessionModeChanged)
    Q_PROPERTY(bool isDebugBuild READ isDebugBuild CONSTANT)
    Q_PROPERTY(QString customIconUrl READ customIconUrl NOTIFY customIconUrlChanged)
    Q_PROPERTY(bool hasCustomIcon READ hasCustomIcon NOTIFY customIconUrlChanged)
    Q_PROPERTY(int uiScalePercent READ uiScalePercent WRITE setUiScalePercent NOTIFY uiScalePercentChanged)
    Q_PROPERTY(int appliedUiScalePercent READ appliedUiScalePercent CONSTANT)
    Q_PROPERTY(int previewSecondsLeft READ previewSecondsLeft NOTIFY previewSecondsLeftChanged)

    // Teacher search & schedule properties (ported from kotlin_src)
    Q_PROPERTY(QStringList availableTeachers READ availableTeachers NOTIFY availableTeachersChanged)
    Q_PROPERTY(QStringList customTeachers READ customTeachers NOTIFY customTeachersChanged)
    Q_PROPERTY(bool isLoadingTeachers READ isLoadingTeachers NOTIFY isLoadingTeachersChanged)
    Q_PROPERTY(bool hasTeachersError READ hasTeachersError NOTIFY hasTeachersErrorChanged)
    Q_PROPERTY(QString selectedTeacher READ selectedTeacher NOTIFY selectedTeacherChanged)
    Q_PROPERTY(bool isLoadingTeacherSchedule READ isLoadingTeacherSchedule NOTIFY isLoadingTeacherScheduleChanged)
    Q_PROPERTY(QString teacherStatusMessage READ teacherStatusMessage NOTIFY teacherStatusMessageChanged)
    Q_PROPERTY(QVariantList teacherScheduleDays READ teacherScheduleDays NOTIFY teacherScheduleChanged)
    Q_PROPERTY(QString teacherWeekParity READ teacherWeekParity WRITE setTeacherWeekParity NOTIFY teacherWeekParityChanged)
    Q_PROPERTY(bool isTeacherSessionMode READ isTeacherSessionMode NOTIFY teacherScheduleChanged)

    // Useful links fetched from remote useful_links.txt
    Q_PROPERTY(QVariantList usefulLinks READ usefulLinks NOTIFY usefulLinksChanged)
    Q_PROPERTY(bool isLoadingUsefulLinks READ isLoadingUsefulLinks NOTIFY isLoadingUsefulLinksChanged)
    Q_PROPERTY(bool hasUsefulLinksError READ hasUsefulLinksError NOTIFY hasUsefulLinksErrorChanged)

    // Remote startup notice fetched from info.txt
    Q_PROPERTY(QString remoteNoticeMode READ remoteNoticeMode NOTIFY remoteNoticeChanged)
    Q_PROPERTY(QString remoteNoticeText READ remoteNoticeText NOTIFY remoteNoticeChanged)
    Q_PROPERTY(bool hasRemoteNotice READ hasRemoteNotice NOTIFY remoteNoticeChanged)

public:
    explicit ScheduleManager(QObject *parent = nullptr);
    ~ScheduleManager() override;

    QString group() const { return m_group; }
    QString period() const { return m_period; }
    QString weekParity() const { return m_weekParity; }
    QString language() const { return m_language; }
    bool isRefreshing() const { return m_isRefreshing; }
    bool isLoadingMeta() const { return m_isLoadingMeta; }
    bool hasMetaError() const { return m_hasMetaError; }
    QString statusMessage() const { return m_statusMessage; }
    QString consoleOutput() const { return m_consoleOutput; }
    QVariantList scheduleDays() const { return m_scheduleDays; }
    QStringList availableGroups() const { return m_availableGroups; }
    QStringList customGroups() const { return m_customGroups; }
    QVariantList availablePeriods() const { return m_availablePeriods; }
    bool hasSchedule() const { return !m_allLessons.isEmpty(); }
    bool isSessionMode() const;
    QString customIconUrl() const { return m_customIconUrl; }
    bool hasCustomIcon() const { return !m_customIconPath.isEmpty(); }
    int uiScalePercent() const { return m_uiScalePercent; }
    int appliedUiScalePercent() const { return m_appliedUiScalePercent; }
    void setUiScalePercent(int percent);
    int previewSecondsLeft() const { return m_previewSecondsLeft; }
    bool isDebugBuild() const {
#ifdef QT_DEBUG
        return true;
#else
        return false;
#endif
    }

    QStringList availableTeachers() const { return m_availableTeachers; }
    QStringList customTeachers() const { return m_customTeachers; }
    bool isLoadingTeachers() const { return m_isLoadingTeachers; }
    bool hasTeachersError() const { return m_hasTeachersError; }
    QString selectedTeacher() const { return m_selectedTeacher; }
    bool isLoadingTeacherSchedule() const { return m_isLoadingTeacherSchedule; }
    QString teacherStatusMessage() const { return m_teacherStatusMessage; }
    QVariantList teacherScheduleDays() const { return m_teacherScheduleDays; }
    QString teacherWeekParity() const { return m_teacherWeekParity; }
    bool isTeacherSessionMode() const;
    QVariantList usefulLinks() const { return m_usefulLinks; }
    bool isLoadingUsefulLinks() const { return m_isLoadingUsefulLinks; }
    bool hasUsefulLinksError() const { return m_hasUsefulLinksError; }
    QString remoteNoticeMode() const { return m_remoteNoticeMode; }
    QString remoteNoticeText() const { return m_remoteNoticeText; }
    bool hasRemoteNotice() const { return m_hasRemoteNotice; }

public slots:
    void setGroup(const QString &group);
    void addCustomGroup(const QString &groupName);
    void removeCustomGroup(const QString &groupName);
    void setPeriod(const QString &period);
    void setWeekParity(const QString &parity);
    void setLanguage(const QString &lang);
    void refreshSchedule(bool silent = false);
    void onSettingsOpened();
    void fetchGroupsForPeriod(const QString &periodCode);
    void fetchTeachersForPeriod(const QString &periodCode = QString(), bool force = false);
    void fetchTeacherSchedule(const QString &teacherName, const QString &periodCode = QString());
    void addCustomTeacher(const QString &teacherName);
    void removeCustomTeacher(const QString &teacherName);
    void setTeacherWeekParity(const QString &parity);
    void clearTeacherSchedule();
    void fetchUsefulLinks();
    void fetchRemoteNotice();
    void dismissRemoteNotice();
    QVariantMap getTeacherInfo(const QString &teacherName) const;
    void copyToClipboard(const QString &text) const;
    QString calculateCurrentWeekParity() const;
    QString periodLabel(const QString &periodValue) const;
    QString detectFormForGroup(const QString &groupName) const;
    static QString defaultAcademicPeriod();
    QString oppositeWeekParity() const;
    QVariantList lessonsForDay(int dayIndex, const QString &parity) const;
    void previewUiScale(int percent);
    void confirmUiScale();
    void revertUiScale();
    void resetUiScale();

signals:
    void groupChanged();
    void periodChanged();
    void weekParityChanged();
    void languageChanged();
    void isRefreshingChanged();
    void isLoadingMetaChanged();
    void hasMetaErrorChanged();
    void statusMessageChanged();
    void consoleOutputChanged();
    void scheduleChanged();
    void isSessionModeChanged();
    void availableGroupsChanged();
    void customGroupsChanged();
    void availablePeriodsChanged();
    void customIconUrlChanged();
    void uiScalePercentChanged();
    void previewSecondsLeftChanged();

    void availableTeachersChanged();
    void customTeachersChanged();
    void isLoadingTeachersChanged();
    void hasTeachersErrorChanged();
    void selectedTeacherChanged();
    void isLoadingTeacherScheduleChanged();
    void teacherStatusMessageChanged();
    void teacherScheduleChanged();
    void teacherWeekParityChanged();
    void usefulLinksChanged();
    void isLoadingUsefulLinksChanged();
    void hasUsefulLinksErrorChanged();
    void remoteNoticeChanged();

private slots:
    void onReplyFinished();
    void onMetaPageFinished();

private:
    void findBaseDirectory();
    void checkCustomIcon();
    void loadInfo();
    void saveInfo();
    void loadCachedMeta();
    void saveCachedPeriods();
    void saveCachedGroups();
    void loadCustomGroups();
    void saveCustomGroups();
    void loadCachedTeachers();
    void saveCachedTeachers();
    void loadCustomTeachers();
    void saveCustomTeachers();
    void deleteGroupCache(const QString &groupName) const;
    void deleteTeacherCache(const QString &teacherName) const;
    QString resolveTeacherName(const QString &teacherName) const;
    void fetchTeacherScheduleInternal(const QString &teacherName, const QString &periodCode, bool allowDefer);
    void loadCachedUsefulLinks();
    void loadTeachersInfoJson();
    void saveCachedUsefulLinks(const QString &rawText) const;
    QVariantList parseUsefulLinks(const QString &rawText) const;
    void fetchUsefulLinksFromMirror(int mirrorIndex, quint64 reqId);
    bool parseRemoteNotice(const QString &rawText, QString *outMode, QString *outBody) const;
    void rebuildPeriodsVariantList();
    QString groupScheduleCachePath(const QString &group, const QString &period) const;
    QString teacherScheduleCachePath(const QString &teacherName, const QString &period) const;
    void loadScheduleFromFile(bool allowLegacyFallback = false);
    void saveScheduleToFile(const QString &content, const QString &group, const QString &period);
    QList<LessonInfo> parseTeacherScheduleJson(const QByteArray &jsonBytes, bool sessionMode) const;
    bool loadTeacherScheduleFromCache(const QString &teacherName, const QString &period, QList<LessonInfo> *outLessons, QDateTime *outModified = nullptr) const;
    void saveTeacherScheduleToCache(const QString &teacherName, const QString &period, const QByteArray &jsonBytes) const;
    QList<LessonInfo> parseScheduleHtml(const QString &html, bool sessionMode) const;
    QVariantList buildScheduleDays(const QList<LessonInfo> &lessons, const QString &parity, bool sessionMode) const;
    void parseHtmlAndPopulate(const QString &html, const QString &targetGroup, const QString &targetPeriod);
    void filterLessons();
    void filterTeacherLessons();
    bool matchesParity(const QString &lessonWeekType, const QString &currentParity) const;
    static bool parseDayDate(const QString &dayText, QDate *outDate);
    void abortGroupReplies();

    QString m_group;
    QString m_period;
    QString m_weekParity;
    QString m_language;
    bool m_isRefreshing;
    bool m_isSilentRefresh;
    bool m_isLoadingMeta;
    bool m_hasMetaError;
    QString m_statusMessage;
    QString m_consoleOutput;
    QString m_customIconPath;
    QString m_customIconUrl;
    QString m_baseDir;
    int m_appliedUiScalePercent = 100;
    int m_uiScalePercent = 100;
    int m_savedUiScalePercent = 100;
    int m_previewSecondsLeft = 0;
    QTimer *m_previewTimer = nullptr;

    QList<LessonInfo> m_allLessons;
    bool m_lastSessionMode = false;
    QVariantList m_scheduleDays;
    QStringList m_availableGroups;
    QSet<QString> m_serverGroups;
    QStringList m_customGroups;
    QMap<QString, QString> m_groupToForm;
    QList<PeriodOption> m_periodOptions;
    QVariantList m_availablePeriods;

    QStringList m_availableTeachers;
    QSet<QString> m_serverTeachers;
    QStringList m_customTeachers;
    bool m_isLoadingTeachers = false;
    bool m_hasTeachersError = false;
    QString m_selectedTeacher;
    QString m_teacherPeriod;
    QString m_teacherWeekParity;
    bool m_isLoadingTeacherSchedule = false;
    QString m_teacherStatusMessage;
    QList<LessonInfo> m_teacherLessons;
    QVariantList m_teacherScheduleDays;

    QNetworkAccessManager *m_netManager;
    QNetworkReply *m_currentReply;
    QNetworkReply *m_metaReply;
    QString m_refreshGroup;
    QString m_refreshPeriod;
    QList<QNetworkReply*> m_groupReplies;
    QStringList m_pendingFetchedGroups;
    quint64 m_teachersRequestId = 0;
    quint64 m_teacherScheduleRequestId = 0;
    QVariantList m_usefulLinks;
    bool m_isLoadingUsefulLinks = false;
    bool m_hasUsefulLinksError = false;
    quint64 m_usefulLinksRequestId = 0;
    QNetworkReply *m_usefulLinksReply = nullptr;
    QNetworkReply *m_teachersReply = nullptr;
    QNetworkReply *m_teacherScheduleReply = nullptr;
    QString m_teachersLoadedPeriod;
    QString m_pendingTeacherLookup;
    QString m_pendingTeacherPeriod;
    bool m_teachersInfoInitialized = false;
    QString m_remoteNoticeMode;
    QString m_remoteNoticeText;
    QString m_remoteNoticeHash;
    bool m_hasRemoteNotice = false;
    quint64 m_remoteNoticeRequestId = 0;
    QNetworkReply *m_remoteNoticeReply = nullptr;
};

#endif // SCHEDULEMANAGER_H