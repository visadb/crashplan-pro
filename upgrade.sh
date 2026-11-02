#!/bin/bash
set

TMP=$(mktemp -d)
UPDATE_PATH=$(find /opt/crashplan/upgrade/ -mindepth 1 -maxdepth 1 -type d -print | tail -n1)

if [[ -z ${UPDATE_PATH} ]]; then
  echo "False Trigger of update script"
  exit 1
fi

if [[ -z $USER ]]; then
  USER=root
fi

systemctl stop crashplan-pro.service
cp /opt/crashplan/bin/upgrade.sh ${TMP}/upgrade.sh

echo "Editing ${UPDATE_PATH}/install.sh"

# This used to be set to an odd locale otherwise
echo "LC_ALL=$LANG" > ${UPDATE_PATH}/run.conf

# Skip steps that touch the running system or don't work for us
/usr/bin/sed -i '/^uninstall_code42/ s/./#&/' ${UPDATE_PATH}/install.sh
/usr/bin/sed -i '/^install_gui_script/ s/./#&/' ${UPDATE_PATH}/install.sh
/usr/bin/sed -i '/^install_systemd_script/ s/./#&/' ${UPDATE_PATH}/install.sh
/usr/bin/sed -i '/^install_launcher/ s/./#&/' ${UPDATE_PATH}/install.sh
/usr/bin/sed -i '/^start_service/ s/./#&/' ${UPDATE_PATH}/install.sh

# And the uninstall section
/usr/bin/sed -i '/^[[:blank:]]*verify_target_user_dir/ s/./:#&/' ${UPDATE_PATH}/uninstall.sh
/usr/bin/sed -i '/^[[:blank:]]*remove_desktop_launchers/ s/./#&/' ${UPDATE_PATH}/uninstall.sh
/usr/bin/sed -i '/^[[:blank:]]*remove_electron_configs/ s/./#&/' ${UPDATE_PATH}/uninstall.sh
/usr/bin/sed -i '/^[[:blank:]]*strip_keys_from_indentity_file/ s/./#&/' ${UPDATE_PATH}/uninstall.sh

echo "Installing update"
set +e
chmod +x ${UPDATE_PATH}/install.sh
chmod +x ${UPDATE_PATH}/uninstall.sh
cd ${UPDATE_PATH} && ${UPDATE_PATH}/install.sh -q -v

set -e
cp ${TMP}/upgrade.sh /opt/crashplan/bin/upgrade.sh

echo "LC_ALL=$LANG" > /opt/crashplan/bin/run.conf

rm -rf ${TMP}
rm -rf /opt/crashplan/upgrade/*

systemctl start crashplan-pro.service
echo "Done!"
