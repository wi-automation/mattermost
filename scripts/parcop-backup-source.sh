#!/usr/bin/env bash
# Run on Parcop with sudo. Exposes uploads read-only until Ctrl+C.
set -euo pipefail
umask 077

if [[ $EUID -ne 0 || ${SUDO_USER:-} != davide ]]; then
    echo 'Run this on Parcop as davide using sudo bash.' >&2
    exit 1
fi

for program in rsync setsid openssl id mktemp; do
    command -v "$program" >/dev/null
done
test -d /opt/mattermost/data
source_uid=$(id -u mattermost)
source_gid=$(id -g mattermost)
access_uid=$(id -u davide)
access_gid=$(id -g davide)
runtime_dir=''
access_dir=''
daemon_pid=''

cleanup() {
    local result=$?
    trap - EXIT HUP INT TERM
    if [[ -n $daemon_pid ]]; then
        # Stop the daemon and any transfer children in its process group.
        kill -TERM -- "-$daemon_pid" 2>/dev/null || true
        wait "$daemon_pid" 2>/dev/null || true
    fi
    if [[ -n $access_dir ]]; then
        rm -f -- "$access_dir/password"
        rmdir -- "$access_dir" || true
    fi
    if [[ -n $runtime_dir ]]; then
        rm -f -- "$runtime_dir/rsyncd.conf" "$runtime_dir/secrets" \
            "$runtime_dir/rsync.pid" "$runtime_dir/rsync.lock" \
            "$runtime_dir/rsync.log"
        rmdir -- "$runtime_dir" || true
    fi
    echo 'Temporary backup source stopped and credentials removed.'
    exit "$result"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

runtime_dir=$(mktemp -d /run/parcop-backup.XXXXXX)
access_dir=$(mktemp -d /tmp/parcop-backup-access.XXXXXX)
# Keep directory ownership with root so its contents cannot be replaced.
chown "root:$access_gid" "$access_dir"
chmod 710 "$access_dir"
token=$(openssl rand -hex 32)
printf 'parcop-backup:%s\n' "$token" > "$runtime_dir/secrets"
printf '%s\n' "$token" > "$access_dir/password"
unset token
chown "$access_uid:$access_gid" "$access_dir/password"
chmod 400 "$access_dir/password"

cat > "$runtime_dir/rsyncd.conf" <<EOF
address = 127.0.0.1
port = 8873
pid file = $runtime_dir/rsync.pid
lock file = $runtime_dir/rsync.lock
log file = $runtime_dir/rsync.log

[uploads]
path = /opt/mattermost/data
uid = $source_uid
gid = $source_gid
use chroot = yes
read only = yes
list = no
max connections = 1
hosts allow = 127.0.0.1
hosts deny = *
auth users = parcop-backup
secrets file = $runtime_dir/secrets
strict modes = yes
refuse options = remove-source-files
EOF

# A separate process group allows cleanup to stop active transfers too.
setsid rsync --daemon --no-detach --config="$runtime_dir/rsyncd.conf" &
daemon_pid=$!
sleep 1
if ! kill -0 "$daemon_pid" 2>/dev/null; then
    cat "$runtime_dir/rsync.log" >&2
    exit 1
fi

printf 'Backup source ready: 127.0.0.1:8873, module uploads (read-only)\n'
printf 'Credential file for SSH retrieval: %s/password\n' "$access_dir"
printf 'Keep this terminal open. Press Ctrl+C to stop and clean up.\n'
wait "$daemon_pid"
