#!/usr/bin/env bash
# Part 2: remaining tools + virtualisation. Each package installs independently; Ctrl+C skips nothing already done.
# Run: sudo bash ~/system-setup-part2.sh            (everything)
#      sudo bash ~/system-setup-part2.sh light      (skip ghidra + KVM stack, the slow ones)
set -u; export DEBIAN_FRONTEND=noninteractive
USER_NAME="${SUDO_USER:-saber}"; MODE="${1:-all}"
ok=(); bad=()
inst(){ for p in "$@"; do
  printf '\n\033[1;36m== %s\033[0m\n' "$p"
  if apt-get install -y --no-install-recommends "$p"; then ok+=("$p"); else bad+=("$p"); fi
done; }

inst feroxbuster nuclei netexec bloodhound payloadsallthethings
if [ "$MODE" != light ]; then
  inst ghidra
  inst qemu-system-x86 libvirt-daemon-system libvirt-clients virt-manager
fi
inst timeshift
if getent group libvirt >/dev/null; then
  systemctl enable --now libvirtd 2>/dev/null; usermod -aG libvirt,kvm "$USER_NAME"
fi
apt-get clean          # reclaim ~3.8 GB of cached .debs

printf '\n\033[1;32mInstalled:\033[0m %s\n' "${ok[*]:-none}"
[ ${#bad[@]} -gt 0 ] && printf '\033[1;31mFailed:\033[0m %s\n' "${bad[*]}"
ss -tulnH | awk '{print $1,$5}' | sort -u
echo "Log out/in for libvirt+kvm groups."
