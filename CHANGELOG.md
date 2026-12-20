# Changelog

## 1.3.0 - 2026-12-20

- When port 80 serves the stock "Welcome to nginx!" page, the generated site
  now also redirects `http://` requests for its hostnames and LAN addresses to
  HTTPS, and `verify` checks the redirect.
- Automatic Raspberry Pi VNC setup now also starts only RealVNC on X11
  desktops (WayVNC used to be enabled there too), and disables the Raspberry
  Pi VNC service that does not match the desktop if it would compete for the
  port. Uninstall re-enables any service it disabled.
- Added a managed x11vnc backend (`fast-webvnc-x11vnc.service`) for X11
  desktops without Raspberry Pi VNC, such as Ubuntu on Xorg, DietPi, and
  Armbian.
- Automatic VNC setup no longer runs on headless systems (for example
  Raspberry Pi OS Lite), where it used to install RealVNC with nothing to
  share; the error now explains that a desktop is required.
- WayVNC hardening no longer creates root-owned config files in users' home
  directories, and keeps the owner and mode of the configs it edits.
- The websockify service now runs on 32-bit Raspberry Pi OS with a 64-bit
  kernel (the Pi 4 and Pi 5 default), where the syscall filter used to kill it.
- The Nginx site uses the `http2 on;` directive on Nginx 1.25.1 and newer
  (Debian 13 / Raspberry Pi OS Trixie) instead of the deprecated `listen ... http2`.

## 1.2.0 - 2026-11-07

- Added automatic WayVNC setup for logged-in labwc and Sway desktops.
- Automatically migrate conflicting X11 VNC backends to WayVNC on Wayland.
- Prevent RealVNC from starting alongside WayVNC on Wayland desktops.
- Added Wayland backend lifecycle and migration regression tests.
- Publish tagged builds as GitHub prereleases.

- Rewrote the README and help text for newcomers and added CONTRIBUTING.md.
- Added module header comments and explanatory comments throughout the source.

## 1.1.0 - 2026-05-24

- Added multi-user Basic Auth management actions.
- Hardened generated Nginx and systemd configurations.
- Added DNS-01, provided-certificate, and staging certificate modes.
- Added stronger verification checks and rollback service restart.
- Added CI, README, license, and repository hygiene files.
- Split installer development into sourced modules with a concat-at-release build.
