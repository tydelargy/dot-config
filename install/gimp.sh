#!/bin/bash
# GIMP image editor from Ubuntu's own repository (GIMP 3.x on 26.04). The apt
# package follows the system GTK theme and has no snap sandbox file limits.
set -euo pipefail

sudo apt install -y gimp
