#!/bin/bash
# AutoBuild Module by Hyy2001 <https://github.com/Hyy2001X/AutoBuild-Actions-BETA>
# AutoBuild DiyScript

Firmware_Diy_Core() {

	# 请在该函数内按需修改变量设置, 使用 case 语句控制不同预设变量的设置
	
	# 可用预设变量
	# ${OP_AUTHOR}			OpenWrt 源码作者
	# ${OP_REPO}			OpenWrt 仓库名称
	# ${OP_BRANCH}			OpenWrt 源码分支
	# ${CONFIG_FILE}		配置文件
	
	Author=AUTO
	# 作者名称, AUTO: [自动识别]
	
	Author_URL=AUTO
	# 自定义作者网站或域名, AUTO: [自动识别]
	
	Default_Flag=AUTO
	# 固件标签 (名称后缀), 适用不同配置文件, AUTO: [自动识别]
	
	Default_IP="192.168.123.1"
	# 固件 IP 地址
	
	Default_Title="Powered by AutoBuild-Actions"
	# 固件终端首页显示的额外信息
	
	Short_Fw_Date=true
	# 简短的固件日期, true: [20210601]; false: [202106012359]
	
	x86_Full_Images=false
	# 额外上传已检测到的 x86 虚拟磁盘镜像, true: [上传]; false: [不上传]
	
	Fw_MFormat=AUTO
	# 自定义固件格式, AUTO: [自动识别]
	
	Regex_Skip="packages|buildinfo|sha256sums|manifest|kernel|rootfs|factory|itb|profile|ext4|json"
	# 输出固件时丢弃包含该内容的固件/文件
	
	AutoBuild_Features=true
	# 添加 AutoBuild 固件特性, true: [开启]; false: [关闭]
	
	AutoBuild_Features_Patch=false
	AutoBuild_Features_Kconfig=false
}

Firmware_Diy() {

	# 请在该函数内定制固件

	# 可用预设变量, 其他可用变量请参考运行日志
	# ${OP_AUTHOR}			OpenWrt 源码作者
	# ${OP_REPO}			OpenWrt 仓库名称
	# ${OP_BRANCH}			OpenWrt 源码分支
	# ${TARGET_PROFILE}		设备名称
	# ${TARGET_BOARD}		设备架构
	# ${TARGET_FLAG}		固件名称后缀
	# ${CONFIG_FILE}		配置文件

	# ${CustomFiles}		仓库中的 /CustomFiles 绝对路径
	# ${Scripts}			仓库中的 /Scripts 绝对路径

	# ${WORK}				OpenWrt 源码目录
	# ${FEEDS_CONF}			OpenWrt 源码目录下的 feeds.conf.default 文件
	# ${FEEDS_LUCI}			OpenWrt 源码目录下的 package/feeds/luci 目录
	# ${FEEDS_PKG}			OpenWrt 源码目录下的 package/feeds/packages 目录
	# ${BASE_FILES}			OpenWrt 源码目录下的 package/base-files/files 目录

	# AddPackage <package_path> <git_user> <git_repo> <git_branch>
	# ClashDL <platform> <core_type> [dev/tun/meta]
	# ReleaseDL <release_url> <file> <target_path>
	# Copy <cp_from> <cp_to > <rename>
	# merge_package <git_branch> <git_repo_url> <package_path> <target_path>..
 
	AddPackage other UnblockNeteaseMusic luci-app-unblockneteasemusic master
	AddPackage passwall Openwrt-Passwall openwrt-passwall main
	AddPackage passwall2 Openwrt-Passwall openwrt-passwall2 main
	PW2_SUB_LUA="package/passwall2/openwrt-passwall2/luci-app-passwall2/root/usr/share/passwall2/subscribe.lua"
	if [ -f "${PW2_SUB_LUA}" ] && ! grep -q "result\.hysteria2_hop_interval" "${PW2_SUB_LUA}"; then
		python3 - "${PW2_SUB_LUA}" << 'PYEOF'
import re, sys
path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

pattern = re.compile(r'^([ \t]*)result\.hysteria2_hop = params\.mport[ \t]*$', re.M)
matches = pattern.findall(text)
if len(matches) == 1:
    indent = matches[0]
    text = pattern.sub(
        f'{indent}result.hysteria2_hop = params.mport\n'
        f'{indent}result.hysteria2_hop_interval = params.hopinterval or params["hop-interval"] or params.hop_interval',
        text,
        count=1,
    )
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)
    print(f"Patched {path} to parse hysteria2_hop_interval")
else:
    print(f"WARNING: expected 1 hysteria2_hop anchor in {path}, found {len(matches)}; skipping patch")
PYEOF
	fi
	AddPackage passwall-depends Openwrt-Passwall openwrt-passwall-packages main
	AddPackage lucky gdy666 luci-app-lucky main
	LUCKY_VER=$(curl -fsSL https://release.66666.host/ | grep -oE 'href="\./v3\.[0-9]+\.[0-9]+/"' | sed -E 's|.*v([0-9.]+)/"|\1|' | sort -V | tail -n 1)
	if [ -n "${LUCKY_VER}" ]; then
		sed -i "s/^PKG_VERSION:=.*/PKG_VERSION:=${LUCKY_VER}/" package/lucky/luci-app-lucky/lucky/Makefile
		sed -i 's|^PKG_SOURCE:=.*|PKG_SOURCE:=lucky_$(PKG_VERSION)_Linux_$(LUCKY_ARCH)_wanji.tar.gz|' package/lucky/luci-app-lucky/lucky/Makefile
		sed -i 's|^PKG_SOURCE_URL:=.*|PKG_SOURCE_URL:=https://release.66666.host/v$(PKG_VERSION)/$(PKG_VERSION)_wanji|' package/lucky/luci-app-lucky/lucky/Makefile
	fi
	AddPackage other WROIATE luci-app-socat main
	if [ -f "${CustomFiles}/Depends/autoupdate" ] && [ -d "package/other/AutoBuild-Packages/autoupdate/files/bin" ]; then
		cp -f "${CustomFiles}/Depends/autoupdate" package/other/AutoBuild-Packages/autoupdate/files/bin/autoupdate
		chmod +x package/other/AutoBuild-Packages/autoupdate/files/bin/autoupdate
	fi
	
	case "${OP_AUTHOR}/${OP_REPO}:${OP_BRANCH}" in
	coolsnowwolf/lede:master)
		cat >> ${Version_File} <<EOF
sed -i '/check_signature/d' /etc/opkg.conf
if [ -z "\$(grep "REDIRECT --to-ports 53" /etc/firewall.user 2> /dev/null)" ]
then
	echo '# iptables -t nat -A PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 53' >> /etc/firewall.user
	echo '# iptables -t nat -A PREROUTING -p tcp --dport 53 -j REDIRECT --to-ports 53' >> /etc/firewall.user
	echo '# [ -n "\$(command -v ip6tables)" ] && ip6tables -t nat -A PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 53' >> /etc/firewall.user
	echo '# [ -n "\$(command -v ip6tables)" ] && ip6tables -t nat -A PREROUTING -p tcp --dport 53 -j REDIRECT --to-ports 53' >> /etc/firewall.user
	echo 'iptables -t mangle -A PREROUTING -i pppoe -p icmp --icmp-type destination-unreachable -j DROP' >> /etc/firewall.user
	echo 'iptables -t mangle -A PREROUTING -i pppoe -p tcp -m tcp --tcp-flags ACK,RST RST -j DROP' >> /etc/firewall.user
	echo 'iptables -t mangle -A PREROUTING -i pppoe -p tcp -m tcp --tcp-flags PSH,FIN PSH,FIN -j DROP' >> /etc/firewall.user
	echo '[ -n "\$(command -v ip6tables)" ] && ip6tables -t mangle -A PREROUTING -i pppoe -p tcp -m tcp --tcp-flags PSH,FIN PSH,FIN -j DROP' >> /etc/firewall.user
	echo '[ -n "\$(command -v ip6tables)" ] && ip6tables -t mangle -A PREROUTING -i pppoe -p ipv6-icmp --icmpv6-type destination-unreachable -j DROP' >> /etc/firewall.user
	echo '[ -n "\$(command -v ip6tables)" ] && ip6tables -t mangle -A PREROUTING -i pppoe -p tcp -m tcp --tcp-flags ACK,RST RST -j DROP' >> /etc/firewall.user
