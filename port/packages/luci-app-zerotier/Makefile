# SPDX-License-Identifier: GPL-3.0-only
#
# Copyright (C) 2022 ImmortalWrt.org

include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI for Zerotier
LUCI_DEPENDS:=+luci-base +zerotier
LUCI_PKGARCH:=all

# Vendored from immortalwrt/luci applications/luci-app-zerotier: the upstream
# luci feed that PonWRT pins no longer ships this app. A package living in
# package/<name>/ must include the installed feed copy of luci.mk.
include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature


