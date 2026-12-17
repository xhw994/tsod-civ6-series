#!/bin/bash
# Stand-in for tuner_client.py in the dry run of the drive scripts: runs the probe in the stub environment of stub_env.lua and keeps the world in $STANDIN_STATE.
#   TUNER="bash .../dryrun/standin_tuner.sh" STANDIN_STATE=<file> LUALOG=<file> bash .../drive/enya_drive.sh all
exec luajit "$(dirname "$0")/stub_env.lua" "$@"
