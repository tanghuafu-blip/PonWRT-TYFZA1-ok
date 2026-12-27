#
# Copyright (C) 2008-2014 The LuCI Team <luci@lists.subsignal.org>
#
# This is free software, licensed under the Apache License, Version 2.0 .
#
# Vendored copy of applications/luci-app-openvpn from the ImmortalWrt-style
# luci tree (fxfall/luci @ f912581), because the upstream openwrt/luci feed
# that PonWRT pins no longer contains luci-app-openvpn (only luci-proto-openvpn).
# It is a Lua/CBI page and therefore needs luci-compat.
#
# The only change against upstream is the luci.mk include path: a package in
# package/<name>/ has to reference the installed feed copy at feeds/luci.
#

include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI Support for OpenVPN
LUCI_DEPENDS:=+luci-base +luci-compat +openvpn +openvpn-legacy-init
LUCI_PKGARCH:=all

PKG_LICENSE:=Apache-2.0
PKG_MAINTAINER:=Steven Barth <steven@midlink.org>, \
	Jo-Philipp Wich <jo@mein.io>

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
