#!/bin/bash
###############################################################################
# 1. Copy this file to bootstrap.sh
# 2. Populate the AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN from  https://d-9d676db98b.awsapps.com/start/#/ or use 
# 3. Run ./_local/runTerraform.sh plan|apply|destroy from the project home directory.
###############################################################################
# Must Be Able to Assume ROLE EKSElevatedRole
export AWS_ACCESS_KEY_ID=""
export AWS_SECRET_ACCESS_KEY=""
export AWS_SESSION_TOKEN=""
export CI_COMMIT_SHA=$(git rev-parse --verify HEAD 2>/dev/null || echo 0000000000000000000000000000000000000000)

# Sandbox Role Configuration
export CLI_ROLE="arn:aws:iam::748810633893:role/EKSElevatedRole"
