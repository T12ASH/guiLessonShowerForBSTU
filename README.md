# Расписание БГТУ

Кроссплатформенное приложение (Desktop & Android) с графическим интерфейсом на **C++20 / Qt 6 (QML)** для удобного просмотра расписания занятий Брянского государственного технического университета (БГТУ).

Проект - форк оригинальной консольной утилиты [cliLessonShowerForBSTU](https://codeberg.org/overlord_zpyxkhtnvorplimbex/cliLessonShowerForBSTU) и развивает её идеи в виде полноценного графического и мобильного клиента.

<p align="center">
  <a href="https://github.com/T12ASH/guiLessonShowerForBSTU">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="icons/starme_confetti_dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="icons/starme_confetti_light.svg">
      <img alt="Star T12ASH/guiLessonShowerForBSTU on GitHub" src="icons/starme_confetti_dark.svg" width="100%">
    </picture>
  </a>
</p>

---

##  Основные возможности

* **Полноценный офлайн-режим:** автоматическое локальное кэширование расписания, списка групп  и учебных периодов. При запуске приложение мгновенно открывает сохранённое расписание и тихо обновляет его в фоне при наличии сети.
* **Автоматический расчёт чётности недели:** приложение само определяет текущую неделю от начала семестра и позволяет переключаться между ними в один клик.
* **Живой таймер пар:** подсветка текущего занятия с обратным отсчётом до конца пары, уведомление о паре, которая начнётся в ближайшие 15 минут, и визуальное приглушение уже прошедших занятий.
* **Мультиязычный интерфейс:** встроенная поддержка русского (`RU`), английского (`EN`), немецкого (`DE`) и французского (`FR`) языков с переводом типов занятий и аудиторий.

---

##  Технологический стек

* **Язык:** C++20, QML / JavaScript
* **Фреймворк:** Qt 6.8+ (`Quick`, `QuickControls2`, `Network`, `Svg`)
* **Система сборки:** CMake 3.16+
* **Android:** поддержка SDK 26–34, автоматическая интеграция OpenSSL (`KDAB/android_openssl`)

---

##  Сборка и запуск

### Зависимости (Arch Linux)
```bash
sudo pacman -S cmake ninja qt6-base qt6-declarative qt6-svg
```

### Сборка для Desktop (Linux)
```bash
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
./build/appBSTUcurriculum
```

### Сборка для Android
Требуются установленные Android SDK, NDK и Qt 6 for Android (`qt6-android`):
```bash
./build_android.sh
```
###  Сборка на RPM-системах(Fedora, RED OS, RHEL, OpenSUSE )

Сборка и установка пакета, предварительно скачал source code в tar.gz из Releases, и поместив его в ~/rpmbuild/SOURCES/:

```bash
# 1. Установите зависимости сборки
sudo dnf builddep packaging/rpm/guiLessonShowerForBSTU.spec

# 2. Создайте дерево сборки (если ещё не создано)
rpmdev-setuptree

# 3. Скопируйте файлы упаковки в ~/rpmbuild
cp packaging/rpm/guiLessonShowerForBSTU.spec ~/rpmbuild/SPECS/
cp packaging/rpm/guiLessonShowerForBSTU.desktop ~/rpmbuild/SOURCES/
cp packaging/rpm/guiLessonShowerForBSTU.xml ~/rpmbuild/SOURCES/
# 4. Соберите пакет
rpmbuild -ba ~/rpmbuild/SPECS/guiLessonShowerForBSTU.spec

# 5. Установите готовый пакет
sudo dnf install ~/rpmbuild/RPMS/x86_64/guiLessonShowerForBSTU-*.rpm
```
### Установка на RPM-системах
Скачайте из releases .rpm пакет, зайдите в папку, куда скачался пакет и выполните:
```bash
sudo dnf install ./guiLessonShowerForBSTU-*.rpm
```

---

##  Авторы

* **[overlord_zpyxkhtnvorplimbex](https://codeberg.org/overlord_zpyxkhtnvorplimbex)** - создатель оригинального проекта и концепции парсера расписания ([cliLessonShowerForBSTU](https://codeberg.org/overlord_zpyxkhtnvorplimbex/cliLessonShowerForBSTU)), который лёг в основу этого приложения.
* [T12ASH](https://github.com/T12ASH) - разработка графического интерфейса на Qt6/QML, мобильной версии под Android.

---

##  Лицензия

Исходный код проекта распространяется под свободной лицензией **GNU General Public License v3.0 (GPLv3)** - подробности см. в файле [LICENSE](LICENSE).

Официальный логотип и символика БГТУ (`icons/app.svg`, `android/mipmap-*`) являются собственностью ФГБОУ ВО «БГТУ», не покрываются лицензией GPLv3 и используются исключительно в информационных целях для идентификации учебного заведения. Неофициальное приложение.

> *Примечание: Это неофициальное студенческое приложение. Все данные расписания загружаются напрямую с открытого веб-ресурса БГТУ (`tu-bryansk.ru`).*

---
