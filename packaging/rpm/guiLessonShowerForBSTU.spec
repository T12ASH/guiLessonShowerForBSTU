Name:           guiLessonShowerForBSTU
Version:        1.1.4
Release:        1%{?dist}
Summary:        Расписание занятий БГТУ

License:        GPL-3.0-or-later
URL:            https://github.com/T12ASH/guiLessonShowerForBSTU

Source0:        %{name}-%{version}.tar.gz
Source1:        %{name}.desktop
Source2:        %{name}.appdata.xml
# Patch0:         fix-install.patch

# ================ ЗАВИСИМОСТИ ================
# Что нужно установить ТОЛЬКО для сборки (не пойдёт в готовый rpm):
BuildRequires:  cmake >= 3.16
BuildRequires:  gcc-c++
BuildRequires:  ninja-build
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  qt6-qtsvg-devel
BuildRequires:  desktop-file-utils
BuildRequires:  libappstream-glib


Requires:       qt6-qtbase
Requires:       qt6-qtdeclarative
Requires:       qt6-qtsvg

# ================ ОПИСАНИЕ ================
%description
Графическое приложение для просмотра расписания Брянского государственного технического университета

# ================ ПОДГОТОВКА ================
%prep
%autosetup -n %{name}-%{version}/
# Распаковывает Source0 и применяет патчи (если есть).

# ================ СБОРКА ================
%build
%cmake -G Ninja -DCMAKE_BUILD_TYPE=Release
%cmake_build
# Запускает cmake и компилирует код в изолированной папке.


%install
%cmake_install

install -Dpm 0644 %{SOURCE1} %{buildroot}%{_datadir}/applications/%{name}.desktop
install -Dpm 0644 %{SOURCE2} %{buildroot}%{_datadir}/metainfo/%{name}.appdata.xml
install -Dpm 0644 icons/app.svg %{buildroot}%{_datadir}/icons/app.svg

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{name}.desktop
appstream-util validate-relax --nonet %{buildroot}%{_datadir}/metainfo/%{name}.appdata.xml


%files
%license LICENSE
%doc README.md
%{_bindir}/appBSTUcurriculum
%{_datadir}/applications/%{name}.desktop
%{_datadir}/metainfo/%{name}.appdata.xml
%{_datadir}/icons/app.svg
# ================ ИСТОРИЯ ИЗМЕНЕНИЙ ================
%changelog
* Sat Dec 05 2026 overlordZpyxkhtnvorplimbex <yajjubinbun@gmail.com> - 1.1.4-1
- Initial package.
