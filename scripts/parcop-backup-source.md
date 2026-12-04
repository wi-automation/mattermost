# Temporary Parcop upload source

`parcop-backup-source.sh` prepares a source for a later rsync pull. Starting
it does not copy uploads, stop Mattermost, or create a database backup.

Run it on Parcop as `davide` using `sudo bash`. Enter the sudo password in
your terminal. Keep that terminal open until the transfer is finished;
Ctrl+C stops the endpoint and removes its temporary configuration and token.

The helper serves only `/opt/mattermost/data`, read-only, on
`127.0.0.1:8873`. Transfers run as `mattermost` inside a chroot of that
directory. Source-file removal requests are refused. No sudoers, firewall,
Mattermost service, or source-file permission changes are made.

A random rsync token is required in addition to the SSH connection. It is
never printed. The helper prints the path to a temporary credential file
that `davide` can retrieve over SSH. Do not paste that file's contents into
chat or commit it. The file contains an automatically generated token, not
the user's sudo password.

The next step is to retrieve that credential into the private local backup
directory and create an SSH tunnel from a local loopback port to Parcop's
`127.0.0.1:8873`. Verify authentication and perform a dry run before copying.
Do not expose the endpoint on a public interface. Remove the local token
after stopping the tunnel and source helper.

The helper has no automatic expiry: stop it when it is no longer needed.
Normal exit, Ctrl+C, termination, or hangup triggers cleanup. A forced kill
or abrupt machine failure may leave temporary files; inspect and remove
only the paths printed or created by that specific run.

An initial copy while Mattermost is running is migration preparation. It
is not a verified, consistent restore point alongside the database. Plan
the final file sync, database dump, configuration and custom-frontend
backup, and restore validation separately before changing production.

Reference: [rsync daemon configuration](https://download.samba.org/pub/rsync/rsyncd.conf.5).
