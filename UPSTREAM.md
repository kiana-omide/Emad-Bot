# Upstream dependency and attribution

This repository is a deployment wrapper for the official PasarguardBot container image:

- Source: https://github.com/AmirKenzo/PasarguardBot
- Image: `ghcr.io/amirkenzo/pasarguardbot`
- The application code, Telegram bot, Mini App, admin UI, and upstream branding remain those of their upstream authors.

This wrapper does not repackage or claim ownership of the upstream bot. It adds Railway startup configuration, a small local Redis process, and persistent SQLite storage to simplify a personal deployment. Review the upstream repository and its current license/terms before deploying. Use it only for your own service and do not resell or rent the bot software or setup without the author's written permission.
