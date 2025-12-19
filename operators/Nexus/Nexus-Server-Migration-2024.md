# Nexus Server Migration
In 2024, the Nexus server had to be migrated to a new server (nexus-p03) from the old server (nexus-p02) due to CentOS/RHEL 7 being end of life at the end of June 2024.

- [Nexus Server Migration](#nexus-server-migration)
  - [Application Versions](#application-versions)
  - [Configuration](#configuration)
    - [Network](#network)
    - [Server](#server)
      - [Java Versions](#java-versions)
        - [nexus-p02](#nexus-p02)
        - [nexus-p03](#nexus-p03)
      - [Users](#users)
      - [Systemd file](#systemd-file)
    - [Hostnames and IPs](#hostnames-and-ips)
    - [Monitoring](#monitoring)
  - [Preparation](#preparation)
  - [Pre-production](#pre-production)
  - [Production Switch](#production-switch)
  - [Post Production Switch](#post-production-switch)


## Application Versions
Currently running: Sonatype Nexus Repository OSS 3.52.0-01: https://download.sonatype.com/nexus/3/nexus-3.52.0-01-unix.tar.gz from https://help.sonatype.com/en/download-archives---repository-manager-3.html


> We recommend immediate upgrade to 3.68.1 or later to address critical security vulnerability. 
> Sonatype Nexus Repository 3.69.0 is now available. This release introduces configurable user token expiration, Java 17 support for deployments using PostgreSQL or H2, and multiple improvements to our SAML integration

## Configuration
### Network
- https://git.psu.edu/eit/cfengine/-/blob/prod/files/firewall/ci_nexus/iptables?ref_type=heads
- https://git.psu.edu/eit/cfengine/-/blob/prod/files/firewall/ci_nexus/addin.nft?ref_type=heads


### Server
#### Java Versions
On the current version of Nexus that we are running, we need JDK 1.8.0.
##### nexus-p02
```
[root@nexus-p02 nexus]# yum list installed | grep jdk
copy-jdk-configs.noarch             3.3-11.el7_9             @rhel-7-server-rpms
java-1.8.0-openjdk.x86_64           1:1.8.0.412.b08-1.el7_9  @rhel-7-server-rpms
java-1.8.0-openjdk-headless.x86_64  1:1.8.0.412.b08-1.el7_9  @rhel-7-server-rpms
```

##### nexus-p03
```
[root@nexus-p03 opt]# dnf list installed | grep jdk
copy-jdk-configs.noarch                        4.0-3.el9                        @rhel-9-for-x86_64-appstream-rpms
java-1.8.0-openjdk.x86_64                      1:1.8.0.412.b08-2.el9            @rhel-9-for-x86_64-appstream-rpms
java-1.8.0-openjdk-headless.x86_64             1:1.8.0.412.b08-2.el9            @rhel-9-for-x86_64-appstream-rpms
```
#### Users

```
[root@nexus-p02 opt]# id nexus
uid=1001(nexus) gid=1009(nexus) groups=1009(nexus)
```

#### Systemd file
```
[Unit]
Description=nexus service
After=network.target

[Service]
Type=forking
LimitNOFILE=65536
ExecStart=/opt/nexus/bin/nexus start
ExecStop=/opt/nexus/bin/nexus stop
User=nexus
Restart=on-abort
TimeoutSec=600

[Install]
WantedBy=multi-user.target
```

### Hostnames and IPs
```
nexus-p02: 146.186.16.166
nexus-p03: 128.118.5.36
A10 VIP: nexus.ci.psu.edu: 128.118.5.43
```

### Monitoring
- Grafana: https://grafana.psu.edu/d/000000052/server-operating-system-metrics?var-host=nexus-p03.ci.psu.edu&var-interval=$__auto_interval_interval
- Nagios:
    - https://nagios.ait.psu.edu/nagios/cgi-bin/status.cgi?hostgroup=ci-nexus-hosts&style=overview
    - Made possible by https://git.psu.edu/eit/cfengine/-/merge_requests/1470

## Preparation
- [x] Telegraf: 
    - [x] Configured via CFEngine: https://git.psu.edu/eit/cfengine/-/merge_requests/1467
- [x] Firewall rules:
    - [x] CFEngine rules
    - [x] REQ0313596: Make sure A10 can access nexus-p03 on TCP 8443, TCP 5001
        - [x] For this request the source and destinations are on the same network. Theses systems should already be able to communicate with each other unless there is a software firewall in use on the systems themselves. Are you experiencing connectivity issues between the hosts listed?
    - [x] REQ0313343: Make sure k8s util-prod cluster can access nexus-p03 on TCP 8081
    - [x] REQ0313597: Make sure k8s util-prod-dr cluster can access nexus-p03 on TCP 8081
    - [x] REQ0312696: Make sure nexus-p03 can access nexus-p02 on TCP 22 (or vice-versa?)
- [x] Nagios
    - [x] one of several diffs between those worlds: addin.nft is just the few rules we app admins need to set.  There's a bunch of background context stuff set automatically by the linux team via cfengine into other files in /etc/nftables/.  Note that addin.nft lives in /etc/nftables.d/ on the box.
    - [x] https://git.psu.edu/eit/cfengine/-/merge_requests/1470

## Pre-production
- [x] Setup Nexus
    - [ ] cd /opt; wget https://download.sonatype.com/nexus/3/nexus-3.52.0-01-unix.tar.gz
    - [ ] groupadd -g 1009 nexus; useradd -u 1001 nexus -g nexus
    - [ ] chown nexus:nexus /opt/nexus-3.52.0-01 
    - [ ] ln -s nexus-3.52.0-01 nexus
    - [ ] chown nexus:nexus -R nexus nexus-3.52.0-01
    - [ ] chown -R nexus:nexus /opt/sonatype-work/
    - [ ] cat > /etc/systemd/system/nexus.service 
- [x] Setup Java
    - [x] dnf install java-1.8.0-openjdk -y
- [x] Setup prerequisites and useful tools
    - [x] dnf install epel-release rsync -y


- [ ] systemctl daemon-reload
- [ ] systemctl enable nexus
- [ ] systemctl start nexus
- [ ] Rsync data
    - [ ] cd /opt/sonatype-work
    - [ ] sudo -s; rsync -e "ssh -i /home/pmb5725/.ssh/id_rsa"  -av pmb5725@146.186.16.166:/opt/sonatype-work/backups .
    - [ ] sudo -s; rsync --delete -e "ssh -i /home/pmb5725/.ssh/id_rsa"  -av pmb5725@146.186.16.166:/opt/sonatype-work/nexus3 .
    - [ ] cd /opt/repository; sudo -s; rsync --delete -e "ssh -i /home/pmb5725/.ssh/id_rsa"  -av pmb5725@146.186.16.166:/opt/repository/* .

## Production Switch
- [ ] A10: Update nexus.ci.psu.edu to point to nexus-p03 when ready, and remove nexus-p02
    - [ ] https://sp.ais.psu.edu/cgi-bin/A10_CGI.exe
- [ ] Update proxy: https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/blob/main/apps/util-prod/nexus/auth-filter-proxy-values.yaml?ref_type=heads#L13

## Post Production Switch
- [ ] Check that this loads in the browser: https://nexus.ci.psu.edu/repository/public/
- [ ] On workstation, check that this works: npm --registry https://nexus.ci.psu.edu/repository/npm-public/ install express
- [ ] Verify new log entries in /opt/sonatype-work/nexus3/log/nexus.log
- [ ] Run CI/CD pipeline to publish an artifact