fi
exit 0
EOF
		# sed -i "s?/bin/login?/usr/libexec/login.sh?g" ${FEEDS_PKG}/ttyd/files/ttyd.config
		# sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile
		# sed -i '/uci commit luci/i\uci set luci.main.mediaurlbase="/luci-static/argon-mod"' $(PKG_Finder d package default-settings)/files/zzz-default-settings
		#sed -i "s?openwrt-23.05?master?g" ${FEEDS_CONF}
		git reset --hard 1627fd2c745e496134834a8fb8145ba0aa458ae9
		
		rm -r ${FEEDS_LUCI}/luci-theme-argon*
		AddPackage other vernesong OpenClash dev
		AddPackage other jerrykuku luci-app-argon-config master
		AddPackage other sbwml luci-app-mosdns v5-lua
		AddPackage themes jerrykuku luci-theme-argon 18.06
		AddPackage themes thinktip luci-theme-neobird main
		AddPackage msd_lite ximiTech luci-app-msd_lite main
		AddPackage msd_lite ximiTech msd_lite main
		AddPackage iptvhelper riverscn openwrt-iptvhelper master
		rm -r ${FEEDS_PKG}/mosdns
		rm -r ${FEEDS_LUCI}/luci-app-mosdns
		rm -r ${FEEDS_PKG}/curl
		rm -r ${FEEDS_PKG}/msd_lite
		Copy ${CustomFiles}/curl ${FEEDS_PKG}
		
		case "${TARGET_BOARD}" in
		ramips)
			sed -i "/DEVICE_COMPAT_VERSION := 1.1/d" target/linux/ramips/image/mt7621.mk
			Copy ${CustomFiles}/Depends/automount $(PKG_Finder d "package" automount)/files 15-automount
		;;
		esac

		case "${CONFIG_FILE}" in
		d-team_newifi-d2-Clash | xiaoyu_xy-c5-Clash)
			ClashDL mipsle-hardfloat tun
		;;
		esac
			
		case "${TARGET_PROFILE}" in
		d-team_newifi-d2)
			Copy ${CustomFiles}/${TARGET_PROFILE}_system ${BASE_FILES}/etc/config system
		;;
		xiaomi_redmi-router-ax6s)
			AddPackage passwall-depends Openwrt-Passwall openwrt-passwall-packages main
			AddPackage passwall-luci Openwrt-Passwall openwrt-passwall main
		;;
		esac
	;;
	immortalwrt/immortalwrt*)
		case "${TARGET_PROFILE}" in
		x86_64)
			sed -i -- 's:/bin/ash:'/bin/bash':g' ${BASE_FILES}/etc/passwd
			case "${CONFIG_FILE}" in
			x86_64)
				AddPackage qosmate hudra0 qosmate main
				AddPackage qosmate hudra0 luci-app-qosmate main
				
				AddPackage bandix timsaya luci-app-bandix main
				AddPackage bandix timsaya openwrt-bandix main

				AddPackage fakehttp yingziwu luci-app-fakehttp main
				AddPackage fakehttp yingziwu openwrt-fakehttp main
				
				AddPackage passwall Openwrt-Passwall openwrt-passwall main
			    AddPackage passwall Openwrt-Passwall openwrt-passwall-packages main
				
				git clone https://github.com/immortalwrt/packages /tmp/packages
				git clone https://github.com/immortalwrt/luci /tmp/luci
				#git clone https://github.com/QiuSimons/luci-app-daed package/dae
				rm -rf feeds/packages/net/daed
				rm -rf feeds/luci/applications/luci-app-daed
				cp -a /tmp/packages/net/daed feeds/packages/net/daed
				cp -a /tmp/luci/applications/luci-app-daed feeds/luci/applications/luci-app-daed
				#cd package/dae
				#git checkout e7040afc92a3bff4b9e4fca381e7e14a7be1b75e
				#cd -
				rm -rf feeds/packages/net/mosdns
				rm -rf feeds/packages/net/v2ray-geodata
				AddPackage other sbwml luci-app-mosdns v5

				# 根据https://github.com/Openwrt-Passwall/openwrt-passwall2/issues/722#issuecomment-2560962548
				# 添加此命令解决passwall冲突
				rm -rf feeds/packages/net/{chinadns*,hysteria,geoview,trojan*,xray*,v2ray*,sing*}
    rm -rf ${FEEDS_PKG}/net/{xray-core,v2ray-geodata,sing-box,chinadns-ng,dns2socks,hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-libev,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,trojan-plus,tuic-client,v2ray-plugin,xray-plugin,geoview,shadow-tls}
				#rm -rf ${WORK}/feeds/luci/applications/luci-app-passwall/
				#rm -rf ${FEEDS_LUCI}/luci-app-passwall

				# 解决rust报错https://github.com/immortalwrt/packages/issues/1607#issuecomment-2926678927
				sed -i 's/--set=llvm\.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/' ${WORK}/feeds/packages/lang/rust/Makefile
				
				sed -i 's/^local excluded_domain = {.*/local excluded_domain = {}/' package/passwall/openwrt-passwall/luci-app-passwall/root/usr/share/passwall/rule_update.lua
				
				rm -r ${FEEDS_LUCI}/luci-app-passwall
				rm -rf ${FEEDS_PKG}/{xray-core,v2ray-geodata,sing-box,chinadns-ng,dns2socks,hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-libev,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,trojan-plus,tuic-client,v2ray-plugin,xray-plugin,geoview,shadow-tls}

				Copy ${CustomFiles}/speedtest ${BASE_FILES}/usr/bin
				chmod +x ${BASE_FILES}/usr/bin/speedtest

				# 在编译 tailscale 时一并编译并安装 derper 到 /usr/sbin/derper（跟随 tailscale 版本）
				if [ -f "feeds/packages/net/tailscale/Makefile" ] && ! grep -q 'GO_PKG_BUILD_BIN_DIR)/derper' feeds/packages/net/tailscale/Makefile; then
					python3 - feeds/packages/net/tailscale/Makefile << 'PYEOF'
