#!/usr/bin/env bash
# Run with: sudo bash ~/system-setup.sh   (review first; each step is independent)
set -u
export DEBIAN_FRONTEND=noninteractive
USER_NAME="${SUDO_USER:-saber}"
step(){ printf '\n\033[1;36m== %s\033[0m\n' "$*"; }

step "Packages: perf, crash dumps, shell tools"
apt-get update
apt-get install -y systemd-zram-generator systemd-coredump tlp tlp-rdw \
  fzf zoxide eza bat ripgrep fd-find swappy slurp

step "zram swap (compressed RAM, higher priority than disk swap)"
cat > /etc/systemd/zram-generator.conf <<'ZR'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
ZR
systemctl daemon-reload; systemctl start systemd-zram-setup@zram0.service || true

step "Power: tlp (replaces power-profiles-daemon)"
systemctl disable --now power-profiles-daemon 2>/dev/null || true
systemctl mask power-profiles-daemon 2>/dev/null || true
systemctl enable --now tlp

step "Trim boot: unused services"
systemctl disable --now zfs-zed zfs-mount zfs-share zfs-import-cache zfs-load-module zfs-volume-wait ModemManager apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
systemctl mask systemd-udev-settle 2>/dev/null || true

step "Firewall: deny incoming, allow outgoing"
apt-get install -y ufw
ufw default deny incoming; ufw default allow outgoing
ufw --force enable
systemctl enable --now ufw
# Need a listener (reverse shell, http.server)? e.g.:  sudo ufw allow from 10.0.0.0/8 to any port 4444 proto tcp

step "AppArmor + auditd"
apt-get install -y apparmor apparmor-utils auditd
systemctl enable --now apparmor auditd

step "Security tooling"
apt-get install -y seclists netexec feroxbuster nuclei ghidra bloodhound payloadsallthethings 2>&1 | tail -5

step "Virtualisation (KVM + libvirt) and snapshots"
apt-get install -y qemu-system-x86 libvirt-daemon-system libvirt-clients virt-manager timeshift
systemctl enable --now libvirtd
usermod -aG libvirt,kvm "$USER_NAME"

step "Report: listening sockets and failed units"
ss -tulnp | head -20
systemctl --failed --no-pager
echo; echo "Done. Re-login for group changes. zram: $(swapon --show --noheadings | wc -l) swap devices."
