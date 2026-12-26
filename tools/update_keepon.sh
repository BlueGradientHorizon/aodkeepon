#!/system/bin/sh
SRC=/data/local/tmp/aodkeepon_new.apk
chmod 644 "$SRC"
chcon u:object_r:shell_data_file:s0 "$SRC" 2>/dev/null
/system/bin/pm install -r "$SRC" > /data/local/tmp/aodkeepon_pm.log 2>&1
cat /data/local/tmp/aodkeepon_pm.log
rm -f "$SRC" /data/local/tmp/aodkeepon_pm.log
sleep 2
APK=$(/system/bin/pm path com.magicporter.aodkeepon | sed 's/^package://')
echo APK=$APK
if [ -x /data/adb/modules/zygisk_lsposed/lspctl ]; then
  /data/adb/modules/zygisk_lsposed/lspctl stop
fi
sleep 1
for p in $(pidof lspd); do kill -9 "$p"; done
sleep 1
/system/bin/app_process -Djava.class.path=/data/local/tmp/dbtool_keepon.dex /system/bin --nice-name=aodkeepon_db com.magicporter.aodkeepon.DbTool /data/adb/lspd/config/modules_config.db "$APK"
echo DBRC=$?