import sys
path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

install_old = "\t$(INSTALL_BIN) $(GO_PKG_BUILD_BIN_DIR)/tailscaled $(1)/usr/sbin\n"
install_new = (
    "\t$(INSTALL_BIN) $(GO_PKG_BUILD_BIN_DIR)/tailscaled $(1)/usr/sbin\n"
    "\t$(INSTALL_BIN) $(GO_PKG_BUILD_BIN_DIR)/derper $(1)/usr/sbin\n"
)
eval_old = "$(eval $(call BuildPackage,tailscale))"
compile_block = (
    "define Build/Compile\n"
    "\t$(call GoPackage/Build/Compile)\n"
    "\tcd $(PKG_BUILD_DIR) && \\\n"
    "\t\t$(GO_PKG_VARS) \\\n"
    "\t\tgo build -v -buildvcs=false -trimpath \\\n"
    "\t\t-ldflags \"$(GO_PKG_CUSTOM_LDFLAGS) $(GO_PKG_DEFAULT_LDFLAGS)\" \\\n"
    "\t\t-o $(GO_PKG_BUILD_BIN_DIR)/derper ./cmd/derper\n"
    "endef\n\n"
)

if install_old not in text or eval_old not in text:
    raise SystemExit("tailscale Makefile format changed, cannot patch derper build")

