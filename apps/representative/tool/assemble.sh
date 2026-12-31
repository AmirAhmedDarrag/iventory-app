#!/bin/zsh
# The representative app needs a newer Flutter than this branch, which stays on
# 3.19 for Windows 7. This lays out a copy it can be built from: the package
# versions of its last release (redesign/brand-v2, ea2171c) with today's code.
#
#   apps/representative/tool/assemble.sh /path/to/an/empty/folder
#   cd /path/to/an/empty/folder/apps/representative
#   flutter test test && flutter build apk --release --target-platform android-arm,android-arm64
#
# `flutter` must be the newer one. android/key.properties is copied when it is
# there; without it the APK is signed for testing only.
set -e
here=${0:A:h:h:h:h}; out=${1:?where to put the copy}
mkdir -p $out; out=${out:A}
[[ -z "$(ls -A $out)" ]] || { echo "$out is not empty" >&2; exit 1 }
git -C $here archive ea2171c | tar x -C $out
rm -rf $out/apps/desktop $out/apps/license_admin
sed -i '' '/apps\/desktop/d;/apps\/license_admin/d' $out/pubspec.yaml

for folder in packages/{data,domain,protocol,server,l10n,design_system,license_format}; do
  for part in lib test; do
    [[ -d $here/$folder/$part ]] && rsync -a --delete $here/$folder/$part/ $out/$folder/$part/
  done
done
rsync -a --exclude build --exclude .dart_tool --exclude .gradle --exclude release-files --exclude local.properties \
  --exclude Generated.xcconfig --exclude ephemeral $here/apps/representative/ $out/apps/representative/

# What the two generations of packages write differently.
cat > $out/packages/data/lib/src/sqlite_library.dart <<'X'
import 'package:sqlite3/sqlite3.dart';

/// The encrypting library is compiled in by the build here.
void useBundledSqlite() {}

Database openSqlite(String path, {OpenMode mode = OpenMode.readWriteCreate}) => sqlite3.open(path, mode: mode);
X
perl -pi -e 's/\.dispose\(\);/.close();/' $out/packages/data/lib/src/open.dart
theme=$out/packages/design_system/lib/src/theme.dart
perl -pi -e 's/\b(CardTheme|DialogTheme|TabBarTheme)\(/$1Data(/g' $theme
perl -0pi -e "s/\A/import 'package:flutter\/cupertino.dart' show CupertinoPageTransitionsBuilder;\n/" $theme

# Two plugins disagree about a Linux library that no phone has.
cat >> $out/pubspec.yaml <<'X'

dependency_overrides:
  dbus: ^0.8.0
X
cd $out && flutter pub get
cd packages/data && dart run build_runner build
