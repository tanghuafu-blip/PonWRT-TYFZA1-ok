#
# Restore the ImmortalWrt-legacy OpenVPN layout that upstream OpenWrt removed.
#
# Upstream openvpn (packages feed >= 2.7.7) only installs /usr/sbin/openvpn,
# /lib/netifd/proto/openvpn.sh, /etc/hotplug.d/openvpn, /usr/libexec/openvpn-hotplug
# and /usr/share/openvpn/*.uc. It no longer ships /etc/init.d/openvpn,
# /etc/config/openvpn or /lib/functions/openvpn.sh, so installing
# openvpn-openssl alone leaves you with no service entry at all.
#
# This package puts those three files back, unchanged from ImmortalWrt, so
# uci instances, /etc/openvpn/*.conf autostart and luci-app-openvpn keep working.
#
# 纯文件包（没有源码要下载、要编译）：必须显式给出空的 Build/Prepare 和
# Build/Compile。否则 buildroot 默认的 Build/Compile 会执行
# `make -C $(PKG_BUILD_DIR)`，那个目录里没有 Makefile，直接报
# "No targets specified and no makefile found"，整个 make world 失败。
#
include $(TOPDIR)/rules.mk

PKG_NAME:=openvpn-legacy-init
PKG_VERSION:=1
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0
PKG_MAINTAINER:=TYFZA1 port <nobody@example.com>
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/openvpn-legacy-init
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=VPN
  TITLE:=Legacy procd init script and UCI config for OpenVPN
  URL:=https://openwrt.org/docs/guide-user/services/vpn/openvpn
  DEPENDS:=+openvpn
  PKGARCH:=all
endef

define Package/openvpn-legacy-init/description
 Restores /etc/init.d/openvpn, /etc/config/openvpn and /lib/functions/openvpn.sh
 for OpenWrt trees whose openvpn package no longer ships them.
endef

define Package/openvpn-legacy-init/conffiles
/etc/config/openvpn
endef

define Package/openvpn-legacy-init/install
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/openvpn.init $(1)/etc/init.d/openvpn
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/openvpn.config $(1)/etc/config/openvpn
	$(INSTALL_DIR) $(1)/lib/functions
	$(INSTALL_DATA) ./files/lib/functions/openvpn.sh $(1)/lib/functions/openvpn.sh
	$(INSTALL_DIR) $(1)/etc/openvpn
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

$(eval $(call BuildPackage,openvpn-legacy-init))
