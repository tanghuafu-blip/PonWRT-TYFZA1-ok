PonWRT-TYFZA1-ok 补丁：加回 OpenVPN 界面 + ZeroTier 界面
==========================================================

这次只解决一件事：ok 仓库编出来的固件里，OpenVPN 和 ZeroTier 都没有 LuCI 界面。
另外一个副作用一起修掉了：光装 openvpn-openssl 没有 /etc/init.d/openvpn（没有启动项）。


一、为什么之前没有界面（两个原因，缺一不可）
--------------------------------------------

1) 上游 feed 里这些界面已经不存在了
   PonWRT 锁的 luci feed 是 openwrt/luci 的固定 commit，其 applications 目录里
   已经没有 luci-app-openvpn，也没有 luci-app-zerotier。
   所以 "CONFIG_PACKAGE_luci-app-openvpn=y" 这种写法在 defconfig 阶段会被直接丢弃，
   而且不报错 —— 这就是"以为选了，编出来却没有"的原因。

2) 老脚本里那段 git clone + sed 改 luci.mk 的做法本身是坏的
   原 apply-lucky-extra.sh 里用
       printf 'sed -i "s#^include \.\./\.\./luci\.mk#include $(TOPDIR)/feeds/luci/luci.mk#" ...'
   单引号格式串 + 双引号执行，$(TOPDIR) 在 shell 里被当成命令替换执行，展开成空，
   Makefile 变成 include /feeds/luci/luci.mk —— 这个包就编不出来了。
   而且拿整个 immortalwrt/luci 全仓 clone（几百 MB）只为拷一个应用，很慢。

3) 另外 ok 仓库的 workflow 有一步 git reset --hard FETCH_HEAD（换成上游最新 main），
   会把本仓库自己的 port/ 目录全部删掉，只恢复了 base-files。
   所以就算本地改好了 port/packages，CI 里也全被冲掉，等于没提交。


二、这次怎么改的
----------------

思路：不再在 CI 里联网 clone + sed，而是把这三个东西做成仓库内本地包
（port/packages/<包名>/），由 prepare_luci_feeds.sh 拷进 OpenWrt 源码树的 package/，
再让 tyfza1-compat.config 里对应的 CONFIG_PACKAGE_*=y 生效。
workflow 在 reset --hard 前把它们备份，reset 后合并回 port/packages/。

  port/packages/openvpn-legacy-init/   补 /etc/init.d/openvpn、/etc/config/openvpn、
                                       /lib/functions/openvpn.sh
                                       （上游 openvpn 2.7.x 已把这三个文件删了，
                                        不补就永远没有启动项，也没有 UCI 实例）
  port/packages/luci-app-openvpn/      OpenVPN 的 Lua 界面（服务→OpenVPN 菜单）
                                       依赖 luci-compat，本仓库 compat 里已 =y
  port/packages/luci-app-zerotier/     ZeroTier 的 JS 界面（VPN→ZeroTier 菜单）

共同点：两个界面的 Makefile 都改了 include 路径
    include ../../luci.mk   →   include $(TOPDIR)/feeds/luci/luci.mk
放在 package/ 下的包必须这样写，写 ../../luci.mk 会找不到（这也是之前编不过的直接原因）。


三、要覆盖的文件（目录结构保持原样）
------------------------------------

  apply-lucky-extra.sh                              ← 替换（v12）
  .github/workflows/build-firmware-self.yml         ← 替换
  port/packages/openvpn-legacy-init/                ← 新增（整个目录）
  port/packages/luci-app-openvpn/                   ← 新增（整个目录）
  port/packages/luci-app-zerotier/                  ← 新增（整个目录）

可以顺手删掉（已经在这次流水线里不生效了，留着只会误导）：
  port/configs/plugins.conf
  port/scripts/apply-plugins.sh
  port/scripts/build.sh          ← 如果你之前覆盖过
  port/scripts/sync-overlay.sh   ← 如果你之前覆盖过
  注意：port/overlay/target/linux/rtl9617c/base-files/ 千万别删，workflow 要用它。


四、apply-lucky-extra.sh（v13）改了什么
---------------------------------------

  * 新增 LOCAL_APPS 变量：openvpn-legacy-init luci-app-openvpn luci-app-zerotier
  * PKGS 里加上这三个包（写进 tyfza1-compat.config 的 =y 列表）
  * 删掉 EXT_APPS 的 git clone + sed 分支，换成
        for app in $LOCAL_APPS; do
            rm -rf "$TREE/package/$app"
            cp -a "$P/port/packages/$app" "$TREE/package/$app"
        done
    并检查 Makefile 是否用了 feeds/luci/luci.mk、缺包直接 ::error:: 退出
  * 删掉 SOFT_PKGS 往 .config 直接 echo 的做法（那个不校验包是否存在，
    就是"选了没编进去"的第二个来源），全部改成走 compat 的 =y
  * v13 新增"自愈"：开头检查 port/packages/<包>/Makefile 在不在，
    不在就从 GITHUB_SHA（触发本次构建的提交）里
        git checkout "$GITHUB_SHA" -- port/packages
    把已提交的本地包捞回工作树。这样即使 workflow 还是旧的（没做 keep-pkgs 备份），
    也不会再出现 "缺少本地包 .../port/packages/openvpn-legacy-init/Makefile" 而中断。
  * lucky 的 =m、+lucky 依赖剥离、菜单 uci 门控剥离、LUCKY_FILES 骨架预置，全部原样保留
  * 仍然是幂等：连跑两次，三个文件字节不变

  它仍然只改这三个文件：
      configs/feeds.conf
      port/configs/tyfza1-compat.config
      scripts/prepare_luci_feeds.sh


