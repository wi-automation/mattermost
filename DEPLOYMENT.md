# Deployment baseline

Decision recorded on 2026-12-03: use **Mattermost 11.0.0** as the fixed
starting version for the deployment and migration work.

| Instance | Current deployment approach reported by the user |
| --- | --- |
| Parcop SRL | Executable installation with manually uploaded custom frontend assets |
| Vision CH | Containers |

Containers are the preferred deployment approach. Preserve the custom frontend
when preparing deployment artifacts.

The 11.0.0 baseline is the user's chosen starting point. This note does not
verify the running server versions or change either deployment. A later upgrade
target is a separate decision.
