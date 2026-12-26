#!/system/bin/sh
MODPATH="${MODPATH:-$(cd "$(dirname "$0")" && pwd)}"

if command -v set_perm >/dev/null 2>&1; then
  set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
  set_perm "$MODPATH/service.sh" 0 0 0755
  set_perm "$MODPATH/uninstall.sh" 0 0 0755
  set_perm "$MODPATH/files/aodkeepon.apk" 0 0 0644
fi

say() {
  if command -v ui_print >/dev/null 2>&1; then
    ui_print "$1"
  else
    echo "$1"
  fi
}

say ""
say "****************************************************************"
say " >>> IMPORTANT! <<<"
say ""
say " AFTER REBOOT, ENABLE THE aodkeepon MODULE IN LSPOSED"
say " (SCOPES: SYSTEM AND COM.ANDROID.SYSTEMUI)"
say " AND REBOOT AGAIN TO APPLY THE HOOKS."
say ""
say " >>> IMPORTANT! <<<"
say "****************************************************************"
say ""
