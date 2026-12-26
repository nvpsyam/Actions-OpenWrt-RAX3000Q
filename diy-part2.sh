#!/bin/bash
# diy-part2.sh : runs inside the openwrt source folder, after .config is loaded

# 1. Remove apps and Argon theme
APPS='passwall|xray|v2ray|ddns|ttyd|filetransfer|turboacc|upnp|samba4|ksmbd|vlmcsd|zerotier|frp|wireguard|luci-app-store|luci-i18n-store|taskd|argon|luci-app-wol|luci-i18n-wol|etherwake|aria2|transmission|qbittorrent|adblock|adguardhome|smartdns|openclash|vsftpd|nlbwmon'
sed -i -E "/^CONFIG_PACKAGE_[^=]*($APPS)[^=]*=[ym]$/I s/^(CONFIG_[^=]*)=[ym]$/# \1 is not set/" .config

# Remove every LuCI app except firewall and package manager
sed -i -E '/^CONFIG_PACKAGE_luci-(app|i18n)-(firewall|opkg)([-=_])/!s/^(CONFIG_PACKAGE_luci-app-[^=]*)=[ym]$/# \1 is not set/' .config

# 2. English LuCI with Bootstrap theme
sed -i -E 's/^(CONFIG_PACKAGE_(luci-i18n-[^=]*-zh-(cn|tw)|default-settings-chn))=[ym]$/# \1 is not set/' .config
echo 'CONFIG_PACKAGE_luci-theme-bootstrap=y' >> .config
make defconfig

# 3. Jakarta timezone as source default
sed -i "s/'CST-8'/'WIB-7'/g; s#Asia/Shanghai#Asia/Jakarta#g" package/base-files/files/bin/config_generate

# 4. First boot settings
mkdir -p package/base-files/files/etc/uci-defaults
cat > package/base-files/files/etc/uci-defaults/zzz-custom <<'EOF'
#!/bin/sh
uci set system.@system[0].zonename='Asia/Jakarta'
uci set system.@system[0].timezone='WIB-7'
uci -q delete system.ntp.server
uci add_list system.ntp.server='id.pool.ntp.org'
uci add_list system.ntp.server='pool.ntp.org'
uci commit system

uci set luci.main.lang='en'
uci set luci.main.mediaurlbase='/luci-static/bootstrap'
uci commit luci

[ -s /etc/config/wireless ] || wifi config
for r in $(uci show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-device$/\1/p'); do
  uci set wireless.$r.disabled='0'
  uci set wireless.$r.country='ID'
done
for i in $(uci show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-iface$/\1/p'); do
  uci set wireless.$i.disabled='0'
  uci set wireless.$i.ssid='OpenWrt-RAX3000Q'
  uci set wireless.$i.encryption='psk2'
  uci set wireless.$i.key='GantiPassword123'
done
uci commit wireless
exit 0
EOF

echo "== Paket yang masih terpilih =="
grep -iE "^CONFIG_PACKAGE_[^=]*($APPS)[^=]*=[ym]" .config || echo "Sudah bersih"
echo "== Aplikasi LuCI yang ikut =="
grep -E "^CONFIG_PACKAGE_luci-app-[^=_]*=y" .config || true
