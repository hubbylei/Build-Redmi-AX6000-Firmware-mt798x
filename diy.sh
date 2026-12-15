#!/bin/bash

rm -rf feeds/packages/lang/golang
git clone --filter=blob:none --depth 1 --single-branch https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang
git clone --filter=blob:none --depth 1 --single-branch https://github.com/pymumu/openwrt-smartdns -b master package/custom/smartdns
git clone --filter=blob:none --depth 1 --single-branch https://github.com/pymumu/luci-app-smartdns -b master package/custom/luci-app-smartdns
git clone --filter=blob:none --depth 1 --single-branch https://github.com/Openwrt-Passwall/openwrt-passwall -b main package/custom/openwrt-passwall
git clone --filter=blob:none --depth 1 --single-branch https://github.com/Openwrt-Passwall/openwrt-passwall-packages -b main package/custom/passwall-packages
git clone --filter=blob:none --depth 1 --single-branch https://github.com/tty228/luci-app-wechatpush -b openwrt-18.06 package/custom/luci-app-serverchan
git clone --filter=blob:none --depth 1 --single-branch https://github.com/hubbylei/openwrt-cdnspeedtest -b master package/custom/openwrt-cdnspeedtest
git clone --filter=blob:none --depth 1 --single-branch https://github.com/hubbylei/luci-app-cloudflarespeedtest -b main package/custom/luci-app-cloudflarespeedtest
git clone --filter=blob:none --depth 1 --single-branch https://github.com/hubbylei/luci-theme-bootstrap-mod -b main package/custom/luci-theme-bootstrap-mod
git clone --filter=blob:none --depth 1 --single-branch https://github.com/immortalwrt/packages -b openwrt-24.10 tmp/packages

