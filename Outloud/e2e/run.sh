#!/bin/bash
# Throwaway CI VM only: grants permissions and redirects the API hosts to a local mock.
set -x
cd "$(dirname "$0")/.."
mkdir -p /tmp/e2e
shot() { screencapture -x /tmp/e2e/$1.png; sips -Z ${2:-1300} -s format jpeg -s formatOptions 55 /tmp/e2e/$1.png --out /tmp/e2e/$1.jpg >/dev/null
  { set +x; } 2>/dev/null; echo "IMG-BEGIN $1"; base64 -b 4000 -i /tmp/e2e/$1.jpg; echo "IMG-END $1"; set -x; }
csrutil status; sw_vers -productVersion
system_profiler SPAudioDataType | head -40
swiftc -o /tmp/e2e/fn e2e/fn.swift
app=$PWD/build/Outloud.app

open "$app"; sleep 5; pgrep -x Outloud; shot setup; pkill -x Outloud

# TLS + hosts
cd /tmp/e2e
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 30 -subj "/CN=e2e CA" 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout leaf.key -out leaf.csr -subj "/CN=api.elevenlabs.io" 2>/dev/null
printf 'subjectAltName=DNS:api.elevenlabs.io,DNS:generativelanguage.googleapis.com\nextendedKeyUsage=serverAuth\n' > ext
openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 30 -extfile ext -out leaf.pem 2>/dev/null
sudo security authorizationdb write com.apple.trust-settings.admin allow
sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain ca.pem
echo "127.0.0.1 api.elevenlabs.io generativelanguage.googleapis.com" | sudo tee -a /etc/hosts
cd - >/dev/null
sudo python3 e2e/mock.py > /tmp/e2e/mock.log 2>&1 &
sleep 1; curl -sS -I https://api.elevenlabs.io/ | head -1

# Permissions and keys
sys="/Library/Application Support/com.apple.TCC/TCC.db"; usr="$HOME/Library/Application Support/com.apple.TCC/TCC.db"
sudo sqlite3 "$sys" "INSERT OR REPLACE INTO access (service,client,client_type,auth_value,auth_reason,auth_version,indirect_object_identifier) VALUES ('kTCCServiceAccessibility','com.outloud.app',0,2,4,1,'UNUSED');"
sqlite3 "$usr" "INSERT OR REPLACE INTO access (service,client,client_type,auth_value,auth_reason,auth_version,indirect_object_identifier) VALUES ('kTCCServiceMicrophone','com.outloud.app',0,2,4,1,'UNUSED');"
defaults write com.apple.HIToolbox AppleFnUsageType -int 0

key() { osascript -e "tell application \"System Events\" to $1"; }
open "$app"; sleep 4
key 'keystroke "," using command down'; sleep 2
printf fake-e | pbcopy; key 'keystroke "v" using command down'; sleep 0.5
key 'key code 48'; sleep 0.5
printf fake-g | pbcopy; key 'keystroke "v" using command down'; sleep 0.5
shot settings-typed
key 'key code 36'; sleep 1; shot settings
security find-generic-password -s com.outloud.app -a "ElevenLabs API key" | grep acct
security find-generic-password -s com.outloud.app -a "Gemini API key" | grep acct
grep -rl fake-e "$HOME/Library/Preferences" "$HOME/Library/Application Support/Outloud"
touch /tmp/e2e/doc.txt; open -e /tmp/e2e/doc.txt
sleep 4; printf ORIGINAL | pbcopy
dictate() { say "hello this is a test of the dictation app" & sleep 0.3; /tmp/e2e/fn down; sleep ${1:-2}; [ -n "$2" ] && shot $2; /tmp/e2e/fn up; sleep 3; }
dictate 2 listening
dictate 2
/tmp/e2e/fn down; sleep 0.1; /tmp/e2e/fn up; sleep 1
shot textedit
key 'keystroke "s" using command down'; sleep 1
echo "TEXTEDIT: $(cat /tmp/e2e/doc.txt)"
echo "CLIPBOARD: $(pbpaste)"
echo "HISTORY:"; cat "$HOME/Library/Application Support/Outloud/history.jsonl"
echo "MOCK:"; cat /tmp/e2e/mock.log
/usr/bin/log show --last 2m --predicate 'subsystem == "com.outloud.app"' --info | tail -5
open "$app"; sleep 2; shot history
key 'keystroke "0" using command down'; sleep 2; shot history2
pgrep -x Outloud; ls ~/Library/Logs/DiagnosticReports | grep -i outloud
exit 0