五、workflow 改了什么（可选，但推荐一起换）
-------------------------------------------

在 verify 和 build 两个 job 的"拉上游最新 main 并打补丁"步骤里：

  reset 之前：
      cp -a port/packages/. "$RUNNER_TEMP/keep-pkgs/"
  reset 之后：
      cp -a "$RUNNER_TEMP/keep-pkgs/." port/packages/
      （加法合并，上游自带的 luci-app-tyfza1-pon / tyfza1-pon-control /
        tyfza1-storage 不会被覆盖）

  并且 reset 后立刻校验三个本地包的 Makefile 是否都在，缺了直接 ::error:: 失败，
  不会再出现"默默编完、固件里没有"的情况。

静态检查列表追加了三项：
      openvpn-legacy-init  luci-app-openvpn  luci-app-zerotier
另外增加了两个检查：
      luci-app-*/Makefile 必须 include $(TOPDIR)/feeds/luci/luci.mk
      openvpn-legacy-init 必须有 files/openvpn.init、files/openvpn.config、
      files/lib/functions/openvpn.sh，且 Makefile 里确实把前两个装到
      /etc/init.d/openvpn、/etc/config/openvpn
      （注意：files/ 里放的是源文件名，不是安装后的 /etc/init.d/... 路径）

  不换 workflow 也能跑：v13 的脚本会自己从 GITHUB_SHA 把 port/packages 捞回来。
  换了 workflow 只是多一层保险（reset 前后显式备份/恢复 + 立刻失败），建议一起换。

  怎么判断有没有换成功：仓库里 .github/workflows/build-firmware-self.yml
  原版是 24997 字节，换过的这版是 28160 字节。


六、编完怎么验（不用等固件开机）
--------------------------------

Actions 的日志里搜这几行：
  本地包已备份：3 个 Makefile            ← 换了 workflow 才有
  已从 <sha> 恢复 port/packages           ← 没换 workflow 时由 v13 脚本自己恢复
  预置核心脚本骨架：4/4

固件起来以后：
  /etc/init.d/openvpn                      ← 必须存在，且 /etc/init.d/openvpn enabled
  /etc/config/openvpn                      ← 必须有（UCI 实例）
  ls /www/luci-static/resources/view/zerotier/   ← config.js interface.js
  ls /usr/lib/lua/luci/controller/ | grep openvpn
  opkg list-installed | grep -E 'luci-app-(openvpn|zerotier)|openvpn-legacy-init'
  浏览器：更多→服务→OpenVPN；VPN→ZeroTier
  （ZeroTier 菜单是 depends.uci:zerotier 门控的，/etc/config/zerotier 存在才显示；
    zerotier 守护包本来就 =y，所以这个条件满足）


七、注意事项
------------

  * ZeroTier 界面用到 /sbin/ifconfig，BusyBox 版就有，不用另装。
  * OpenVPN 界面是 Lua/CBI 老式页面，必须 luci-compat + uc i-mod-lua；
    本仓库 compat 里已经是 =y，不用动。
  * 两个界面都是 LUCI_PKGARCH:=all（纯脚本，与架构无关），不会拖慢编译。
  * 固件体积增量很小（几十 KB 脚本 + 翻译），不影响之前压到 30–34MB 的目标。
  * lucky 的 =m 依旧只写 .config，不写 compat —— 这是 embed_kmods.sh 会
    把 =m 的 apk 预置进固件的坑，这次没动它。


八、怎么落地（解压后覆盖到仓库根，再提交）
------------------------------------------

  cd 到 PonWRT-TYFZA1-ok 仓库根目录，把压缩包里的东西按原路径覆盖进去：

      apply-lucky-extra.sh
      .github/workflows/build-firmware-self.yml
      port/packages/openvpn-legacy-init/
      port/packages/luci-app-openvpn/
      port/packages/luci-app-zerotier/

  然后：

      git add -A
      git commit -m "feat: bundle luci-app-openvpn + luci-app-zerotier + openvpn legacy init"
      git push

  注意：
    * apply-lucky-extra.sh 必须是 LF 换行 + 可执行权限（GitHub 上跑的是 sh，
      CRLF 会让 shebang 和 heredoc 出问题）。压缩包里已经是 LF/UTF-8 无 BOM。
    * 三个包目录要整个提交，包括 files/ 和 htdocs/，CI 是把 port/packages
      整目录备份再恢复的。
    * 如果仓库里还留着下面的旧文件，删掉即可（本次流程不再用它们）：
          port/configs/plugins.conf
          port/scripts/apply-plugins.sh
          port/scripts/build.sh
          port/scripts/sync-overlay.sh
      但 port/overlay/target/linux/rtl9617c/base-files/ 必须保留。


九、一个已知的小现象（不影响使用）
----------------------------------

  上游 openvpn 2.7.x 自带 /etc/uci-defaults/60_openvpn_migrate.sh，首次开机
  会把旧版风格的 /etc/config/openvpn 迁到 netifd 的 proto openvpn。
  我们给的是空配置（没有 config openvpn 段），正常情况下它什么都不做。
  万一首次开机后发现 /etc/config/openvpn 不见了，就是它搬走了 —— 在 OpenVPN
  页面里新建一个实例保存一次即可重建，服务项也一起恢复。