text = text.replace(install_old, install_new, 1)
text = text.replace(eval_old, compile_block + eval_old, 1)
with open(path, 'w', encoding='utf-8') as f:
    f.write(text)
print("Patched feeds/packages/net/tailscale/Makefile to build and install derper")
PYEOF
				fi
			;;
			esac
		;;
		esac
	;;
	padavanonly/immortalwrtARM*)
		case "${TARGET_PROFILE}" in
		xiaomi_redmi-router-ax6s)
			:
		;;
		esac
	;;
	hanwckf/immortalwrt-mt798x*)
		case "${TARGET_PROFILE}" in
		cmcc_rax3000m | jcg_q30)
			AddPackage fakehttp yingziwu luci-app-fakehttp main
			AddPackage fakehttp yingziwu openwrt-fakehttp main
				
			rm -r ${FEEDS_LUCI}/luci-app-passwall
			rm -rf ${FEEDS_PKG}/{xray-core,v2ray-geodata,sing-box,chinadns-ng,dns2socks,hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-libev,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,trojan-plus,tuic-client,v2ray-plugin,xray-plugin,geoview,shadow-tls}

			AddPackage passwall Openwrt-Passwall openwrt-passwall main
			AddPackage passwall Openwrt-Passwall openwrt-passwall-packages main
			sed -i 's/^local excluded_domain = {.*/local excluded_domain = {}/' package/passwall/openwrt-passwall/luci-app-passwall/root/usr/share/passwall/rule_update.lua
				
			patch < ${CustomFiles}/mt7981/0001-Add-iptables-socket.patch -p1 -d ${WORK}

			rm -rf ${WORK}/package/network/services/dnsmasq
			Copy ${CustomFiles}/dnsmasq ${WORK}/package/network/services

			find ${WORK}/package/ | grep Makefile | grep mosdns | xargs rm -f
			
			rm -rf feeds/packages/lang/golang
			git clone https://github.com/sbwml/packages_lang_golang -b 25.x feeds/packages/lang/golang
				
			AddPackage other sbwml luci-app-mosdns v5
		;;
		esac
	;;
	esac
	case "${TARGET_PROFILE}" in
	x86_64)
		Copy ${CustomFiles}/Depends/cpuset ${BASE_FILES}/bin
		mkdir -p ${BASE_FILES}/bin
		wget --quiet --no-check-certificate --tries 5 --timeout 20 \
			https://github.com/nxtrace/NTrace-core/releases/latest/download/nexttrace_linux_amd64 \
			-O ${BASE_FILES}/bin/nexttrace
		chmod +x ${BASE_FILES}/bin/nexttrace

		wstunnel_version="9.2.3"
		
		wget --quiet --no-check-certificate -P /tmp \
			https://github.com/erebe/wstunnel/releases/download/v${wstunnel_version}/wstunnel_${wstunnel_version}_linux_amd64.tar.gz

		tar -xvzf /tmp/wstunnel_${wstunnel_version}_linux_amd64.tar.gz -C /tmp

		Copy /tmp/wstunnel ${BASE_FILES}/usr/bin

		chmod +x ${BASE_FILES}/usr/bin/wstunnel

		# ReleaseDL https://api.github.com/repos/Loyalsoldier/v2ray-rules-dat/releases/latest geosite.dat ${BASE_FILES}/usr/v2ray
		# ReleaseDL https://api.github.com/repos/Loyalsoldier/v2ray-rules-dat/releases/latest geoip.dat ${BASE_FILES}/usr/v2ray
	;;
	esac
}
