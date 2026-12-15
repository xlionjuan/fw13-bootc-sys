#!/bin/bash

set -ouex pipefail

RELEASE="$(rpm -E %fedora)"
RELEASE_PREV=$((RELEASE - 1))

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/39/x86_64/repoview/index.html&protocol=https&redirect=1

# https://github.com/blue-build/modules/blob/bc0cfd7381680dc8d4c60f551980c517abd7b71f/modules/rpm-ostree/rpm-ostree.sh#L16
echo "Creating multiple symlinks that didn't created in the image yet"
# Create symlink for /opt to /var/opt since it is not created in the image yet
#mkdir -p "/var/opt" && ln -s "/var/opt"  "/opt"

rm -rf /opt
install -d -m 755 -o root -g root /opt

#mkdir -p "/var/usrlocal" && ln -s "/var/usrlocal" "/usr/local"

# https://bootc-dev.github.io/bootc/filesystem.html
systemctl enable ostree-state-overlay@opt.service

cat /etc/dnf/repos.override.d/99-config_manager.repo

dnf5 reinstall -y dnf5

# Add my repo keyring (avoid api.github.com rate limits)
TAG=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/xlionjuan/xlion-repo-archive-keyring/releases/latest | xargs basename)
curl -fsSL "https://github.com/xlionjuan/xlion-repo-archive-keyring/releases/download/${TAG}/xlion-repo-archive-keyring-${TAG}-1.noarch.rpm" -o /tmp/xlion-keyring.rpm
rpm -Uvh --nosignature /tmp/xlion-keyring.rpm
rm -f /tmp/xlion-keyring.rpm

# Remove bunch of trash
dnf5 remove -y *rocm* nvidia-gpu-firmware atheros-firmware mt7xxx-firmware amd-gpu-firmware *hyperv-daemons*
# iBus
dnf5 remove -y\
  ibus \
  ibus-pinyin \
  ibus-table-chinese-cangjie \
  ibus-table-chinese-quick \

# Remove tuned-ppd to prevent GNOME touching tuned
# https://github.com/ublue-os/bluefin/issues/1824#issuecomment-2436177630
#dnf5 -y remove tuned-ppd

dnf5 copr enable -y imput/helium

# Add cloudflare-warp.repo to /etc/yum.repos.d/
curl -fsSL https://pkg.cloudflareclient.com/cloudflare-warp-ascii.repo | tee /etc/yum.repos.d/cloudflare-warp.repo

# Add xlion-rustdesk-rpm-repo.repo to /etc/yum.repos.d/
curl -fsSL https://xlionjuan.github.io/rustdesk-rpm-repo/nightly.repo | tee /etc/yum.repos.d/xlion-rustdesk-rpm-repo.repo

curl -fsSL https://xlionjuan.github.io/ntpd-rs-repos/rpm/xlion-ntpd-rs-repo.repo | tee /etc/yum.repos.d/xlion-ntpd-rs-repo.repo

#dnf config-manager addrepo --from-repofile=https://repository.mullvad.net/rpm/stable/mullvad.repo # mullvad-vpn

dnf5 config-manager enable terra

# Install
## Cloudflare SHIT
#dnf5 install -y https://pkg.cloudflareclient.com/rpm/x86_64/cloudflare-warp-2026.3.846.0.x86_64.rpm
# --nobest cloudflare-warp
dnf5 install -y git sequoia-sq ptyxis duperemove zerotier-one screen tuned tuned-ppd waydroid rustdesk ntpd-rs sudo-rs wireshark koji rclone gcm-core helium-bin zed s-tui virt-viewer

dnf5 install -y cloudflare-warp --releasever=$RELEASE_PREV

dnf copr enable -y scottames/ghostty
dnf install -y ghostty --disable-repo=terra
dnf install -y https://persistent.oaistatic.com/codex-app-prod/linux/rpm/latest/chatgpt.x86_64.rpm

# Make chsh back
#dnf5 reinstall -y util-linux

# intel-lpmd
# https://packages.fedoraproject.org/pkgs/intel-lpmd/intel-lpmd/

#dnf5 install -y https://kojipkgs.fedoraproject.org//packages/intel-lpmd/0.0.8/1.fc42/x86_64/intel-lpmd-0.0.8-1.fc42.x86_64.rpm

# sudo systemctl start intel_lpmd.service

#rpm-ostree install https://github.com/Open-Wine-Components/umu-launcher/releases/download/1.1.1/umu-launcher-1.1.1-1.20241004.12ebba1.fc40.noarch.rpm

#### Example for enabling a System Unit File

systemctl enable warp-svc.service
systemctl enable rustdesk.service
systemctl enable zerotier-one

## Use ntpd-rs to replace chronyd
systemctl mask chronyd
systemctl enable ntpd-rs

# CachyOS Kernel
#dnf5 -y remove kernel kernel-headers kernel-core kernel-modules kernel-modules-core kernel-modules-extra zram-generator-defaults

# Current
#dnf5 -y remove kernel kernel-core zram-generator-defaults --noautoremove

#rpm-ostree override remove kernel kernel-headers kernel-core kernel-modules kernel-modules-core kernel-modules-extra zram-generator-defaults
#dnf5 copr enable -y bieszczaders/kernel-cachyos-lto
dnf5 copr enable -y bieszczaders/kernel-cachyos-addons
#rpm-ostree install kernel-cachyos-lts-lto kernel-cachyos-lts-lto-devel-matched
#sudo rpm-ostree override remove kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra --install kernel-cachyos-lto

# dnf5 swap -y zram-generator-defaults cachyos-settings
dnf5 do -y --action=remove zram-generator-defaults systemd-oomd-defaults --action=install cachyos-settings


# DANGEROUS: REMOVE ME
dnf5 upgrade -y --exclude="*kernel*,*kmod*,akmod-*,*gamescope*,*lutris*,libdex,*cloudflare*,*pipewire*" --disablerepo=terra

# DANGEROUS: Replacing kernel
# dnf5 remove -y kernel kernel-modules-akmods kernel-common
# dnf5 distro-sync -y kernel kernel* --allowerasing
