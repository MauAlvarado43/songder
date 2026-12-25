#!/usr/bin/env sh
# Usage: bin/keystore.sh. Creates the Play Store upload key (once).
set -e
cd "$(dirname "$0")/.."
if [ -f android/key.properties ]; then
    echo "android/key.properties already exists. Not overwriting it."
    exit 1
fi
printf "Key password (at least 6 characters): "
stty -echo; read -r KS_PASS; stty echo; echo
export KS_PASS
keytool -genkeypair -keystore android/upload-keystore.jks -alias upload \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass:env KS_PASS -keypass:env KS_PASS -dname "CN=Songder"
cat > android/key.properties <<PROPS
storePassword=$KS_PASS
keyPassword=$KS_PASS
keyAlias=upload
storeFile=upload-keystore.jks
PROPS
echo "Done. Back up android/upload-keystore.jks and android/key.properties outside the repo:"
echo "without them you cannot publish updates signed with the same key."
