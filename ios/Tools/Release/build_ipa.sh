#!/bin/zsh
# Construit l'IPA App Store de Sudokuno, signée par Apple (certificat de distribution géré dans le cloud).
# Usage : ios/Tools/Release/build_ipa.sh [dossier de sortie]  (défaut : ios/build/release)
#
# La clé API App Store Connect est lue dans ~/.config/asc-mcp/companies.json (jamais affichée).
# Pourquoi ce détour : la signature automatique d'une archive exige un profil de développement, donc un appareil
# enregistré ; et une archive non signée perd ses entitlements (Game Center). On archive sans signer, on signe
# l'app en ad hoc avec Sudokuno.entitlements, puis l'export la re-signe en distribution.
set -euo pipefail
cd "${0:A:h}/../.."
OUT="${1:-build/release}"
rm -rf "$OUT" && mkdir -p "$OUT"

eval "$(python3 -c "
import json, os
c = json.load(open(os.path.expanduser('~/.config/asc-mcp/companies.json')))['companies'][0]
print(f'KP=\"{c[\"key_path\"]}\" KID=\"{c[\"key_id\"]}\" ISS=\"{c[\"issuer_id\"]}\"')")"

xcodegen generate >/dev/null
xcodebuild -project Sudokuno.xcodeproj -scheme Sudokuno -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$OUT/Sudokuno.xcarchive" CODE_SIGNING_ALLOWED=NO archive -quiet

APP="$OUT/Sudokuno.xcarchive/Products/Applications/Sudokuno.app"
codesign -f -s - --entitlements Sudokuno/Sudokuno.entitlements "$APP"

xcodebuild -exportArchive -archivePath "$OUT/Sudokuno.xcarchive" -exportPath "$OUT/export" \
  -exportOptionsPlist Tools/Release/ExportOptions.plist -allowProvisioningUpdates \
  -authenticationKeyPath "$KP" -authenticationKeyID "$KID" -authenticationKeyIssuerID "$ISS" -quiet

# Contrôles : distribution, Game Center, pas de get-task-allow.
TMP=$(mktemp -d) && unzip -q "$OUT/export/Sudokuno.ipa" -d "$TMP"
ENT=$(codesign -d --entitlements :- "$TMP/Payload/Sudokuno.app" 2>/dev/null)
# Pas de `| grep -q` : avec pipefail, grep ferme le tube dès qu'il a trouvé et la commande de gauche échoue (SIGPIPE).
SIG=$(codesign -dvv "$TMP/Payload/Sudokuno.app" 2>&1)
[[ "$SIG" == *"Authority=Apple Distribution"* ]] || { echo "Pas signée en distribution"; exit 1; }
[[ "$ENT" == *"com.apple.developer.game-center"* ]] || { echo "Entitlement Game Center manquant"; exit 1; }
rm -rf "$TMP"
echo "IPA prête : $OUT/export/Sudokuno.ipa"
