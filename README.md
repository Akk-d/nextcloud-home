# nextcloud-home

Ansible playbook that sets up **Nextcloud All-in-One (AIO)** on an always-on Ubuntu computer at home, reachable at
`https://cloud.example.com` with a real Let's Encrypt certificate, **only on your home network**. Nothing is opened to
the internet: no port forwarding, no VPN, no tunnel. It works behind CGNAT.

Step-by-step write-up with explanations: **https://wp.akkd.site/project/nextcloud-aio-home-network-own-domain/**

```
devices on home Wi-Fi ──https──> Caddy (allow list) ──> Nextcloud AIO        (all inside your home)
Let's Encrypt ──checks a DNS note at deSEC──> certificate (no inbound connection)
```

## What it does
- Installs Docker Engine from Docker's official apt repository.
- Builds **Caddy** with the **deSEC** DNS module (`xcaddy`) and runs it on the host network: HTTPS on 443 (Nextcloud)
  and 8443 (AIO admin page), certificate by Let's Encrypt's DNS check, **allow list** of client addresses (others get 403).
- Starts the **Nextcloud AIO** master container from AIO's official compose file, set up for a reverse proxy on the
  same computer (`APACHE_PORT=11000`, `APACHE_IP_BINDING=127.0.0.1`, `SKIP_DOMAIN_VALIDATION=true`, as AIO documents).
- Keeps a laptop running with the lid closed, disables sleep, turns on automatic security updates.
- Optionally mounts a USB drive (by UUID) for AIO's built-in Borg backups.

Tested on Ubuntu 24.04 (x86_64) with Caddy 2.11.9 and caddy-dns/desec v1.1.1.

## Before you start
1. A domain at any registrar, and a free [deSEC](https://desec.io) account with a zone for the certificate notes,
   for example `acme.example.com` (NS records at your registrar → `ns1.desec.io`, `ns2.desec.org`), and a deSEC API token.
2. At your registrar:
   - `A` record `cloud` → the computer's home address (for example `192.168.1.50`)
   - `CNAME` record `_acme-challenge.cloud` → `_acme-challenge.acme.example.com.`
3. A fixed address for the computer in your router (DHCP reservation).
4. Ansible on the computer: `sudo apt install -y git pipx && pipx ensurepath`, open a new terminal, then
   `pipx install --include-deps ansible`.

## Run
```bash
git clone https://github.com/Akk-d/nextcloud-home.git
cd nextcloud-home
nano host_vars/nextcloud-laptop.yml      # your domain, deSEC zone, allowed addresses
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml -K
```
- `-K` asks for your sudo password. On the first run it also asks for the **deSEC token** (hidden). It is saved on
  the computer only, readable by root (`/opt/stacks/secrets/nextcloud_home/desec_token`).
- The first certificate takes 4–6 minutes: Caddy waits 3 minutes after writing the proof note, because deSEC needs
  time to copy it to all its servers (without the wait, Let's Encrypt's checks from other regions can fail).
- At the end it prints **OK** (valid certificate, AIO answers) or **NOT READY** (then: `sudo docker logs caddy`).

Then open `https://cloud.example.com:8443` from an allowed device, save the AIO passphrase, enter your domain, choose
the optional containers and start Nextcloud. Turn on two-factor authentication in Nextcloud.

## Settings (`host_vars/nextcloud-laptop.yml`)
| Variable | Meaning |
|---|---|
| `nextcloud_home_domain` | Nextcloud's name, e.g. `cloud.example.com` |
| `nextcloud_home_desec_domain` | your deSEC zone, e.g. `acme.example.com` |
| `nextcloud_home_allowed_clients` | addresses or ranges allowed to connect, e.g. `192.168.1.20` or `192.168.1.0/24` |
| `nextcloud_home_backup_uuid` | UUID of an ext4 USB drive (`lsblk -f`), mounted at `/mnt/backup`; empty = not used |

All other settings and their defaults: `roles/nextcloud_home/defaults/main.yml`.

## If Docker is already installed
The playbook stops if Ubuntu's own Docker packages are installed (Docker's install guide asks to remove them first):
`sudo apt remove docker.io docker-compose docker-compose-v2 docker-doc podman-docker containerd runc`.

## USB backup drive
The playbook never formats a drive. Once, yourself (this **erases** the drive): `lsblk -f` to find it, then
`sudo mkfs.ext4 -L ncbackup /dev/sdX1`, then put its UUID in the settings and run the playbook again. In the AIO
page: Backup and restore → location `/mnt/backup` → create a backup → daily backup time.

## Limits
- Only on your home network, by design.
- The allow list checks addresses. Someone skilled on your Wi-Fi could fake one: Nextcloud's password and two-factor
  login remain the real lock. Use a guest Wi-Fi for visitors.
- AIO documents only its `latest` image tag; AIO updates itself.

## License
MIT, see [LICENSE](LICENSE).
