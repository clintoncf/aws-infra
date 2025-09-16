# WireGuard VPN with Ansible Guide

**TL;DR:** Jump to [5. Add WireGuard Clients (Windows)](#5-add-wireguard-clients-windows)

## Quick Navigation

- [1. Prerequisites](#1-prerequisites)  
- [2. Provision the WireGuard Server (Terraform)](#2-provision-the-wireguard-server-terraform)  
- [3. Inspect Your Dynamic Inventory](#3-inspect-your-dynamic-inventory)  
- [4. Configure the WireGuard Server](#4-configure-the-wireguard-server)  
- [5. Add WireGuard Clients (Windows)](#5-add-wireguard-clients-windows)  
- [6. Troubleshooting Cheatsheet](#6-troubleshooting-cheatsheet)  
- [7. Example Client Configuration](#7-example-client-configuration)  
- [8. WireGuard Configuration Backup](#8-wireguard-configuration-backup)  
- [9. Advantages and Disadvantages](#9-advantages-and-disadvantages)  
- [10. Additional Resources](#10-additional-resources)  

---

## 1. Prerequisites

Before using this module:
- Install WireGuard tools: [https://www.wireguard.com/install/](https://www.wireguard.com/install/)
- Generate a key pair for each client:
  ```bash
  wg genkey | tee client1-privatekey | wg pubkey > client1-publickey


* Store the server's private key and use the public key in the config file
* Add each client's public key with the next available IP address as a key\:value pair to `wg_client_public_keys`

### Note

Server public key: `VbGR5YvYCx7uMTkQr9Lqlye3piDigoUtC1f7LKFt2j8=`
Endpoint: `15.222.183.155:51820`

### Setup Environment

```bash
# 1A. Create & activate Python virtual environment
python3 -m venv .venv
source .venv/bin/activate

# 1B. Install Ansible and AWS helpers
pip install ansible boto3 botocore

# 1C. Install AWS Ansible Collection
ansible-galaxy collection install community.aws
```

*Ensure your local machine has both **Python 3** and **pip** available before running these steps.*

---

## 2. Provision the WireGuard Server (Terraform)

## Architecture Diagram
<img alt="image" src="../../../images/zsofylywiregaurdaarchitecture.png">


Terraform code is in [aws/terraform/03_compute/cac1/wireguard_vpn](aws/terraform/03_compute/cac1/wireguard_vpn) directory

1. The pipeline deploys the WireGuard server with configs
2. Public and private keys are stored in SSM parameters
3. Terraform spins up an EC2 instance, installs WireGuard, and sets up backup scripts that Ansible will later configure

---

## 3. Inspect Your Dynamic Inventory

```bash
ansible-inventory -i ./inventory/host.aws_ec2.yaml --graph
```

This shows a tree view of all EC2 instances detected by the `community.aws.ec2` inventory plugin.

---


## 4. Add WireGuard Clients (Windows)

1. Install [WireGuard for Windows](https://www.wireguard.com/install/) and  be sure to perform [1. Prerequisites](#1-prerequisites) steps 
2. Create the sample configuration based on  file as shown in [7. Example Client Configuration](#7-example-client-configuration) step
3. Open the wiregaurd installed client on your PC and select  **Add Tunnel** drop down and select **add empty tunnel**, 
4. Delete the default config shown, copy and paste the config created into the space provided, Name this as **zsoftlyvpn-config** select save.
5. Click on the activate button to start the vpn tunnel. yaaay

## Diagram
<img alt="image" src="../../../images/zsofylywireguardinstall.png">


### For Linux WSL Clients:
- install wireguard CLI(`sudo apt update sudo apt install wireguard`)  and generate keys.
```bash
cd /etc/wireguard
wg genkey | tee privatekey | wg pubkey > publickey
```

1. Append client details (`name`, `IPv4 address`, `public key`) to `vars/wireguard-clients.yml`
2. Run playbook:

```bash
ansible-playbook playbooks/wireguard-add-client.yml \
  -i ./inventory/host.aws_ec2.yaml
```

---

## 6. Troubleshooting Cheatsheet

| Task                       | Command                                    |
| -------------------------- | ------------------------------------------ |
| View last 50 log lines     | `sudo systemctl status wg-quick@wg0 -n 50` |
| Full journal since failure | `sudo journalctl -xeu wg-quick@wg0`        |
| Service status             | `systemctl status wg-quick@wg0`            |
| WireGuard status           | `wg show`                                  |
| Detailed dump              | `wg show all dump`                         |

### Debugging Commands:

```bash
# Inventory check
ansible-inventory -i ./inventory/host.aws_ec2.yaml --graph

# Verbose playbook run
ansible-playbook playbooks/wireguard-setup.yml \
  -i ./inventory/host.aws_ec2.yaml -vvv
```

---

## 7. Example Client Configuration

```ini
[Interface]
PrivateKey = <CLIENT_PRIVATE_KEY> #Private key gotten from WSL based on 
Address = <10.250.0.20/32> #IP Private used on the Ansible vars file
DNS = 1.1.1.1, 8.8.8.8 #Do not update
MTU = 1450

[Peer]
PublicKey = VbGR5YvYCx7uMTkQr9Lqlye3piDigoUtC1f7LKFt2j8= #Do not update
Endpoint = <SERVER_IP_OR_FQDN>:51820
AllowedIPs = 10.0.0.0/16 #Do not update
PersistentKeepalive = 25 #Do not Update
```

---

## 8. WireGuard Configuration Backup

### Features:

1. Creates timestamped backups of `/etc/wireguard/wg0.conf`
2. Stores backups in `/etc/wireguard/backup/`
3. Compresses and uploads to S3
4. Keeps last 10 backups (rotates old ones)
5. Logs to `/var/log/wireguard/backup.log`

### Requirements:

* AWS CLI with proper permissions
* S3 bucket with write access
* WireGuard installed

### Setup:

1. Script location: `/opt/wireguard/backup.sh`
2. Runs automatically via Ansible playbook
3. Backups stored in S3 bucket

### Logging:

```bash
tail -f /var/log/wireguard/backup.log
```

Logs are also published to CloudWatch.

### Troubleshooting:

* **Permission errors**: Check IAM roles/S3 policies
* **Missing config**: Verify `/etc/wireguard/wg0.conf` exists
* **AWS CLI issues**: Run `aws configure`

Backups are saved in S3 with timestamps. Logs are sent to CloudWatch.

---

## 9. Advantages and Disadvantages

### Advantages

* Free and open-source
* Lightweight and fast
* Minimal dependencies

### Disadvantages

* No built-in session history
* Lacks audit trail
* Not easily scalable
* Requires manual monitoring
* Frequent SSH access needed

---

## 10. Additional Resources

* [Ansible AWS EC2 Guide](https://docs.ansible.com/ansible/latest/collections/amazon/aws/docsite/aws_ec2_guide.html)
* [Ubuntu WireGuard Documentation](https://documentation.ubuntu.com/server/explanation/intro-to/wireguard-vpn/index.html)

```
```
