#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

APP_NAME="Annotate"
SCHEME="Annotate"
CONFIG="Release"
DERIVED_DATA="build/DerivedData"
APP_SRC="$DERIVED_DATA/Build/Products/$CONFIG/$APP_NAME.app"
APP_DST="build/$APP_NAME.app"
INSTALL="${INSTALL:-0}"

if ! command -v xcodegen >/dev/null 2>&1; then
    echo "Instalando xcodegen (solo la primera vez)..."
    brew install xcodegen
fi

echo "Generando proyecto Xcode..."
xcodegen generate

echo "Compilando $APP_NAME.app..."
xcodebuild \
    -project Annotate.xcodeproj \
    -scheme "$SCHEME" \
    -configuration "$CONFIG" \
    -destination "platform=macOS" \
    -derivedDataPath "$DERIVED_DATA" \
    CODE_SIGNING_ALLOWED=NO \
    MARKETING_VERSION="${MARKETING_VERSION:-1.0.0}" \
    CURRENT_PROJECT_VERSION="${CURRENT_PROJECT_VERSION:-1}" \
    build

rm -rf "$APP_DST"
ditto "$APP_SRC" "$APP_DST"

echo ""
echo "Listo: $ROOT/$APP_DST"
echo ""
echo "Para usar la app:"
echo "  open \"$APP_DST\""
echo ""
echo "Para instalar en Aplicaciones:"
echo "  INSTALL=1 ./scripts/packaging/build_local_app.sh"
echo "  (o arrastra build/Annotate.app a la carpeta Aplicaciones)"

if [[ "$INSTALL" == "1" ]]; then
    rm -rf "/Applications/$APP_NAME.app"
    ditto "$APP_DST" "/Applications/$APP_NAME.app"
    echo ""
    echo "Instalada en /Applications/$APP_NAME.app"
    open "/Applications/$APP_NAME.app"
fi