#!/bin/bash
# #############################################################################
# Validate Inputs
# #############################################################################
COMMAND=$(echo "$1" | tr '[:upper:]' '[:lower:]')
if [ -z "$COMMAND" ] || ([ "$COMMAND" != "apply" ] && [ "$COMMAND" != "plan" ] && [ "$COMMAND" != "destroy" ] &&  [ "$COMMAND" != "state" ] && [ "$COMMAND" != "validate" ]); then
  echo "You must pass one of the following arguments to this script: apply, plan, destroy, validate, graph."
  exit 1
fi

set -euo pipefail

# #############################################################################
# Bootstrap for Execution
# #############################################################################
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
if [ -f "$DIR/bootstrap.sh" ]; then
  . $DIR/bootstrap.sh
else
  echo "*** No  Setup Script Found ***"
  echo "Follow the instructions listed at $DIR/bootstrap.template.sh."
  exit 1
fi
echo "===== assuming permissions => $CLI_ROLE ====="
eval $($DIR/assumeRole.sh $CLI_ROLE)

# #############################################################################
# Execute Requested Comand
# #############################################################################
pwd
rm -rf .terraform/
terraform init 
terraform $@