cp -rf package/custom/openwrt-passwall/luci-app-passwall package/custom/
rm -rf package/custom/passwall-packages/.git*
cp -rf package/custom/passwall-packages/* package/custom/
cp -rf package/custom/openwrt-cdnspeedtest/cdnspeedtest package/custom/
cp -rf tmp/packages/lang/rust feeds/packages/lang/
rm -rf package/custom/openwrt-passwall
rm -rf package/custom/passwall-packages
rm -rf package/custom/openwrt-cdnspeedtest
rm -rf tmp/packages

del_data=$(ls package/custom)
for data in ${del_data}
do
	isdel=$(find feeds -iname "${data}")
	if [[ -n ${isdel} && -d ${isdel} ]];then
		rm -rf ${isdel}
		echo "Deleted ${isdel}"
	fi
done


# frp
if [ -f feeds/packages/net/frp/Makefile ];then
	curl -sL -o feeds/packages/net/frp/Makefile https://github.com/openwrt/packages/raw/refs/heads/master/net/frp/Makefile
fi

# iptables
IMS=$(grep "iptables-mod-socket" package/network/utils/iptables/Makefile)
if [ -z "${IMS}" ];then
	echo "Add iptables-mod-socket"
	echo -e "\ndefine Package/iptables-mod-socket\n\$(call Package/iptables/Module, +kmod-ipt-socket)\n  TITLE:=Socket match iptables extensions\nendef\n\ndefine Package/iptables-mod-socket/description\nSocket match iptables extensions.\n\n Matches:\n  - socket\n\nendef\n\n\$(eval \$(call BuildPlugin,iptables-mod-socket,\$(IPT_SOCKET-m)))" >> package/network/utils/iptables/Makefile
fi

# netfilter.mk
IS=$(grep "ipt-socket" package/kernel/linux/modules/netfilter.mk)
NS=$(grep "nf-socket" package/kernel/linux/modules/netfilter.mk)
if [ -z "${IS}" ];then
	echo "Add ipt-socket"
	echo -e "\ndefine KernelPackage/ipt-socket\n  TITLE:=Iptables socket matching support\n  DEPENDS+=+kmod-nf-socket +kmod-nf-conntrack\n  KCONFIG:=\$(KCONFIG_IPT_SOCKET)\n  FILES:=\$(foreach mod,\$(IPT_SOCKET-m),\$(LINUX_DIR)/net/\$(mod).ko)\n  AUTOLOAD:=\$(call AutoProbe,\$(notdir \$(IPT_SOCKET-m)))\n  \$(call AddDepends/ipt)\nendef\n\ndefine KernelPackage/ipt-socket/description\n  Kernel modules for socket matching\nendef\n\n\$(eval \$(call KernelPackage,ipt-socket))" >> package/kernel/linux/modules/netfilter.mk
fi
if [ -z "${NS}" ];then
	echo "Add nf-socket"
	echo -e "\ndefine KernelPackage/nf-socket\n  SUBMENU:=\$(NF_MENU)\n  TITLE:=Netfilter socket lookup support\n  KCONFIG:= \$(KCONFIG_NF_SOCKET)\n  FILES:=\$(foreach mod,\$(NF_SOCKET-m),\$(LINUX_DIR)/net/\$(mod).ko)\n  AUTOLOAD:=\$(call AutoProbe,\$(notdir \$(NF_SOCKET-m)))\nendef\n\n\$(eval \$(call KernelPackage,nf-socket))" >> package/kernel/linux/modules/netfilter.mk
fi

# ssh
sed -i '/sed -r -i/a\\tsed -i "s,#Port 22,Port 22,g" $(1)\/etc\/ssh\/sshd_config\n\tsed -i "s,#ListenAddress 0.0.0.0,ListenAddress 0.0.0.0,g" $(1)\/etc\/ssh\/sshd_config\n\tsed -i "s,#PermitRootLogin prohibit-password,PermitRootLogin yes,g" $(1)\/etc\/ssh\/sshd_config' feeds/packages/net/openssh/Makefile

# vlmcsd
sed -i 's/;Listen = 0.0.0.0:1688/Listen = 0.0.0.0:1688/g' feeds/packages/net/vlmcsd/files/vlmcsd.ini
sed -i 's/ -L \[::\]:1688//g' feeds/luci/applications/luci-app-vlmcsd/root/etc/init.d/kms
echo -e "\n#Windows 10/ Windows 11 KMS 安装激活密钥\n#Windows 10/11 Pro：W269N-WFGWX-YVC9B-4J6C9-T83GX\n#Windows 10/11 Enterprise：NPPR9-FWDCX-D2C8J-H872K-2YT43\n#Windows 10/11 Pro for Workstations：NRG8B-VKK3Q-CXVCJ-9G2XF-6Q84J\n" >> feeds/packages/net/vlmcsd/files/vlmcsd.ini

# v2ray-geodata
GEOIP_VER=$(curl -sL https://api.github.com/repos/Loyalsoldier/v2ray-rules-dat/releases/latest | jq -r .tag_name)
GEOIP_HASH=$(curl -sL https://github.com/Loyalsoldier/v2ray-rules-dat/releases/download/${GEOIP_VER}/geoip.dat.sha256sum | awk '{print $1}')
GEOSITE_VER=$GEOIP_VER
GEOSITE_HASH=$(curl -sL https://github.com/Loyalsoldier/v2ray-rules-dat/releases/download/${GEOSITE_VER}/geosite.dat.sha256sum | awk '{print $1}')

sed -i '/HASH:=/d' package/custom/v2ray-geodata/Makefile
sed -i 's/https:\/\/github.com\/Loyalsoldier\/geoip/https:\/\/github.com\/Loyalsoldier\/v2ray-rules-dat/g' package/custom/v2ray-geodata/Makefile
sed -i 's/GEOIP_VER:=.*/GEOIP_VER:='${GEOIP_VER}'/g' package/custom/v2ray-geodata/Makefile
sed -i '/FILE:=$(GEOIP_FILE)/a\ HASH:='${GEOIP_HASH}'' package/custom/v2ray-geodata/Makefile
sed -i 's/GEOSITE_VER:=.*/GEOSITE_VER:='${GEOSITE_VER}'/g' package/custom/v2ray-geodata/Makefile
sed -i '/FILE:=$(GEOSITE_FILE)/a\ HASH:='${GEOSITE_HASH}'' package/custom/v2ray-geodata/Makefile
sed -i 's/URL:=https:\/\/www.v2fly.org/URL:=https:\/\/github.com\/Loyalsoldier\/v2ray-rules-dat/g' package/custom/v2ray-geodata/Makefile

# default-settings
Build_Date=R$(date "+%y.%m.%d")
sed -i '/exit 0/i\sed -i "s\/DISTRIB_REVISION=.*\/DISTRIB_REVISION='"'${Build_Date}'"'\/g" \/etc\/openwrt_release' package/emortal/default-settings/files/99-default-settings
sed -i '/exit 0/i\sed -i "s\/DISTRIB_DESCRIPTION=.*\/DISTRIB_DESCRIPTION='"'IWRT ${Build_Date} '"'\/g" \/etc\/openwrt_release\n' package/emortal/default-settings/files/99-default-settings
sed -i '/exit 0/i\echo "vm.min_free_kbytes=65536" > \/etc\/sysctl.d\/11-nf-conntrack-max.conf' package/emortal/default-settings/files/99-default-settings
sed -i '/exit 0/i\echo "net.netfilter.nf_conntrack_max=65535" >> \/etc\/sysctl.d\/11-nf-conntrack-max.conf' package/emortal/default-settings/files/99-default-settings

# Lan IP
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate
